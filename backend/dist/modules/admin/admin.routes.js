"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminRouter = void 0;
const express_1 = require("express");
const zod_1 = require("zod");
const prisma_1 = require("../../prisma");
const authJwt_1 = require("../../middlewares/authJwt");
const allowRoles_1 = require("../../middlewares/allowRoles");
exports.adminRouter = (0, express_1.Router)();
exports.adminRouter.use(authJwt_1.authJwt, (0, allowRoles_1.allowRoles)(['ADMIN']));
exports.adminRouter.get('/dashboard', async (_req, res) => {
    const [users, students, universities, companies, opportunities, applications, notifications] = await Promise.all([
        prisma_1.prisma.user.count(),
        prisma_1.prisma.student.count(),
        prisma_1.prisma.university.count(),
        prisma_1.prisma.company.count(),
        prisma_1.prisma.opportunity.count(),
        prisma_1.prisma.application.count(),
        prisma_1.prisma.notification.count(),
    ]);
    const recentApplications = await prisma_1.prisma.application.findMany({
        include: { opportunity: { include: { company: true } }, student: { include: { user: true } } },
        orderBy: { createdAt: 'desc' },
        take: 10,
    });
    res.json({
        counts: { users, students, universities, companies, opportunities, applications, notifications },
        recentApplications,
    });
});
// Users
exports.adminRouter.get('/users', async (req, res) => {
    const q = String(req.query.q ?? '').trim();
    const users = await prisma_1.prisma.user.findMany({
        where: q
            ? {
                OR: [
                    { email: { contains: q, mode: 'insensitive' } },
                    { name: { contains: q, mode: 'insensitive' } },
                ],
            }
            : undefined,
        orderBy: { id: 'desc' },
        take: 200,
    });
    res.json(users);
});
const updateUserSchema = zod_1.z.object({
    name: zod_1.z.string().min(2).optional(),
    role: zod_1.z.enum(['STUDENT', 'UNIVERSITY', 'COMPANY', 'ADMIN']).optional(),
    isActive: zod_1.z.boolean().optional(),
});
exports.adminRouter.patch('/users/:id', async (req, res) => {
    const id = Number(req.params.id);
    const data = updateUserSchema.parse(req.body);
    const user = await prisma_1.prisma.user.findUnique({ where: { id } });
    if (!user)
        return res.status(404).json({ message: 'User not found' });
    const updated = await prisma_1.prisma.user.update({ where: { id }, data });
    res.json(updated);
});
exports.adminRouter.post('/users/:id/disable', async (req, res) => {
    const id = Number(req.params.id);
    const updated = await prisma_1.prisma.user.update({ where: { id }, data: { isActive: false } });
    res.json(updated);
});
exports.adminRouter.post('/users/:id/enable', async (req, res) => {
    const id = Number(req.params.id);
    const updated = await prisma_1.prisma.user.update({ where: { id }, data: { isActive: true } });
    res.json(updated);
});
// Opportunities
exports.adminRouter.get('/opportunities', async (req, res) => {
    const q = String(req.query.q ?? '').trim();
    const opp = await prisma_1.prisma.opportunity.findMany({
        where: q
            ? {
                OR: [
                    { title: { contains: q, mode: 'insensitive' } },
                    { description: { contains: q, mode: 'insensitive' } },
                ],
            }
            : undefined,
        include: { company: true, skills: { include: { skill: true } } },
        orderBy: { createdAt: 'desc' },
        take: 200,
    });
    res.json(opp);
});
exports.adminRouter.post('/opportunities/:id/toggle', async (req, res) => {
    const id = Number(req.params.id);
    const opp = await prisma_1.prisma.opportunity.findUnique({ where: { id } });
    if (!opp)
        return res.status(404).json({ message: 'Opportunity not found' });
    const updated = await prisma_1.prisma.opportunity.update({ where: { id }, data: { isActive: !opp.isActive } });
    res.json(updated);
});
// Applications
exports.adminRouter.get('/applications', async (req, res) => {
    const status = req.query.status ? String(req.query.status) : null;
    const apps = await prisma_1.prisma.application.findMany({
        where: status ? { status: status } : undefined,
        include: { student: { include: { user: true } }, opportunity: { include: { company: true } } },
        orderBy: { createdAt: 'desc' },
        take: 300,
    });
    res.json(apps);
});
// Broadcast notifications (MVP): يحفظ إشعارات لطلاب فقط (لأن جدول Notification مرتبط بالطالب)
const notifySchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
    body: zod_1.z.string().min(2),
    role: zod_1.z.enum(['ALL', 'STUDENT', 'UNIVERSITY', 'COMPANY']).default('ALL'),
});
exports.adminRouter.post('/notifications/broadcast', async (req, res) => {
    const data = notifySchema.parse(req.body);
    // فقط الطلاب في هذا الـ MVP
    const students = await prisma_1.prisma.student.findMany({
        include: { user: true },
    });
    let targets = students;
    if (data.role !== 'ALL' && data.role !== 'STUDENT') {
        targets = []; // لا يوجد جدول إشعارات للجامعة/الشركة في هذا السكيم
    }
    if (targets.length) {
        await prisma_1.prisma.notification.createMany({
            data: targets.map((s) => ({ studentId: s.id, title: data.title, body: data.body })),
        });
    }
    res.json({ ok: true, recipients: targets.length });
});
