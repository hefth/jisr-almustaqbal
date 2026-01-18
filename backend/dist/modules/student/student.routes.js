"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.studentRouter = void 0;
const express_1 = require("express");
const zod_1 = require("zod");
const multer_1 = __importDefault(require("multer"));
const path_1 = __importDefault(require("path"));
const fs_1 = __importDefault(require("fs"));
const prisma_1 = require("../../prisma");
const authJwt_1 = require("../../middlewares/authJwt");
const allowRoles_1 = require("../../middlewares/allowRoles");
exports.studentRouter = (0, express_1.Router)();
exports.studentRouter.use(authJwt_1.authJwt, (0, allowRoles_1.allowRoles)(['STUDENT']));
// ---------- Uploads (local) ----------
const uploadsDir = path_1.default.join(process.cwd(), 'uploads');
if (!fs_1.default.existsSync(uploadsDir))
    fs_1.default.mkdirSync(uploadsDir, { recursive: true });
const storage = multer_1.default.diskStorage({
    destination: (_req, _file, cb) => cb(null, uploadsDir),
    filename: (_req, file, cb) => {
        const ext = path_1.default.extname(file.originalname || '').slice(0, 10) || '';
        const safe = `${Date.now()}_${Math.random().toString(16).slice(2)}`;
        cb(null, `${safe}${ext}`);
    },
});
const upload = (0, multer_1.default)({
    storage,
    limits: { fileSize: 10 * 1024 * 1024 }, // 10MB
});
async function getStudent(userId) {
    const st = await prisma_1.prisma.student.findUnique({ where: { userId } });
    if (!st)
        throw new Error('STUDENT_PROFILE_MISSING');
    return st;
}
// ---------- Profile ----------
exports.studentRouter.get('/profile', async (req, res) => {
    const st = await getStudent(req.user.id);
    const full = await prisma_1.prisma.student.findUnique({
        where: { id: st.id },
        include: { projects: true, certificates: true, cvProfile: true },
    });
    res.json(full);
});
// ---------- Academic Journey (رحلتي الدراسية) ----------
exports.studentRouter.get('/journey', async (req, res) => {
    const st = await getStudent(req.user.id);
    const uni = st.universityId
        ? await prisma_1.prisma.university.findUnique({ where: { id: st.universityId } })
        : null;
    const courses = st.universityId
        ? await prisma_1.prisma.course.findMany({
            where: { universityId: st.universityId },
            include: { outcomes: { include: { outcome: true } } },
            orderBy: { id: 'desc' },
            take: 200,
        })
        : [];
    // feedback summary per outcome
    const outcomeIds = courses.flatMap((c) => c.outcomes.map((co) => co.outcomeId));
    const feedbacks = outcomeIds.length
        ? await prisma_1.prisma.feedback.findMany({ where: { outcomeId: { in: outcomeIds } } })
        : [];
    const avgOutcome = new Map();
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
exports.studentRouter.post('/upload/cv', upload.single('file'), async (req, res) => {
    const st = await getStudent(req.user.id);
    const f = req.file;
    if (!f)
        return res.status(400).json({ message: 'file is required' });
    const publicUrl = `${req.protocol}://${req.get('host')}/uploads/${f.filename}`;
    const existing = await prisma_1.prisma.cVProfile.findUnique({ where: { studentId: st.id } });
    const current = existing?.content ?? {};
    const next = { ...current, pdfUrl: publicUrl, pdfUpdatedAt: new Date().toISOString() };
    const up = await prisma_1.prisma.cVProfile.upsert({
        where: { studentId: st.id },
        create: { studentId: st.id, content: next },
        update: { content: next },
    });
    res.json({ ok: true, url: publicUrl, cvProfile: up });
});
// ---------- Upload certificate file & create certificate record ----------
const certUploadSchema = zod_1.z.object({ title: zod_1.z.string().min(2), issuer: zod_1.z.string().optional().nullable() });
exports.studentRouter.post('/upload/certificate', upload.single('file'), async (req, res) => {
    const st = await getStudent(req.user.id);
    const body = certUploadSchema.parse(req.body);
    const f = req.file;
    if (!f)
        return res.status(400).json({ message: 'file is required' });
    const publicUrl = `${req.protocol}://${req.get('host')}/uploads/${f.filename}`;
    const created = await prisma_1.prisma.certificate.create({
        data: { studentId: st.id, title: body.title, issuer: body.issuer ?? null, url: publicUrl },
    });
    res.json({ ok: true, url: publicUrl, certificate: created });
});
const profileSchema = zod_1.z.object({
    major: zod_1.z.string().min(2).optional().nullable(),
    level: zod_1.z.number().int().optional().nullable(),
    bio: zod_1.z.string().min(2).max(2000).optional().nullable(),
});
exports.studentRouter.put('/profile', async (req, res) => {
    const st = await getStudent(req.user.id);
    const data = profileSchema.parse(req.body);
    const updated = await prisma_1.prisma.student.update({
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
exports.studentRouter.get('/skills', async (req, res) => {
    const st = await getStudent(req.user.id);
    const skills = await prisma_1.prisma.studentSkill.findMany({
        where: { studentId: st.id },
        include: { skill: true },
        orderBy: { updatedAt: 'desc' },
    });
    res.json(skills);
});
const assessSchema = zod_1.z.object({ selfLevel: zod_1.z.number().int().min(0).max(5) });
exports.studentRouter.put('/skills/:skillId/self-assess', async (req, res) => {
    const st = await getStudent(req.user.id);
    const skillId = Number(req.params.skillId);
    const { selfLevel } = assessSchema.parse(req.body);
    const up = await prisma_1.prisma.studentSkill.upsert({
        where: { studentId_skillId: { studentId: st.id, skillId } },
        create: { studentId: st.id, skillId, selfLevel },
        update: { selfLevel },
    });
    res.json(up);
});
const evidenceSchema = zod_1.z.object({ evidenceUrl: zod_1.z.string().url() });
exports.studentRouter.put('/skills/:skillId/evidence', async (req, res) => {
    const st = await getStudent(req.user.id);
    const skillId = Number(req.params.skillId);
    const { evidenceUrl } = evidenceSchema.parse(req.body);
    const up = await prisma_1.prisma.studentSkill.upsert({
        where: { studentId_skillId: { studentId: st.id, skillId } },
        create: { studentId: st.id, skillId, evidenceUrl, selfLevel: 0 },
        update: { evidenceUrl },
    });
    res.json(up);
});
exports.studentRouter.get('/skills/recommendations', async (_req, res) => {
    // توصيات بسيطة: أعلى مهارات مطلوبة في الفرص النشطة
    const oppSkills = await prisma_1.prisma.opportunitySkill.findMany({
        where: { opportunity: { isActive: true } },
        include: { skill: true },
        take: 500,
    });
    const m = new Map();
    for (const os of oppSkills) {
        const prev = m.get(os.skillId);
        if (!prev)
            m.set(os.skillId, { name: os.skill.name, count: 1 });
        else
            prev.count++;
    }
    const recommendations = [...m.entries()]
        .map(([skillId, v]) => ({ skillId, name: v.name, count: v.count }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 20);
    res.json({ recommendations });
});
// ---------- Projects / Certificates ----------
const projectSchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
    description: zod_1.z.string().max(2000).optional().nullable(),
    url: zod_1.z.string().url().optional().nullable(),
});
exports.studentRouter.post('/projects', async (req, res) => {
    const st = await getStudent(req.user.id);
    const data = projectSchema.parse(req.body);
    const created = await prisma_1.prisma.project.create({
        data: {
            studentId: st.id,
            title: data.title,
            description: data.description ?? null,
            url: data.url ?? null,
        },
    });
    res.json(created);
});
const certSchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
    issuer: zod_1.z.string().optional().nullable(),
    url: zod_1.z.string().url().optional().nullable(),
});
exports.studentRouter.post('/certificates', async (req, res) => {
    const st = await getStudent(req.user.id);
    const data = certSchema.parse(req.body);
    const created = await prisma_1.prisma.certificate.create({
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
exports.studentRouter.post('/cv/generate', async (req, res) => {
    const st = await getStudent(req.user.id);
    const full = await prisma_1.prisma.student.findUnique({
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
    const up = await prisma_1.prisma.cVProfile.upsert({
        where: { studentId: st.id },
        create: { studentId: st.id, content },
        update: { content },
    });
    res.json(up);
});
exports.studentRouter.get('/cv/latest', async (req, res) => {
    const st = await getStudent(req.user.id);
    const cv = await prisma_1.prisma.cVProfile.findUnique({ where: { studentId: st.id } });
    res.json(cv);
});
// ---------- Opportunities / Apply ----------
exports.studentRouter.get('/opportunities', async (req, res) => {
    const q = String(req.query.q ?? '').trim();
    const list = await prisma_1.prisma.opportunity.findMany({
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
const applySchema = zod_1.z.object({ opportunityId: zod_1.z.number().int() });
exports.studentRouter.post('/applications', async (req, res) => {
    const st = await getStudent(req.user.id);
    const { opportunityId } = applySchema.parse(req.body);
    // matchScore: overlap of required skills with student's skills (>=3)
    const oppSkills = await prisma_1.prisma.opportunitySkill.findMany({
        where: { opportunityId },
        select: { skillId: true },
    });
    const required = new Set(oppSkills.map((x) => x.skillId));
    const my = await prisma_1.prisma.studentSkill.findMany({ where: { studentId: st.id, selfLevel: { gte: 3 } } });
    const have = new Set(my.map((x) => x.skillId));
    let overlap = 0;
    for (const s of required)
        if (have.has(s))
            overlap++;
    const score = required.size ? Math.round((overlap / required.size) * 100) : 0;
    const created = await prisma_1.prisma.application.upsert({
        where: { opportunityId_studentId: { opportunityId, studentId: st.id } },
        create: { opportunityId, studentId: st.id, matchScore: score },
        update: { matchScore: score },
    });
    // إشعار للطالب
    await prisma_1.prisma.notification.create({
        data: {
            studentId: st.id,
            title: 'تم تقديم الطلب',
            body: `تم تقديم طلبك على الفرصة رقم ${opportunityId} (نسبة التطابق: ${score}%)`,
        },
    });
    res.json(created);
});
// ---------- Notifications ----------
exports.studentRouter.get('/notifications', async (req, res) => {
    const st = await getStudent(req.user.id);
    const list = await prisma_1.prisma.notification.findMany({
        where: { studentId: st.id },
        orderBy: { createdAt: 'desc' },
        take: 100,
    });
    res.json(list);
});
