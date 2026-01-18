import { Router } from 'express';
import { z } from 'zod';

import { prisma } from '../../prisma';
import { authJwt } from '../../middlewares/authJwt';
import { allowRoles } from '../../middlewares/allowRoles';
import { audit } from '../../utils/audit';

export const companyRouter = Router();
companyRouter.use(authJwt, allowRoles(['COMPANY']));

async function getCompany(userId: number) {
  const c = await prisma.company.findUnique({ where: { userId } });
  if (!c) throw new Error('COMPANY_PROFILE_MISSING');
  return c;
}

// -------- Skills catalog (for UI selection) --------
companyRouter.get('/skills', async (_req, res) => {
  const skills = await prisma.skill.findMany({ orderBy: { name: 'asc' } });
  res.json(skills);
});

// -------- Opportunities (MVP) --------
const createOppSchema = z.object({
  title: z.string().min(2),
  description: z.string().min(10),
  city: z.string().optional().nullable(),
  type: z.string().optional().nullable(),
  skillIds: z.array(z.number().int()).optional(),
});

companyRouter.post('/opportunities', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const data = createOppSchema.parse(req.body);

  const opp = await prisma.opportunity.create({
    data: {
      companyId: company.id,
      title: data.title,
      description: data.description,
      city: data.city ?? null,
      type: data.type ?? null,
      skills: data.skillIds
        ? {
            create: data.skillIds.map((skillId) => ({ skillId, weight: 1 })),
          }
        : undefined,
    },
  });
  await audit(req, 'OPPORTUNITY_CREATE', 'Opportunity', opp.id, { title: opp.title });
  res.json(opp);
});

companyRouter.get('/opportunities', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const q = String(req.query.q ?? '').trim();
  const isActive = req.query.isActive != null ? String(req.query.isActive) === 'true' : null;
  const page = Math.max(Number(req.query.page ?? 1), 1);
  const limit = Math.min(Math.max(Number(req.query.limit ?? 20), 1), 100);
  const skip = (page - 1) * limit;

  const where: any = {
    companyId: company.id,
    ...(isActive != null ? { isActive } : {}),
    ...(q
      ? {
          OR: [
            { title: { contains: q, mode: 'insensitive' } },
            { description: { contains: q, mode: 'insensitive' } },
          ],
        }
      : {}),
  };

  const [total, items] = await Promise.all([
    prisma.opportunity.count({ where }),
    prisma.opportunity.findMany({
      where,
      include: { skills: { include: { skill: true } } },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
  ]);

  res.json({ page, limit, total, items });
});

companyRouter.put('/opportunities/:id', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const id = Number(req.params.id);
  const data = createOppSchema.partial().parse(req.body);

  const opp = await prisma.opportunity.findUnique({ where: { id } });
  if (!opp || opp.companyId !== company.id) return res.status(404).json({ message: 'Opportunity not found' });

  // تحديث الحقول الأساسية
  const updated = await prisma.opportunity.update({
    where: { id },
    data: {
      title: data.title,
      description: data.description,
      city: data.city ?? undefined,
      type: data.type ?? undefined,
    },
  });

  // تحديث المهارات (استبدال كامل إذا تم تمرير skillIds)
  if (data.skillIds) {
    await prisma.opportunitySkill.deleteMany({ where: { opportunityId: id } });
    await prisma.opportunitySkill.createMany({
      data: data.skillIds.map((skillId) => ({ opportunityId: id, skillId, weight: 1 })),
      skipDuplicates: true,
    });
  }

  await audit(req, 'OPPORTUNITY_UPDATE', 'Opportunity', id, { patch: data });
  res.json(updated);
});

// Update skills for an opportunity (replace all)
const oppSkillsSchema = z.object({
  skillIds: z.array(z.number().int()).optional(),
  skills: z
    .array(z.object({ skillId: z.number().int(), weight: z.number().int().min(1).max(5).default(1) }))
    .optional(),
});

companyRouter.put('/opportunities/:id/skills', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const id = Number(req.params.id);
  const data = oppSkillsSchema.parse(req.body);

  const opp = await prisma.opportunity.findUnique({ where: { id } });
  if (!opp || opp.companyId !== company.id) return res.status(404).json({ message: 'Opportunity not found' });

  const rows = data.skills
    ? data.skills.map((x) => ({ opportunityId: id, skillId: x.skillId, weight: x.weight ?? 1 }))
    : (data.skillIds ?? []).map((skillId) => ({ opportunityId: id, skillId, weight: 1 }));

  await prisma.opportunitySkill.deleteMany({ where: { opportunityId: id } });
  if (rows.length) {
    await prisma.opportunitySkill.createMany({ data: rows, skipDuplicates: true });
  }

  const full = await prisma.opportunity.findUnique({
    where: { id },
    include: { skills: { include: { skill: true } } },
  });
  res.json(full);
});

companyRouter.post('/opportunities/:id/toggle', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const id = Number(req.params.id);
  const opp = await prisma.opportunity.findUnique({ where: { id } });
  if (!opp || opp.companyId !== company.id) return res.status(404).json({ message: 'Opportunity not found' });

  const updated = await prisma.opportunity.update({ where: { id }, data: { isActive: !opp.isActive } });
  await audit(req, 'OPPORTUNITY_TOGGLE', 'Opportunity', id, { isActive: updated.isActive });
  res.json(updated);
});

companyRouter.delete('/opportunities/:id', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const id = Number(req.params.id);
  const opp = await prisma.opportunity.findUnique({ where: { id } });
  if (!opp || opp.companyId !== company.id) return res.status(404).json({ message: 'Opportunity not found' });
  await prisma.opportunity.delete({ where: { id } });
  await audit(req, 'OPPORTUNITY_DELETE', 'Opportunity', id);
  res.json({ ok: true });
});

