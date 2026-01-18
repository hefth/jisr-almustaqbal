import { Router } from 'express';
import { z } from 'zod';
import multer from 'multer';
import path from 'path';
import fs from 'fs';
import crypto from 'crypto';

import { prisma } from '../../prisma';
import { authJwt } from '../../middlewares/authJwt';
import { allowRoles } from '../../middlewares/allowRoles';

export const studentRouter = Router();
studentRouter.use(authJwt, allowRoles(['STUDENT']));

// ---------- Uploads (local) ----------
const uploadsDir = path.join(process.cwd(), 'uploads');
if (!fs.existsSync(uploadsDir)) fs.mkdirSync(uploadsDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadsDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname || '').slice(0, 10) || '';
    const safe = `${Date.now()}_${Math.random().toString(16).slice(2)}`;
    cb(null, `${safe}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
});

async function getStudent(userId: number) {
  const st = await prisma.student.findUnique({ where: { userId } });
  if (!st) throw new Error('STUDENT_PROFILE_MISSING');
  return st;
}

// ---------- Profile ----------
studentRouter.get('/profile', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const full = await prisma.student.findUnique({
    where: { id: st.id },
    include: { projects: true, certificates: true, cvProfile: true },
  });
  res.json(full);
});

// ---------- Academic Journey (رحلتي الدراسية) ----------
studentRouter.get('/journey', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const uni = st.universityId
    ? await prisma.university.findUnique({ where: { id: st.universityId } })
    : null;

  const courses = st.universityId
    ? await prisma.course.findMany({
        where: { universityId: st.universityId },
        include: { outcomes: { include: { outcome: true } } },
        orderBy: { id: 'desc' },
        take: 200,
      })
    : [];

  // feedback summary per outcome
  const outcomeIds = courses.flatMap((c) => c.outcomes.map((co) => co.outcomeId));
  const feedbacks = outcomeIds.length
    ? await prisma.feedback.findMany({ where: { outcomeId: { in: outcomeIds } } })
    : [];

  const avgOutcome = new Map<number, { avg: number; count: number }>();
  for (const oid of outcomeIds) {
    const items = feedbacks.filter((f) => f.outcomeId === oid);
    const avg = items.length ? Math.round((items.reduce((a, x) => a + x.rating, 0) / items.length) * 10) / 10 : 0;
    avgOutcome.set(oid, { avg, count: items.length });
  }

  res.json({
    university: uni ? { id: uni.id, name: uni.name } : null,
    student: { id: st.id, major: st.major, level: st.level },
    courses: courses.map((c) => ({
      id: c.id,
      title: c.title,
      code: c.code,
      outcomes: c.outcomes.map((co) => ({
        id: co.outcomeId,
        title: co.outcome.title,
        feedbackAvg: avgOutcome.get(co.outcomeId)?.avg ?? 0,
        feedbackCount: avgOutcome.get(co.outcomeId)?.count ?? 0,
      })),
    })),
  });
});

// ---------- Upload CV PDF (stores url in CVProfile.content.pdfUrl) ----------
studentRouter.post('/upload/cv', upload.single('file'), async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const f = (req as any).file as Express.Multer.File | undefined;
  if (!f) return res.status(400).json({ message: 'file is required' });

  const publicUrl = `${req.protocol}://${req.get('host')}/uploads/${f.filename}`;
  const existing = await prisma.cVProfile.findUnique({ where: { studentId: st.id } });
  const current = (existing?.content as any) ?? {};
  const next = { ...current, pdfUrl: publicUrl, pdfUpdatedAt: new Date().toISOString() };

  const up = await prisma.cVProfile.upsert({
    where: { studentId: st.id },
    create: { studentId: st.id, content: next },
    update: { content: next },
  });

  res.json({ ok: true, url: publicUrl, cvProfile: up });
});

