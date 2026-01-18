import { Router } from 'express';
import { z } from 'zod';

import { prisma } from '../../prisma';
import { authJwt } from '../../middlewares/authJwt';
import { allowRoles } from '../../middlewares/allowRoles';
import { audit } from '../../utils/audit';

export const universityRouter = Router();
universityRouter.use(authJwt, allowRoles(['UNIVERSITY']));

async function getUniversity(userId: number) {
  const uni = await prisma.university.findUnique({ where: { userId } });
  if (!uni) throw new Error('UNIVERSITY_PROFILE_MISSING');
  return uni;
}

// =========================
// Courses
// =========================
const courseSchema = z.object({
  title: z.string().min(2),
  code: z.string().min(1).optional().nullable(),
});

universityRouter.get('/courses', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const q = String(req.query.q ?? '').trim();
  const page = Math.max(Number(req.query.page ?? 1), 1);
  const limit = Math.min(Math.max(Number(req.query.limit ?? 20), 1), 100);
  const skip = (page - 1) * limit;

  const where: any = {
    universityId: uni.id,
    ...(q
      ? {
          OR: [
            { title: { contains: q, mode: 'insensitive' } },
            { code: { contains: q, mode: 'insensitive' } },
          ],
        }
      : {}),
  };

  const [total, items] = await Promise.all([
    prisma.course.count({ where }),
    prisma.course.findMany({
      where,
      include: { outcomes: { include: { outcome: true } } },
      orderBy: { id: 'desc' },
      skip,
      take: limit,
    }),
  ]);

  res.json({ page, limit, total, items });
});

universityRouter.post('/courses', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const data = courseSchema.parse(req.body);
  const created = await prisma.course.create({
    data: {
      universityId: uni.id,
      title: data.title,
      code: data.code ?? null,
    },
  });
  res.json(created);
  await audit(req, 'COURSE_CREATE', 'Course', created.id, { title: created.title, code: created.code });
});

universityRouter.put('/courses/:id', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const id = Number(req.params.id);
  const data = courseSchema.partial().parse(req.body);

  const course = await prisma.course.findUnique({ where: { id } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });

  const updated = await prisma.course.update({
    where: { id },
    data: {
      title: data.title,
      code: data.code ?? undefined,
    },
  });
  res.json(updated);
  await audit(req, 'COURSE_UPDATE', 'Course', updated.id, { patch: data });
});

universityRouter.delete('/courses/:id', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const id = Number(req.params.id);
  const course = await prisma.course.findUnique({ where: { id } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });
  await prisma.course.delete({ where: { id } });
  await audit(req, 'COURSE_DELETE', 'Course', id);
  res.json({ ok: true });
});

// =========================
// Learning Outcomes (global list + attach to course)
// =========================
const outcomeSchema = z.object({
  title: z.string().min(2),
});

universityRouter.get('/outcomes', async (_req, res) => {
  const list = await prisma.learningOutcome.findMany({
    orderBy: { id: 'desc' },
    take: 1000,
  });
  res.json(list);
});

universityRouter.post('/outcomes', async (req, res) => {
  const data = outcomeSchema.parse(req.body);
  const created = await prisma.learningOutcome.create({ data: { title: data.title } });
  res.json(created);
  await audit(req, 'COURSE_CREATE', 'Course', created.id, { title: created.title, code: created.code });
});

const attachSchema = z.object({
  courseId: z.number().int(),
  outcomeId: z.number().int(),
});

universityRouter.post('/courses/attach-outcome', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const data = attachSchema.parse(req.body);

  const course = await prisma.course.findUnique({ where: { id: data.courseId } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });

  const outcome = await prisma.learningOutcome.findUnique({ where: { id: data.outcomeId } });
  if (!outcome) return res.status(404).json({ message: 'Outcome not found' });

  const link = await prisma.courseOutcome.upsert({
    where: { courseId_outcomeId: { courseId: data.courseId, outcomeId: data.outcomeId } },
    create: { courseId: data.courseId, outcomeId: data.outcomeId },
    update: {},
  });

  res.json(link);
});

universityRouter.get('/courses/:id/outcomes', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const courseId = Number(req.params.id);
  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });
  const list = await prisma.courseOutcome.findMany({
    where: { courseId },
    include: { outcome: true },
    orderBy: { id: 'desc' },
  });
  res.json(list);
});

universityRouter.delete('/courses/:courseId/outcomes/:outcomeId', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const courseId = Number(req.params.courseId);
  const outcomeId = Number(req.params.outcomeId);

  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });

  await prisma.courseOutcome.delete({
    where: { courseId_outcomeId: { courseId, outcomeId } },
  });
  res.json({ ok: true });
});

