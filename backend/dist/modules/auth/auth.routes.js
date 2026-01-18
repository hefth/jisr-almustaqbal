"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.authRouter = void 0;
const express_1 = require("express");
const bcryptjs_1 = __importDefault(require("bcryptjs"));
const jsonwebtoken_1 = __importDefault(require("jsonwebtoken"));
const zod_1 = require("zod");
const prisma_1 = require("../../prisma");
const authJwt_1 = require("../../middlewares/authJwt");
exports.authRouter = (0, express_1.Router)();
// ---------- Public helpers ----------
exports.authRouter.get('/universities', async (_req, res) => {
    const list = await prisma_1.prisma.university.findMany({ select: { id: true, name: true }, orderBy: { id: 'desc' }, take: 200 });
    res.json(list);
});
// ---------- Register ----------
const registerSchema = zod_1.z.object({
    name: zod_1.z.string().min(2),
    email: zod_1.z.string().email(),
    password: zod_1.z.string().min(6),
    role: zod_1.z.enum(['STUDENT', 'UNIVERSITY', 'COMPANY']),
    // for company/university
    orgName: zod_1.z.string().min(2).optional().nullable(),
    // for student
    universityId: zod_1.z.number().int().optional().nullable(),
});
exports.authRouter.post('/register', async (req, res) => {
    const data = registerSchema.parse(req.body);
    const exists = await prisma_1.prisma.user.findUnique({ where: { email: data.email } });
    if (exists)
        return res.status(409).json({ message: 'Email already exists' });
    const passwordHash = await bcryptjs_1.default.hash(data.password, 10);
    const user = await prisma_1.prisma.user.create({
        data: {
            name: data.name,
            email: data.email,
            passwordHash,
            role: data.role,
        },
    });
    // create profile by role
    if (data.role === 'STUDENT') {
        await prisma_1.prisma.student.create({
            data: {
                userId: user.id,
                universityId: data.universityId ?? null,
            },
        });
    }
    if (data.role === 'UNIVERSITY') {
        await prisma_1.prisma.university.create({
            data: {
                userId: user.id,
                name: data.orgName ?? user.name,
            },
        });
    }
    if (data.role === 'COMPANY') {
        await prisma_1.prisma.company.create({
            data: {
                userId: user.id,
                name: data.orgName ?? user.name,
            },
        });
    }
    // auto-login after register
    const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);
    const session = await prisma_1.prisma.session.create({
        data: {
            userId: user.id,
            refreshHash: 'tmp',
            userAgent: req.headers['user-agent']?.toString(),
            ip: req.ip,
            expiresAt,
        },
    });
    const refreshToken = signRefresh({ id: user.id, role: user.role }, session.id);
    const refreshHash = await bcryptjs_1.default.hash(refreshToken, 10);
    await prisma_1.prisma.session.update({ where: { id: session.id }, data: { refreshHash } });
    const accessToken = signAccess({ id: user.id, role: user.role });
    res.json({ accessToken, refreshToken, role: user.role, user: { id: user.id, name: user.name, email: user.email } });
});
const ACCESS_TTL_MIN = Number(process.env.ACCESS_TTL_MIN ?? 15);
const REFRESH_TTL_DAYS = Number(process.env.REFRESH_TTL_DAYS ?? 30);
function signAccess(user) {
    return jsonwebtoken_1.default.sign({ sub: user.id, role: user.role }, process.env.JWT_ACCESS_SECRET, {
        expiresIn: `${ACCESS_TTL_MIN}m`,
    });
}
function signRefresh(user, sessionId) {
    return jsonwebtoken_1.default.sign({ sub: user.id, sid: sessionId }, process.env.JWT_REFRESH_SECRET, {
        expiresIn: `${REFRESH_TTL_DAYS}d`,
    });
}
const loginSchema = zod_1.z.object({
    email: zod_1.z.string().email(),
    password: zod_1.z.string().min(6),
});
exports.authRouter.post('/login', async (req, res) => {
    const { email, password } = loginSchema.parse(req.body);
    const user = await prisma_1.prisma.user.findUnique({ where: { email } });
    if (!user)
        return res.status(401).json({ message: 'Invalid credentials' });
    if (user.isActive === false)
        return res.status(403).json({ message: 'Account disabled' });
    const ok = await bcryptjs_1.default.compare(password, user.passwordHash);
    if (!ok)
        return res.status(401).json({ message: 'Invalid credentials' });
    const expiresAt = new Date(Date.now() + REFRESH_TTL_DAYS * 24 * 60 * 60 * 1000);
    const session = await prisma_1.prisma.session.create({
        data: {
            userId: user.id,
            refreshHash: 'tmp',
            userAgent: req.headers['user-agent']?.toString(),
            ip: req.ip,
            expiresAt,
        },
    });
    const refreshToken = signRefresh({ id: user.id, role: user.role }, session.id);
    const refreshHash = await bcryptjs_1.default.hash(refreshToken, 10);
    await prisma_1.prisma.session.update({ where: { id: session.id }, data: { refreshHash } });
    const accessToken = signAccess({ id: user.id, role: user.role });
    return res.json({
        accessToken,
        refreshToken,
        role: user.role,
        user: { id: user.id, name: user.name, email: user.email },
    });
});
const refreshSchema = zod_1.z.object({ refreshToken: zod_1.z.string().min(10) });
exports.authRouter.post('/refresh', async (req, res) => {
    const { refreshToken } = refreshSchema.parse(req.body);
    let payload;
    try {
        payload = jsonwebtoken_1.default.verify(refreshToken, process.env.JWT_REFRESH_SECRET);
    }
    catch {
        return res.status(401).json({ message: 'Invalid refresh token' });
    }
    const sessionId = Number(payload.sid);
    const userId = Number(payload.sub);
    const session = await prisma_1.prisma.session.findUnique({ where: { id: sessionId } });
    if (!session || session.userId !== userId)
        return res.status(401).json({ message: 'Invalid session' });
    if (session.expiresAt.getTime() < Date.now())
        return res.status(401).json({ message: 'Session expired' });
    const match = await bcryptjs_1.default.compare(refreshToken, session.refreshHash);
    if (!match)
        return res.status(401).json({ message: 'Invalid refresh token' });
    const user = await prisma_1.prisma.user.findUnique({ where: { id: userId } });
    if (!user || user.isActive === false)
        return res.status(403).json({ message: 'Account disabled' });
    const newRefresh = signRefresh({ id: user.id, role: user.role }, session.id);
    const newRefreshHash = await bcryptjs_1.default.hash(newRefresh, 10);
    await prisma_1.prisma.session.update({ where: { id: session.id }, data: { refreshHash: newRefreshHash } });
    const newAccess = signAccess({ id: user.id, role: user.role });
    return res.json({ accessToken: newAccess, refreshToken: newRefresh });
});
exports.authRouter.post('/logout', authJwt_1.authJwt, async (req, res) => {
    const userId = req.user.id;
    await prisma_1.prisma.session.deleteMany({ where: { userId } });
    return res.json({ ok: true });
});