// ---------- Upload certificate file & create certificate record ----------
const certUploadSchema = z.object({ title: z.string().min(2), issuer: z.string().optional().nullable() });
studentRouter.post('/upload/certificate', upload.single('file'), async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const body = certUploadSchema.parse(req.body);
  const f = (req as any).file as Express.Multer.File | undefined;
  if (!f) return res.status(400).json({ message: 'file is required' });

  const publicUrl = `${req.protocol}://${req.get('host')}/uploads/${f.filename}`;
  const created = await prisma.certificate.create({
    data: { studentId: st.id, title: body.title, issuer: body.issuer ?? null, url: publicUrl },
  });

  res.json({ ok: true, url: publicUrl, certificate: created });
});

const profileSchema = z.object({
  major: z.string().min(2).optional().nullable(),
  level: z.number().int().optional().nullable(),
  bio: z.string().min(2).max(2000).optional().nullable(),
});

studentRouter.put('/profile', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const data = profileSchema.parse(req.body);
  const updated = await prisma.student.update({
    where: { id: st.id },
    data: {
      major: data.major ?? undefined,
      level: data.level ?? undefined,
      bio: data.bio ?? undefined,
    },
  });
  res.json(updated);
});

// ---------- Skills ----------
studentRouter.get('/skills', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const skills = await prisma.studentSkill.findMany({
    where: { studentId: st.id },
    include: { skill: true },
    orderBy: { updatedAt: 'desc' },
  });
  res.json(skills);
});

const assessSchema = z.object({ selfLevel: z.number().int().min(0).max(5) });

studentRouter.put('/skills/:skillId/self-assess', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const skillId = Number(req.params.skillId);
  const { selfLevel } = assessSchema.parse(req.body);

  const up = await prisma.studentSkill.upsert({
    where: { studentId_skillId: { studentId: st.id, skillId } },
    create: { studentId: st.id, skillId, selfLevel },
    update: { selfLevel },
  });
  res.json(up);
});

const evidenceSchema = z.object({ evidenceUrl: z.string().url() });

studentRouter.put('/skills/:skillId/evidence', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const skillId = Number(req.params.skillId);
  const { evidenceUrl } = evidenceSchema.parse(req.body);

  const up = await prisma.studentSkill.upsert({
    where: { studentId_skillId: { studentId: st.id, skillId } },
    create: { studentId: st.id, skillId, evidenceUrl, selfLevel: 0 },
    update: { evidenceUrl },
  });
  res.json(up);
});

studentRouter.get('/skills/recommendations', async (_req, res) => {
  // توصيات بسيطة: أعلى مهارات مطلوبة في الفرص النشطة
  const oppSkills = await prisma.opportunitySkill.findMany({
    where: { opportunity: { isActive: true } },
    include: { skill: true },
    take: 500,
  });
  const m = new Map<number, { name: string; count: number }>();
  for (const os of oppSkills) {
    const prev = m.get(os.skillId);
    if (!prev) m.set(os.skillId, { name: os.skill.name, count: 1 });
    else prev.count++;
  }
  const recommendations = [...m.entries()]
    .map(([skillId, v]) => ({ skillId, name: v.name, count: v.count }))
    .sort((a, b) => b.count - a.count)
    .slice(0, 20);
  res.json({ recommendations });
});

// ---------- Projects / Certificates ----------
const projectSchema = z.object({
  title: z.string().min(2),
  description: z.string().max(2000).optional().nullable(),
  url: z.string().url().optional().nullable(),
});

studentRouter.post('/projects', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const data = projectSchema.parse(req.body);
  const created = await prisma.project.create({
    data: {
      studentId: st.id,
      title: data.title,
      description: data.description ?? null,
      url: data.url ?? null,
    },
  });
  res.json(created);
});

const certSchema = z.object({
  title: z.string().min(2),
  issuer: z.string().optional().nullable(),
  url: z.string().url().optional().nullable(),
});

studentRouter.post('/certificates', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const data = certSchema.parse(req.body);
  const created = await prisma.certificate.create({
    data: {
      studentId: st.id,
      title: data.title,
      issuer: data.issuer ?? null,
      url: data.url ?? null,
    },
  });
  res.json(created);
});