// =========================
// Students
// =========================
universityRouter.get('/students', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const q = String(req.query.q ?? '').trim();
  const page = Math.max(Number(req.query.page ?? 1), 1);
  const limit = Math.min(Math.max(Number(req.query.limit ?? 20), 1), 100);
  const skip = (page - 1) * limit;

  const where: any = {
    universityId: uni.id,
    ...(q
      ? {
          user: {
            OR: [
              { name: { contains: q, mode: 'insensitive' } },
              { email: { contains: q, mode: 'insensitive' } },
            ],
          },
        }
      : {}),
  };

  const [total, items] = await Promise.all([
    prisma.student.count({ where }),
    prisma.student.findMany({
      where,
      include: { user: true },
      orderBy: { id: 'desc' },
      skip,
      take: limit,
    }),
  ]);

  res.json({ page, limit, total, items });
});

universityRouter.get('/students/:id/profile', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const id = Number(req.params.id);
  const st = await prisma.student.findUnique({
    where: { id },
    include: {
      user: true,
      skills: { include: { skill: true } },
      projects: true,
      certificates: true,
      cvProfile: true,
    },
  });
  if (!st || st.universityId !== uni.id) return res.status(404).json({ message: 'Student not found' });
  res.json(st);
});

const uniNotifSchema = z.object({
  studentId: z.number().int(),
  title: z.string().min(2),
  body: z.string().min(2),
});

universityRouter.post('/notifications', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const data = uniNotifSchema.parse(req.body);
  const st = await prisma.student.findUnique({ where: { id: data.studentId } });
  if (!st || st.universityId !== uni.id) return res.status(400).json({ message: 'Student not in your university' });
  const n = await prisma.notification.create({
    data: { studentId: data.studentId, title: data.title, body: data.body },
  });
  await audit(req, 'UNIVERSITY_NOTIFICATION', 'Notification', n.id, { studentId: data.studentId });
  res.json(n);
});

// =========================
// Reports
// =========================
// LO attainment based on feedback ratings (1..5) => 0..100
universityRouter.get('/reports/lo-attainment', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const courseId = req.query.courseId ? Number(req.query.courseId) : null;

  const course = courseId
    ? await prisma.course.findUnique({
        where: { id: courseId },
        include: { outcomes: { include: { outcome: true } } },
      })
    : await prisma.course.findFirst({
        where: { universityId: uni.id },
        include: { outcomes: { include: { outcome: true } } },
        orderBy: { id: 'asc' },
      });

  if (!course || course.universityId !== uni.id) return res.json({ courseId: null, courseTitle: null, results: [] });

  const outcomeIds = course.outcomes.map((x) => x.outcomeId);
  const feedbacks = outcomeIds.length
    ? await prisma.feedback.findMany({ where: { outcomeId: { in: outcomeIds } } })
    : [];

  const results = course.outcomes.map((co) => {
    const items = feedbacks.filter((f) => f.outcomeId === co.outcomeId);
    const avgRating = items.length ? items.reduce((a, x) => a + x.rating, 0) / items.length : 0;
    const attainmentAvg = Math.round((avgRating / 5) * 100);
    return {
      outcomeId: co.outcomeId,
      outcomeTitle: co.outcome.title,
      attainmentAvg,
      feedbackCount: items.length,
    };
  });

  res.json({ courseId: course.id, courseTitle: course.title, results });
});

// Skills gap (top skills in market)
universityRouter.get('/reports/skills-gap', async (req, res) => {
  await getUniversity((req as any).user.id);

  const oppSkills = await prisma.opportunitySkill.findMany({
    where: { opportunity: { isActive: true } },
    include: { skill: true },
    take: 5000,
  });
  const counts = new Map<string, number>();
  for (const s of oppSkills) counts.set(s.skill.name, (counts.get(s.skill.name) ?? 0) + 1);
  const top = [...counts.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 15)
    .map(([name, count]) => ({ name, count }));
  res.json({ topRequiredSkills: top });
});

