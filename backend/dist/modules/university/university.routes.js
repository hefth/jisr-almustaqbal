"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.universityRouter = void 0;
const express_1 = require("express");
const zod_1 = require("zod");
const prisma_1 = require("../../prisma");
const authJwt_1 = require("../../middlewares/authJwt");
const allowRoles_1 = require("../../middlewares/allowRoles");
exports.universityRouter = (0, express_1.Router)();
exports.universityRouter.use(authJwt_1.authJwt, (0, allowRoles_1.allowRoles)(['UNIVERSITY']));
async function getUniversity(userId) {
    const uni = await prisma_1.prisma.university.findUnique({ where: { userId } });
    if (!uni)
        throw new Error('UNIVERSITY_PROFILE_MISSING');
    return uni;
}
// =========================
// Courses
// =========================
const courseSchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
    code: zod_1.z.string().min(1).optional().nullable(),
});
exports.universityRouter.get('/courses', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const list = await prisma_1.prisma.course.findMany({
        where: { universityId: uni.id },
        include: { outcomes: { include: { outcome: true } } },
        orderBy: { id: 'desc' },
        take: 500,
    });
    res.json(list);
});
exports.universityRouter.post('/courses', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const data = courseSchema.parse(req.body);
    const created = await prisma_1.prisma.course.create({
        data: {
            universityId: uni.id,
            title: data.title,
            code: data.code ?? null,
        },
    });
    res.json(created);
});
exports.universityRouter.put('/courses/:id', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const id = Number(req.params.id);
    const data = courseSchema.partial().parse(req.body);
    const course = await prisma_1.prisma.course.findUnique({ where: { id } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    const updated = await prisma_1.prisma.course.update({
        where: { id },
        data: {
            title: data.title,
            code: data.code ?? undefined,
        },
    });
    res.json(updated);
});
exports.universityRouter.delete('/courses/:id', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const id = Number(req.params.id);
    const course = await prisma_1.prisma.course.findUnique({ where: { id } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    await prisma_1.prisma.course.delete({ where: { id } });
    res.json({ ok: true });
});
// =========================
// Learning Outcomes (global list + attach to course)
// =========================
const outcomeSchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
});
exports.universityRouter.get('/outcomes', async (_req, res) => {
    const list = await prisma_1.prisma.learningOutcome.findMany({
        orderBy: { id: 'desc' },
        take: 1000,
    });
    res.json(list);
});
exports.universityRouter.post('/outcomes', async (req, res) => {
    const data = outcomeSchema.parse(req.body);
    const created = await prisma_1.prisma.learningOutcome.create({ data: { title: data.title } });
    res.json(created);
});
const attachSchema = zod_1.z.object({
    courseId: zod_1.z.number().int(),
    outcomeId: zod_1.z.number().int(),
});
exports.universityRouter.post('/courses/attach-outcome', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const data = attachSchema.parse(req.body);
    const course = await prisma_1.prisma.course.findUnique({ where: { id: data.courseId } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    const outcome = await prisma_1.prisma.learningOutcome.findUnique({ where: { id: data.outcomeId } });
    if (!outcome)
        return res.status(404).json({ message: 'Outcome not found' });
    const link = await prisma_1.prisma.courseOutcome.upsert({
        where: { courseId_outcomeId: { courseId: data.courseId, outcomeId: data.outcomeId } },
        create: { courseId: data.courseId, outcomeId: data.outcomeId },
        update: {},
    });
    res.json(link);
});
exports.universityRouter.get('/courses/:id/outcomes', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const courseId = Number(req.params.id);
    const course = await prisma_1.prisma.course.findUnique({ where: { id: courseId } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    const list = await prisma_1.prisma.courseOutcome.findMany({
        where: { courseId },
        include: { outcome: true },
        orderBy: { id: 'desc' },
    });
    res.json(list);
});
exports.universityRouter.delete('/courses/:courseId/outcomes/:outcomeId', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const courseId = Number(req.params.courseId);
    const outcomeId = Number(req.params.outcomeId);
    const course = await prisma_1.prisma.course.findUnique({ where: { id: courseId } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    await prisma_1.prisma.courseOutcome.delete({
        where: { courseId_outcomeId: { courseId, outcomeId } },
    });
    res.json({ ok: true });
});
// =========================
// Students
// =========================
exports.universityRouter.get('/students', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const students = await prisma_1.prisma.student.findMany({
        where: { universityId: uni.id },
        include: { user: true },
        orderBy: { id: 'desc' },
        take: 500,
    });
    res.json(students);
});
exports.universityRouter.get('/students/:id/profile', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const id = Number(req.params.id);
    const st = await prisma_1.prisma.student.findUnique({
        where: { id },
        include: {
            user: true,
            skills: { include: { skill: true } },
            projects: true,
            certificates: true,
            cvProfile: true,
        },
    });
    if (!st || st.universityId !== uni.id)
        return res.status(404).json({ message: 'Student not found' });
    res.json(st);
});
const uniNotifSchema = zod_1.z.object({
    studentId: zod_1.z.number().int(),
    title: zod_1.z.string().min(2),
    body: zod_1.z.string().min(2),
});
exports.universityRouter.post('/notifications', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const data = uniNotifSchema.parse(req.body);
    const st = await prisma_1.prisma.student.findUnique({ where: { id: data.studentId } });
    if (!st || st.universityId !== uni.id)
        return res.status(400).json({ message: 'Student not in your university' });
    const n = await prisma_1.prisma.notification.create({
        data: { studentId: data.studentId, title: data.title, body: data.body },
    });
    res.json(n);
});
// =========================
// Reports
// =========================
// LO attainment based on feedback ratings (1..5) => 0..100
exports.universityRouter.get('/reports/lo-attainment', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const courseId = req.query.courseId ? Number(req.query.courseId) : null;
    const course = courseId
        ? await prisma_1.prisma.course.findUnique({
            where: { id: courseId },
            include: { outcomes: { include: { outcome: true } } },
        })
        : await prisma_1.prisma.course.findFirst({
            where: { universityId: uni.id },
            include: { outcomes: { include: { outcome: true } } },
            orderBy: { id: 'asc' },
        });
    if (!course || course.universityId !== uni.id)
        return res.json({ courseId: null, courseTitle: null, results: [] });
    const outcomeIds = course.outcomes.map((x) => x.outcomeId);
    const feedbacks = outcomeIds.length
        ? await prisma_1.prisma.feedback.findMany({ where: { outcomeId: { in: outcomeIds } } })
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
exports.universityRouter.get('/reports/skills-gap', async (req, res) => {
    await getUniversity(req.user.id);
    const oppSkills = await prisma_1.prisma.opportunitySkill.findMany({
        where: { opportunity: { isActive: true } },
        include: { skill: true },
        take: 5000,
    });
    const counts = new Map();
    for (const s of oppSkills)
        counts.set(s.skill.name, (counts.get(s.skill.name) ?? 0) + 1);
    const top = [...counts.entries()]
        .sort((a, b) => b[1] - a[1])
        .slice(0, 15)
        .map(([name, count]) => ({ name, count }));
    res.json({ topRequiredSkills: top });
});
// Impact report (market demand vs student coverage) - curriculum mapping not available in current schema
exports.universityRouter.get('/reports/impact', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const topN = req.query.top ? Math.min(Number(req.query.top), 30) : 12;
    const oppSkills = await prisma_1.prisma.opportunitySkill.findMany({
        where: { opportunity: { isActive: true } },
        include: { skill: true },
        take: 5000,
    });
    const demand = new Map();
    for (const os of oppSkills) {
        const prev = demand.get(os.skillId);
        if (!prev)
            demand.set(os.skillId, { name: os.skill.name, count: 1 });
        else
            prev.count++;
    }
    const topSkills = [...demand.entries()]
        .map(([skillId, v]) => ({ skillId, skillName: v.name, demandCount: v.count }))
        .sort((a, b) => b.demandCount - a.demandCount)
        .slice(0, topN);
    const students = await prisma_1.prisma.student.findMany({ where: { universityId: uni.id }, select: { id: true } });
    const studentIds = students.map((s) => s.id);
    const skillIds = topSkills.map((x) => x.skillId);
    const stSkills = await prisma_1.prisma.studentSkill.findMany({
        where: { studentId: { in: studentIds }, skillId: { in: skillIds } },
    });
    const bySkill = new Map();
    for (const ss of stSkills) {
        if (ss.selfLevel >= 3)
            bySkill.set(ss.skillId, (bySkill.get(ss.skillId) ?? 0) + 1);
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
exports.universityRouter.get('/market/overview', async (req, res) => {
    await getUniversity(req.user.id);
    const recentOpp = await prisma_1.prisma.opportunity.findMany({
        where: { isActive: true },
        include: { company: true, skills: { include: { skill: true } } },
        orderBy: { createdAt: 'desc' },
        take: 20,
    });
    const allActiveOpp = await prisma_1.prisma.opportunity.findMany({
        where: { isActive: true },
        select: { city: true, type: true },
        take: 2000,
    });
    const oppSkills = await prisma_1.prisma.opportunitySkill.findMany({
        where: { opportunity: { isActive: true } },
        include: { skill: true },
        take: 5000,
    });
    const top = (pairs, n) => pairs
        .sort((a, b) => b[1] - a[1])
        .slice(0, n)
        .map(([name, count]) => ({ name, count }));
    const skillsCount = new Map();
    for (const s of oppSkills)
        skillsCount.set(s.skill.name, (skillsCount.get(s.skill.name) ?? 0) + 1);
    const cityCount = new Map();
    const typeCount = new Map();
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
exports.universityRouter.get('/feedback', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const courseId = req.query.courseId ? Number(req.query.courseId) : null;
    if (courseId) {
        const course = await prisma_1.prisma.course.findUnique({ where: { id: courseId } });
        if (!course || course.universityId !== uni.id)
            return res.status(404).json({ message: 'Course not found' });
    }
    const items = await prisma_1.prisma.feedback.findMany({
        where: courseId ? { courseId } : undefined,
        include: { company: true, course: true, outcome: true },
        orderBy: { createdAt: 'desc' },
        take: 200,
    });
    res.json(items);
});
exports.universityRouter.get('/feedback/summary', async (req, res) => {
    const uni = await getUniversity(req.user.id);
    const courseId = req.query.courseId ? Number(req.query.courseId) : null;
    if (!courseId)
        return res.status(400).json({ message: 'courseId is required' });
    const course = await prisma_1.prisma.course.findUnique({ where: { id: courseId } });
    if (!course || course.universityId !== uni.id)
        return res.status(404).json({ message: 'Course not found' });
    const items = await prisma_1.prisma.feedback.findMany({ where: { courseId } });
    const avg = items.length ? Math.round((items.reduce((a, x) => a + x.rating, 0) / items.length) * 10) / 10 : 0;
    const distribution = [1, 2, 3, 4, 5].map((r) => ({ rating: r, count: items.filter((x) => x.rating === r).length }));
    res.json({ courseId, courseTitle: course.title, avgRating: avg, distribution, total: items.length });
});