// ---------- CV ----------
studentRouter.post('/cv/generate', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const full = await prisma.student.findUnique({
    where: { id: st.id },
    include: { projects: true, certificates: true, skills: { include: { skill: true } }, user: true },
  });
  const content = {
    name: full?.user.name,
    email: full?.user.email,
    major: full?.major,
    level: full?.level,
    bio: full?.bio,
    skills: full?.skills.map((x) => ({ name: x.skill.name, level: x.selfLevel, evidenceUrl: x.evidenceUrl })),
    projects: full?.projects,
    certificates: full?.certificates,
    generatedAt: new Date().toISOString(),
  };

  const up = await prisma.cVProfile.upsert({
    where: { studentId: st.id },
    create: { studentId: st.id, content },
    update: { content },
  });
  res.json(up);
});

// ---------- Share CV publicly (returns public link) ----------
studentRouter.post('/cv/share', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const cv = await prisma.cVProfile.findUnique({ where: { studentId: st.id } });
  if (!cv) return res.status(404).json({ message: 'CV not found' });

  // enable share + generate token if missing
  const token = cv.shareToken ?? crypto.randomBytes(18).toString('hex');
  const up = await prisma.cVProfile.update({
    where: { studentId: st.id },
    data: { shareEnabled: true, shareToken: token },
  });

  const publicUrl = `${req.protocol}://${req.get('host')}/public/cv/${token}`;
  res.json({ ok: true, publicUrl, cvProfile: up });
});

studentRouter.post('/cv/unshare', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const cv = await prisma.cVProfile.findUnique({ where: { studentId: st.id } });
  if (!cv) return res.status(404).json({ message: 'CV not found' });

  const up = await prisma.cVProfile.update({
    where: { studentId: st.id },
    data: { shareEnabled: false },
  });
  res.json({ ok: true, cvProfile: up });
});

studentRouter.get('/cv/latest', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const cv = await prisma.cVProfile.findUnique({ where: { studentId: st.id } });
  res.json(cv);
});

// ---------- Opportunities / Apply ----------
studentRouter.get('/opportunities', async (req, res) => {
  const q = String(req.query.q ?? '').trim();
  const list = await prisma.opportunity.findMany({
    where: {
      isActive: true,
      ...(q
        ? {
            OR: [
              { title: { contains: q, mode: 'insensitive' } },
              { description: { contains: q, mode: 'insensitive' } },
            ],
          }
        : {}),
    },
    include: { company: true, skills: { include: { skill: true } } },
    orderBy: { createdAt: 'desc' },
    take: 200,
  });
  res.json(list);
});

const applySchema = z.object({ opportunityId: z.number().int() });

studentRouter.post('/applications', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const { opportunityId } = applySchema.parse(req.body);

  // matchScore: overlap of required skills with student's skills (>=3)
  const oppSkills = await prisma.opportunitySkill.findMany({
    where: { opportunityId },
    select: { skillId: true },
  });
  const required = new Set(oppSkills.map((x) => x.skillId));
  const my = await prisma.studentSkill.findMany({ where: { studentId: st.id, selfLevel: { gte: 3 } } });
  const have = new Set(my.map((x) => x.skillId));

  let overlap = 0;
  for (const s of required) if (have.has(s)) overlap++;
  const score = required.size ? Math.round((overlap / required.size) * 100) : 0;

  const created = await prisma.application.upsert({
    where: { opportunityId_studentId: { opportunityId, studentId: st.id } },
    create: { opportunityId, studentId: st.id, matchScore: score },
    update: { matchScore: score },
  });

  // إشعار للطالب
  await prisma.notification.create({
    data: {
      studentId: st.id,
      title: 'تم تقديم الطلب',
      body: `تم تقديم طلبك على الفرصة رقم ${opportunityId} (نسبة التطابق: ${score}%)`,
    },
  });

  res.json(created);
});

// ---------- Notifications ----------
studentRouter.get('/notifications', async (req, res) => {
  const st = await getStudent((req as any).user.id);
  const list = await prisma.notification.findMany({
    where: { studentId: st.id },
    orderBy: { createdAt: 'desc' },
    take: 100,
  });
  res.json(list);
});
