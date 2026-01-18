import { Router } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';

import { prisma } from '../../prisma';
import { authJwt } from '../../middlewares/authJwt';

export const authRouter = Router();

// ---------- Public helpers ----------
authRouter.get('/universities', async (_req, res) => {
  const list = await prisma.university.findMany({ select: { id: true, name: true }, orderBy: { id: 'desc' }, take: 200 });
  res.json(list);
});

// ---------- Register ----------
const registerSchema = z.object({
  name: z.string().min(2),
  email: z.string().email(),
  password: z.string().min(6),
  role: z.enum(['STUDENT', 'UNIVERSITY', 'COMPANY']),
  // for company/university
  orgName: z.string().min(2).optional().nullable(),
  // for student
  universityId: z.number().int().optional().nullable(),
});

authRouter.post('/register', async (req, res) => {
  const data = registerSchema.parse(req.body);

  const exists = await prisma.user.findUnique({ where: { email: data.email } });
  if (exists) return res.status(409).json({ message: 'Email already exists' });

  const passwordHash = await bcrypt.hash(data.password, 10);

  const user = await prisma.user.create({
    data: {
      name: data.name,
      email: data.email,
      passwordHash,
      role: data.role as any,
    },
  });

  // create profile by role
  if (data.role === 'STUDENT') {
    await prisma.student.create({
      data: {
        userId: user.id,
        universityId: data.universityId ?? null,
      },
    });
  }
  if (data.role === 'UNIVERSITY') {
    await prisma.university.create({
      data: {
        userId: user.id,
        name: data.orgName ?? user.name,
      },
    });
  }
  if (data.role === 'COMPANY') {
    await prisma.company.create({
      data: {
        userId: user.id,
        name: data.orgName ?? user.name,
      },
    });
  }

  // auto-login after register
  const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);
  const session = await prisma.session.create({
    data: {
      userId: user.id,
      refreshHash: 'tmp',
      userAgent: req.headers['user-agent']?.toString(),
      ip: req.ip,
      expiresAt,
    },
  });
  const refreshToken = signRefresh({ id: user.id, role: user.role }, session.id);
  const refreshHash = await bcrypt.hash(refreshToken, 10);
  await prisma.session.update({ where: { id: session.id }, data: { refreshHash } });
  const accessToken = signAccess({ id: user.id, role: user.role });

  res.json({ accessToken, refreshToken, role: user.role, user: { id: user.id, name: user.name, email: user.email } });
});

const ACCESS_TTL_MIN = Number(process.env.ACCESS_TTL_MIN ?? 15);
const REFRESH_TTL_DAYS = Number(process.env.REFRESH_TTL_DAYS ?? 30);

function signAccess(user: { id: number; role: string }) {
  return jwt.sign({ sub: user.id, role: user.role }, process.env.JWT_ACCESS_SECRET!, {
    expiresIn: `${ACCESS_TTL_MIN}m`,
  });
}

function signRefresh(user: { id: number; role: string }, sessionId: number) {
  return jwt.sign({ sub: user.id, sid: sessionId }, process.env.JWT_REFRESH_SECRET!, {
    expiresIn: `${REFRESH_TTL_DAYS}d`,
  });
}

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(6),
});

authRouter.post('/login', async (req, res) => {
  const { email, password } = loginSchema.parse(req.body);

  const user = await prisma.user.findUnique({ where: { email } });
  if (!user) return res.status(401).json({ message: 'Invalid credentials' });
  if (user.isActive === false) return res.status(403).json({ message: 'Account disabled' });

  const ok = await bcrypt.compare(password, user.passwordHash);
  if (!ok) return res.status(401).json({ message: 'Invalid credentials' });

  const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);
  const session = await prisma.session.create({
    data: {
      userId: user.id,
      refreshHash: 'tmp',
      userAgent: req.headers['user-agent']?.toString(),
      ip: req.ip,
      expiresAt,
    },
  });

  const refreshToken = signRefresh({ id: user.id, role: user.role }, session.id);
  const refreshHash = await bcrypt.hash(refreshToken, 10);
  await prisma.session.update({ where: { id: session.id }, data: { refreshHash } });

  const accessToken = signAccess({ id: user.id, role: user.role });
  return res.json({
    accessToken,
    refreshToken,
    role: user.role,
    user: { id: user.id, name: user.name, email: user.email },
  });
});

const refreshSchema = z.object({ refreshToken: z.string().min(10) });

authRouter.post('/refresh', async (req, res) => {
  const { refreshToken } = refreshSchema.parse(req.body);

  let payload: any;
  try {
    payload = jwt.verify(refreshToken, process.env.JWT_REFRESH_SECRET!);
  } catch {
    return res.status(401).json({ message: 'Invalid refresh token' });
  }

  const sessionId = Number(payload.sid);
  const userId = Number(payload.sub);

  const session = await prisma.session.findUnique({ where: { id: sessionId } });
  if (!session || session.userId !== userId) return res.status(401).json({ message: 'Invalid session' });
  if (session.expiresAt.getTime() < Date.now()) return res.status(401).json({ message: 'Session expired' });

  const match = await bcrypt.compare(refreshToken, session.refreshHash);
  if (!match) return res.status(401).json({ message: 'Invalid refresh token' });

  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user || user.isActive === false) return res.status(403).json({ message: 'Account disabled' });

  const newRefresh = signRefresh({ id: user.id, role: user.role }, session.id);
  const newRefreshHash = await bcrypt.hash(newRefresh, 10);
  await prisma.session.update({ where: { id: session.id }, data: { refreshHash: newRefreshHash } });

  const newAccess = signAccess({ id: user.id, role: user.role });
  return res.json({ accessToken: newAccess, refreshToken: newRefresh });
});

authRouter.post('/logout', authJwt, async (req, res) => {
  const userId = (req as any).user.id as number;
  await prisma.session.deleteMany({ where: { userId } });
  return res.json({ ok: true });
});
