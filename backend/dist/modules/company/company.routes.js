"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.companyRouter = void 0;
const express_1 = require("express");
const zod_1 = require("zod");
const prisma_1 = require("../../prisma");
const authJwt_1 = require("../../middlewares/authJwt");
const allowRoles_1 = require("../../middlewares/allowRoles");
exports.companyRouter = (0, express_1.Router)();
exports.companyRouter.use(authJwt_1.authJwt, (0, allowRoles_1.allowRoles)(['COMPANY']));
async function getCompany(userId) {
    const c = await prisma_1.prisma.company.findUnique({ where: { userId } });
    if (!c)
        throw new Error('COMPANY_PROFILE_MISSING');
    return c;
}
// -------- Opportunities (MVP) --------
const createOppSchema = zod_1.z.object({
    title: zod_1.z.string().min(2),
    description: zod_1.z.string().min(10),
    city: zod_1.z.string().optional().nullable(),
    type: zod_1.z.string().optional().nullable(),
    skillIds: zod_1.z.array(zod_1.z.number().int()).optional(),
});
exports.companyRouter.post('/opportunities', async (req, res) => {
    const company = await getCompany(req.user.id);
    const data = createOppSchema.parse(req.body);
    const opp = await prisma_1.prisma.opportunity.create({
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
    res.json(opp);
});
exports.companyRouter.get('/opportunities', async (req, res) => {
    const company = await getCompany(req.user.id);
    const list = await prisma_1.prisma.opportunity.findMany({
        where: { companyId: company.id },
        include: { skills: { include: { skill: true } } },
        orderBy: { createdAt: 'desc' },
    });
    res.json(list);
});
// -------- Applications list (read-only) --------
exports.companyRouter.get('/applications', async (req, res) => {
    const company = await getCompany(req.user.id);
    const oppIds = await prisma_1.prisma.opportunity.findMany({ where: { companyId: company.id }, select: { id: true } });
    const ids = oppIds.map((x) => x.id);
    const apps = await prisma_1.prisma.application.findMany({
        where: { opportunityId: { in: ids } },
        include: { student: { include: { user: true } }, opportunity: true },
        orderBy: { createdAt: 'desc' },
        take: 200,
    });
    res.json(apps);
});
// -------- Curriculum Feedback --------
const feedbackSchema = zod_1.z.object({
    courseId: zod_1.z.number().int().optional(),
    outcomeId: zod_1.z.number().int().optional(),
    rating: zod_1.z.number().int().min(1).max(5),
    comment: zod_1.z.string().min(2).max(2000).optional(),
});
exports.companyRouter.post('/feedback', async (req, res) => {
    const company = await getCompany(req.user.id);
    const data = feedbackSchema.parse(req.body);
    if (!data.courseId && !data.outcomeId) {
        return res.status(400).json({ message: 'courseId or outcomeId is required' });
    }
    const created = await prisma_1.prisma.feedback.create({
        data: {
            companyId: company.id,
            courseId: data.courseId ?? null,
            outcomeId: data.outcomeId ?? null,
            rating: data.rating,
            comment: data.comment ?? null,
        },
    });
    res.json(created);
});
exports.companyRouter.get('/feedback', async (req, res) => {
    const company = await getCompany(req.user.id);
    const items = await prisma_1.prisma.feedback.findMany({
        where: { companyId: company.id },
        include: { course: true, outcome: true },
        orderBy: { createdAt: 'desc' },
        take: 200,
    });
    res.json(items);
});
