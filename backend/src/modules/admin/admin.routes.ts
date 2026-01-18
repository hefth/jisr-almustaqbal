import { Router } from 'express';
import { z } from 'zod';

import { prisma } from '../../prisma';
import { authJwt } from '../../middlewares/authJwt';
import { allowRoles } from '../../middlewares/allowRoles';
import { audit } from '../../utils/audit';
import { parsePageLimit } from '../../utils/pagination';

export const adminRouter = Router();
adminRouter.use(authJwt, allowRoles(['ADMIN']));

function maxInt(v: any, min: number) {
  const n = Number(v ?? min);
  return Number.isFinite(n) ? Math.max(n, min) : min;
}

function clampInt(v: any, def: number, min: number, max: number) {
  const n = Number(v ?? def);
  const x = Number.isFinite(n) ? n : def;
  return Math.min(Math.max(x, min), max);
}


adminRouter.get('/dashboard', async (_req, res) => {
  const [users, students, universities, companies, opportunities, applications, notifications] = await Promise.all([
    prisma.user.count(),
    prisma.student.count(),
    prisma.university.count(),
    prisma.company.count(),
    prisma.opportunity.count(),
    prisma.application.count(),
    prisma.notification.count(),
  ]);

  const recentApplications = await prisma.application.findMany({
    include: { opportunity: { include: { company: true } }, student: { include: { user: true } } },
    orderBy: { createdAt: 'desc' },
    take: 10,
  });

  res.json({
    counts: { users, students, universities, companies, opportunities, applications, notifications },
    recentApplications,
  });
});

// Audit logs with filters + pagination
adminRouter.get('/audit', async (req, res) => {
  const page = maxInt(req.query.page, 1);
  const limit = clampInt(req.query.limit, 20, 1, 100);
  const skip = (page - 1) * limit;

  const q = String(req.query.q ?? '').trim();
  const action = String(req.query.action ?? '').trim();
  const entityType = String(req.query.entityType ?? '').trim();
  const actorUserId = req.query.actorUserId ? Number(req.query.actorUserId) : null;

  const where: any = {
    ...(action ? { action } : {}),
    ...(entityType ? { entityType } : {}),
    ...(actorUserId ? { actorUserId } : {}),
    ...(q
      ? {
          OR: [
            { action: { contains: q, mode: 'insensitive' } },
            { entityType: { contains: q, mode: 'insensitive' } },
          ],
        }
      : {}),
  };

  const [total, items] = await Promise.all([
    prisma.auditLog.count({ where }),
    prisma.auditLog.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
      include: { actor: { select: { id: true, name: true, email: true, role: true } } },
    }),
  ]);
  res.json({ page, limit, total, items });
});


// Users
adminRouter.get('/users', async (req, res) => {
  const q = String(req.query.q ?? '').trim();
  const { page, limit, skip } = parsePageLimit(req.query, { page: 1, limit: 50, maxLimit: 200 });

  const where = q
    ? {
        OR: [
          { email: { contains: q, mode: 'insensitive' } },
          { name: { contains: q, mode: 'insensitive' } },
        ],
      }
    : undefined;

  const [total, items] = await Promise.all([
    prisma.user.count({ where }),
    prisma.user.findMany({ where, orderBy: { id: 'desc' }, skip, take: limit }),
  ]);
  res.json({ page, limit, total, items });
});

const updateUserSchema = z.object({
  name: z.string().min(2).optional(),
  role: z.enum(['STUDENT', 'UNIVERSITY', 'COMPANY', 'ADMIN']).optional(),
  isActive: z.boolean().optional(),
});

adminRouter.patch('/users/:id', async (req, res) => {
  const id = Number(req.params.id);
  const data = updateUserSchema.parse(req.body);
  const user = await prisma.user.findUnique({ where: { id } });
  if (!user) return res.status(404).json({ message: 'User not found' });
  const updated = await prisma.user.update({ where: { id }, data });
  await audit(req, 'USER_UPDATE', 'User', id, { patch: data, before: { role: user.role, isActive: user.isActive } });
  res.json(updated);
});

adminRouter.post('/users/:id/disable', async (req, res) => {
  const id = Number(req.params.id);
  const updated = await prisma.user.update({ where: { id }, data: { isActive: false } });
  await audit(req, 'USER_DISABLE', 'User', id);
  res.json(updated);
});

adminRouter.post('/users/:id/enable', async (req, res) => {
  const id = Number(req.params.id);
  const updated = await prisma.user.update({ where: { id }, data: { isActive: true } });
  await audit(req, 'USER_ENABLE', 'User', id);
  res.json(updated);
});

// Opportunities (pagination)
adminRouter.get('/opportunities', async (req, res) => {
  const q = String(req.query.q ?? '').trim();
  const { page, limit, skip } = parsePageLimit(req.query, { page: 1, limit: 50, maxLimit: 200 });

  const where = q
    ? {
        OR: [
          { title: { contains: q, mode: 'insensitive' } },
          { description: { contains: q, mode: 'insensitive' } },
        ],
      }
    : undefined;

  const [total, items] = await Promise.all([
    prisma.opportunity.count({ where }),
    prisma.opportunity.findMany({
      where,
      include: { company: true, skills: { include: { skill: true } } },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
  ]);
  res.json({ page, limit, total, items });
});

adminRouter.post('/opportunities/:id/toggle', async (req, res) => {
  const id = Number(req.params.id);
  const opp = await prisma.opportunity.findUnique({ where: { id } });
  if (!opp) return res.status(404).json({ message: 'Opportunity not found' });
  const updated = await prisma.opportunity.update({ where: { id }, data: { isActive: !opp.isActive } });
  await audit(req, 'OPPORTUNITY_TOGGLE', 'Opportunity', id, { isActive: updated.isActive });
  res.json(updated);
});

// Applications (pagination + status filter)
adminRouter.get('/applications', async (req, res) => {
  const status = req.query.status ? String(req.query.status) : null;
  const { page, limit, skip } = parsePageLimit(req.query, { page: 1, limit: 50, maxLimit: 200 });

  const where = status ? { status: status as any } : undefined;

  const [total, items] = await Promise.all([
    prisma.application.count({ where }),
    prisma.application.findMany({
      where,
      include: { student: { include: { user: true } }, opportunity: { include: { company: true } } },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
  ]);

  res.json({ page, limit, total, items });
});

// Broadcast notifications (MVP): إشعارات للطلاب فقط
const notifySchema = z.object({
  title: z.string().min(2),
  body: z.string().min(2),
  role: z.enum(['ALL', 'STUDENT', 'UNIVERSITY', 'COMPANY']).default('ALL'),
});

adminRouter.post('/notifications/broadcast', async (req, res) => {
  const data = notifySchema.parse(req.body);

  const students = await prisma.student.findMany({ include: { user: true } });
  let targets = students;
  if (data.role !== 'ALL' && data.role !== 'STUDENT') targets = [];

  if (targets.length) {
    await prisma.notification.createMany({
      data: targets.map((s) => ({ studentId: s.id, title: data.title, body: data.body })),
    });
  }

  await audit(req, 'NOTIFICATION_BROADCAST', 'Notification', undefined, { role: data.role, recipients: targets.length });
  res.json({ ok: true, recipients: targets.length });
});