// -------- Applications list (read-only) --------
companyRouter.get('/applications', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const oppIds = await prisma.opportunity.findMany({ where: { companyId: company.id }, select: { id: true } });
  const ids = oppIds.map((x) => x.id);

  const status = req.query.status ? String(req.query.status) : null;
  const opportunityId = req.query.opportunityId ? Number(req.query.opportunityId) : null;
  const q = String(req.query.q ?? '').trim();

  const page = Math.max(Number(req.query.page ?? 1), 1);
  const limit = Math.min(Math.max(Number(req.query.limit ?? 20), 1), 100);
  const skip = (page - 1) * limit;

  const where: any = {
    opportunityId: { in: ids },
    ...(status ? { status: status as any } : {}),
    ...(opportunityId ? { opportunityId } : {}),
    ...(q
      ? {
          student: {
            user: {
              OR: [
                { name: { contains: q, mode: 'insensitive' } },
                { email: { contains: q, mode: 'insensitive' } },
              ],
            },
          },
        }
      : {}),
  };

  const [total, items] = await Promise.all([
    prisma.application.count({ where }),
    prisma.application.findMany({
      where,
      include: { student: { include: { user: true } }, opportunity: true },
      orderBy: { createdAt: 'desc' },
      skip,
      take: limit,
    }),
  ]);

  res.json({ page, limit, total, items });
});

// Student details (only if the student applied to one of company opportunities)
companyRouter.get('/students/:id', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const studentId = Number(req.params.id);

  const oppIds = await prisma.opportunity.findMany({ where: { companyId: company.id }, select: { id: true } });
  const ids = oppIds.map((x) => x.id);

  const has = await prisma.application.findFirst({
    where: { studentId, opportunityId: { in: ids } },
    select: { id: true },
  });
  if (!has) return res.status(403).json({ message: 'Forbidden' });

  const st = await prisma.student.findUnique({
    where: { id: studentId },
    include: {
      user: true,
      skills: { include: { skill: true } },
      projects: true,
      certificates: true,
      cvProfile: true,
      university: true,
    },
  });
  if (!st) return res.status(404).json({ message: 'Student not found' });
  res.json(st);
});

// Company analytics (MVP)
companyRouter.get('/reports/overview', async (req, res) => {
  const company = await getCompany((req as any).user.id);

  const opp = await prisma.opportunity.findMany({ where: { companyId: company.id }, select: { id: true } });
  const oppIds = opp.map((x) => x.id);

  const [opportunities, activeOpportunities, applications] = await Promise.all([
    prisma.opportunity.count({ where: { companyId: company.id } }),
    prisma.opportunity.count({ where: { companyId: company.id, isActive: true } }),
    prisma.application.count({ where: { opportunityId: { in: oppIds } } }),
  ]);

  const statusDist = await prisma.application.groupBy({
    by: ['status'],
    where: { opportunityId: { in: oppIds } },
    _count: { status: true },
  });

  const os = await prisma.opportunitySkill.findMany({
    where: { opportunityId: { in: oppIds } },
    include: { skill: true },
    take: 5000,
  });
  const counts = new Map<string, number>();
  for (const x of os) counts.set(x.skill.name, (counts.get(x.skill.name) ?? 0) + 1);
  const topSkills = [...counts.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 12)
    .map(([name, count]) => ({ name, count }));

  res.json({ opportunities, activeOpportunities, applications, statusDist, topSkills });
});

const statusSchema = z.object({ status: z.enum(['SUBMITTED', 'REVIEWED', 'ACCEPTED', 'REJECTED']) });

companyRouter.patch('/applications/:id/status', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const id = Number(req.params.id);
  const { status } = statusSchema.parse(req.body);

  const app = await prisma.application.findUnique({
    where: { id },
    include: { opportunity: true, student: true },
  });
  if (!app) return res.status(404).json({ message: 'Application not found' });
  if (app.opportunity.companyId !== company.id) return res.status(403).json({ message: 'Forbidden' });

  const updated = await prisma.application.update({ where: { id }, data: { status: status as any } });

  // إشعار للطالب عند تغيير الحالة
  const title = 'تحديث حالة الطلب';
  const body = `تم تحديث حالة طلبك إلى: ${status}`;
  await prisma.notification.create({ data: { studentId: app.studentId, title, body } });

  await audit(req, 'APPLICATION_STATUS_UPDATE', 'Application', id, { status });
  res.json(updated);
});

// -------- Curriculum Feedback --------
const feedbackSchema = z.object({
  courseId: z.number().int().optional(),
  outcomeId: z.number().int().optional(),
  rating: z.number().int().min(1).max(5),
  comment: z.string().min(2).max(2000).optional(),
});

companyRouter.post('/feedback', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const data = feedbackSchema.parse(req.body);
  if (!data.courseId && !data.outcomeId) {
    return res.status(400).json({ message: 'courseId or outcomeId is required' });
  }

  const created = await prisma.feedback.create({
    data: {
      companyId: company.id,
      courseId: data.courseId ?? null,
      outcomeId: data.outcomeId ?? null,
      rating: data.rating,
      comment: data.comment ?? null,
    },
  });
  await audit(req, 'FEEDBACK_CREATE', 'Feedback', created.id, { rating: created.rating, courseId: created.courseId, outcomeId: created.outcomeId });
  res.json(created);
});

companyRouter.get('/feedback', async (req, res) => {
  const company = await getCompany((req as any).user.id);
  const items = await prisma.feedback.findMany({
    where: { companyId: company.id },
    include: { course: true, outcome: true },
    orderBy: { createdAt: 'desc' },
    take: 200,
  });
  res.json(items);
});