// Impact report (market demand vs student coverage) - curriculum mapping not available in current schema
universityRouter.get('/reports/impact', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const topN = req.query.top ? Math.min(Number(req.query.top), 30) : 12;

  const oppSkills = await prisma.opportunitySkill.findMany({
    where: { opportunity: { isActive: true } },
    include: { skill: true },
    take: 5000,
  });
  const demand = new Map<number, { name: string; count: number }>();
  for (const os of oppSkills) {
    const prev = demand.get(os.skillId);
    if (!prev) demand.set(os.skillId, { name: os.skill.name, count: 1 });
    else prev.count++;
  }
  const topSkills = [...demand.entries()]
    .map(([skillId, v]) => ({ skillId, skillName: v.name, demandCount: v.count }))
    .sort((a, b) => b.demandCount - a.demandCount)
    .slice(0, topN);

  const students = await prisma.student.findMany({ where: { universityId: uni.id }, select: { id: true } });
  const studentIds = students.map((s) => s.id);
  const skillIds = topSkills.map((x) => x.skillId);
  const stSkills = await prisma.studentSkill.findMany({
    where: { studentId: { in: studentIds }, skillId: { in: skillIds } },
  });
  const bySkill = new Map<number, number>();
  for (const ss of stSkills) {
    if (ss.selfLevel >= 3) bySkill.set(ss.skillId, (bySkill.get(ss.skillId) ?? 0) + 1);
  }

  const results = topSkills.map((s) => {
    const have = bySkill.get(s.skillId) ?? 0;
    const pct = students.length ? Math.round((have / students.length) * 100) : 0;
    return { ...s, studentCoveragePct: pct };
  });

  res.json({ universityId: uni.id, studentsCount: students.length, results });
});

// =========================
// Market Overview
// =========================
universityRouter.get('/market/overview', async (req, res) => {
  await getUniversity((req as any).user.id);

  const recentOpp = await prisma.opportunity.findMany({
    where: { isActive: true },
    include: { company: true, skills: { include: { skill: true } } },
    orderBy: { createdAt: 'desc' },
    take: 20,
  });

  const allActiveOpp = await prisma.opportunity.findMany({
    where: { isActive: true },
    select: { city: true, type: true },
    take: 2000,
  });

  const oppSkills = await prisma.opportunitySkill.findMany({
    where: { opportunity: { isActive: true } },
    include: { skill: true },
    take: 5000,
  });

  const top = (pairs: [string, number][], n: number) =>
    pairs
      .sort((a, b) => b[1] - a[1])
      .slice(0, n)
      .map(([name, count]) => ({ name, count }));

  const skillsCount = new Map<string, number>();
  for (const s of oppSkills) skillsCount.set(s.skill.name, (skillsCount.get(s.skill.name) ?? 0) + 1);

  const cityCount = new Map<string, number>();
  const typeCount = new Map<string, number>();
  for (const o of allActiveOpp) {
    const c = o.city ?? 'غير محدد';
    const t = o.type ?? 'غير محدد';
    cityCount.set(c, (cityCount.get(c) ?? 0) + 1);
    typeCount.set(t, (typeCount.get(t) ?? 0) + 1);
  }

  res.json({
    topSkills: top([...skillsCount.entries()], 12),
    topCities: top([...cityCount.entries()], 10),
    topTypes: top([...typeCount.entries()], 10),
    recentOpportunities: recentOpp.map((o) => ({
      id: o.id,
      title: o.title,
      company: o.company.name,
      city: o.city,
      type: o.type,
      createdAt: o.createdAt,
      skills: o.skills.map((x) => x.skill.name),
    })),
  });
});

// =========================
// Feedback view (for university)
// =========================
universityRouter.get('/feedback', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const courseId = req.query.courseId ? Number(req.query.courseId) : null;

  if (courseId) {
    const course = await prisma.course.findUnique({ where: { id: courseId } });
    if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });
  }

  const items = await prisma.feedback.findMany({
    where: courseId ? { courseId } : undefined,
    include: { company: true, course: true, outcome: true },
    orderBy: { createdAt: 'desc' },
    take: 200,
  });
  res.json(items);
});

universityRouter.get('/feedback/summary', async (req, res) => {
  const uni = await getUniversity((req as any).user.id);
  const courseId = req.query.courseId ? Number(req.query.courseId) : null;
  if (!courseId) return res.status(400).json({ message: 'courseId is required' });

  const course = await prisma.course.findUnique({ where: { id: courseId } });
  if (!course || course.universityId !== uni.id) return res.status(404).json({ message: 'Course not found' });

  const items = await prisma.feedback.findMany({ where: { courseId } });
  const avg = items.length ? Math.round((items.reduce((a, x) => a + x.rating, 0) / items.length) * 10) / 10 : 0;
  const distribution = [1, 2, 3, 4, 5].map((r) => ({ rating: r, count: items.filter((x) => x.rating === r).length }));
  res.json({ courseId, courseTitle: course.title, avgRating: avg, distribution, total: items.length });
});
