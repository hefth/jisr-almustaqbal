"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.createApp = createApp;
const express_1 = __importDefault(require("express"));
const cors_1 = __importDefault(require("cors"));
const helmet_1 = __importDefault(require("helmet"));
const express_rate_limit_1 = __importDefault(require("express-rate-limit"));
const pino_http_1 = __importDefault(require("pino-http"));
const routes_1 = require("./modules/auth/routes");
const routes_2 = require("./modules/student/routes");
const routes_3 = require("./modules/company/routes");
const routes_4 = require("./modules/university/routes");
const routes_5 = require("./modules/admin/routes");
function createApp() {
    const app = (0, express_1.default)();
    app.use((0, helmet_1.default)());
    app.use((0, cors_1.default)({ origin: true, credentials: true }));
    app.use(express_1.default.json({ limit: '2mb' }));
    app.use((0, pino_http_1.default)());
    app.use((0, express_rate_limit_1.default)({ windowMs: 60_000, max: 120, standardHeaders: true, legacyHeaders: false }));
    app.get('/health', (_req, res) => res.json({ ok: true }));
    app.use('/auth', routes_1.authRouter);
    app.use('/student', routes_2.studentRouter);
    app.use('/company', routes_3.companyRouter);
    app.use('/university', routes_4.universityRouter);
    app.use('/admin', routes_5.adminRouter);
    app.use((err, _req, res, _next) => {
        const status = err?.statusCode || 500;
        res.status(status).json({ message: err?.message || 'Server error' });
    });
    return app;
}
