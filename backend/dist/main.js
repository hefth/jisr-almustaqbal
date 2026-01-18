"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const dotenv_1 = __importDefault(require("dotenv"));
dotenv_1.default.config();
const express_1 = __importDefault(require("express"));
const path_1 = __importDefault(require("path"));
const fs_1 = __importDefault(require("fs"));
const cors_1 = __importDefault(require("cors"));
const helmet_1 = __importDefault(require("helmet"));
const express_rate_limit_1 = __importDefault(require("express-rate-limit"));
const pino_http_1 = __importDefault(require("pino-http"));
const uuid_1 = require("uuid");
const auth_routes_1 = require("./modules/auth/auth.routes");
const student_routes_1 = require("./modules/student/student.routes");
const company_routes_1 = require("./modules/company/company.routes");
const university_routes_1 = require("./modules/university/university.routes");
const admin_routes_1 = require("./modules/admin/admin.routes");
const app = (0, express_1.default)();
app.use((req, res, next) => {
    req.id = (0, uuid_1.v4)();
    res.setHeader('x-request-id', req.id);
    next();
});
app.use((0, pino_http_1.default)({
    serializers: {
        req(req) {
            return { id: req.id, method: req.method, url: req.url };
        },
    },
}));
app.use((0, helmet_1.default)());
app.use((0, cors_1.default)({
    origin: (process.env.CORS_ORIGIN ?? 'http://localhost:3000').split(','),
    credentials: true,
}));
app.use((0, express_rate_limit_1.default)({
    windowMs: 60 * 1000,
    limit: 120,
    standardHeaders: true,
    legacyHeaders: false,
}));
app.use(express_1.default.json({ limit: '2mb' }));
// Static uploads (local storage)
const uploadsDir = path_1.default.join(process.cwd(), 'uploads');
if (!fs_1.default.existsSync(uploadsDir))
    fs_1.default.mkdirSync(uploadsDir, { recursive: true });
app.use('/uploads', express_1.default.static(uploadsDir));
app.get('/health', (_req, res) => res.json({ ok: true }));
app.use('/auth', auth_routes_1.authRouter);
app.use('/student', student_routes_1.studentRouter);
app.use('/company', company_routes_1.companyRouter);
app.use('/university', university_routes_1.universityRouter);
app.use('/admin', admin_routes_1.adminRouter);
// Fallback
app.use((_req, res) => res.status(404).json({ message: 'Not Found' }));
const port = Number(process.env.PORT ?? 4000);
app.listen(port, () => {
    // eslint-disable-next-line no-console
    console.log(`API listening on :${port}`);
});
