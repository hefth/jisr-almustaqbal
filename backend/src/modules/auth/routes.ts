import { Router } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';

import { prisma } from '../../prisma';

const JWT_SECRET = process.env.JWT_SECRET || 'dev_secret_change_me';
const ACCESS_TTL_MIN = Number(process.env.ACCESS_TTL_MIN || 15);
const REFRESH_TTL_DAYS = Number(process.env.REFRESH_TTL_DAYS || 30);

function signAccess(userId: number, role: string) {
  return jwt.sign({ role }, JWT_SECRET, {
    subject: String(userId),
    expiresIn: `${ACCESS_TTL_MIN}m`,
  });
}

function signRefresh(userId: number, role: string) {
  return jwt.sign({ role, typ: 'refresh' }, JWT_SECRET, {
    subject: String(userId),
    expiresIn: `${REFRESH_TTL_DAYS}d`,
  });
}

export const authRouter = Router();

authRouter.post('/login', async (req, res) => {
  const { email, password } = req.body ?? {};
  if (!email || !password) {
    return res.status(400).json({ message: 'email and password required' });
  }

  const user = await prisma.user.findUnique({ where: { email } });
  if (!user || !user.isActive) {
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  const ok = await bcrypt.compare(password, user.passwordHash);
  if (!ok) {
    return res.status(401).json({ message: 'Invalid credentials' });
  }

  const accessToken = signAccess(user.id, user.role);
  const refreshToken = signRefresh(user.id, user.role);
  const refreshHash = await bcrypt.hash(refreshToken, 10);

  const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);
  await prisma.session.create({
    data: {
      userId: user.id,
      refreshHash,
      userAgent: req.headers['user-agent']?.toString(),
      ip: req.ip,
      expiresAt,
    },
  });

  return res.json({ accessToken, refreshToken, role: user.role });
});

authRouter.post('/refresh', async (req, res) => {
  const { refreshToken } = req.body ?? {};
  if (!refreshToken) {
    return res.status(400).json({ message: 'refreshToken required' });
  }

  try {
    const payload = jwt.verify(refreshToken, JWT_SECRET) as any;
    if (payload?.typ !== 'refresh') {
      return res.status(401).json({ message: 'Invalid refresh token' });
    }

    const userId = Number(payload.sub);
    const user = await prisma.user.findUnique({ where: { id: userId } });
    if (!user || !user.isActive) {
      return res.status(401).json({ message: 'Invalid refresh token' });
    }

    // find a matching session (latest first)
    const sessions = await prisma.session.findMany({
      where: { userId, expiresAt: { gt: new Date() } },
      orderBy: { createdAt: 'desc' },
      take: 25,
    });

    let sessionId: number | null = null;
    for (const s of sessions) {
      const ok = await bcrypt.compare(refreshToken, s.refreshHash);
      if (ok) {
        sessionId = s.id;
        break;
      }
    }

    if (!sessionId) {
      return res.status(401).json({ message: 'Invalid refresh token' });
    }

    const accessToken = signAccess(userId, user.role);
    const newRefreshToken = signRefresh(userId, user.role);
    const newHash = await bcrypt.hash(newRefreshToken, 10);
    const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);

    await prisma.session.update({ where: { id: sessionId }, data: { refreshHash: newHash, expiresAt } });

    return res.json({ accessToken, refreshToken: newRefreshToken });
  } catch {
    return res.status(401).json({ message: 'Invalid refresh token' });
  }
});
