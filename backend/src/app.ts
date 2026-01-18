import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import pinoHttp from 'pino-http';

import { authRouter } from './modules/auth/routes';
import { studentRouter } from './modules/student/routes';
import { companyRouter } from './modules/company/routes';
import { universityRouter } from './modules/university/routes';
import { adminRouter } from './modules/admin/routes';

export function createApp() {
  const app = express();

  app.use(helmet());
  app.use(cors({ origin: true, credentials: true }));
  app.use(express.json({ limit: '2mb' }));
  app.use(pinoHttp());

  app.use(
    rateLimit({ windowMs: 60_000, max: 120, standardHeaders: true, legacyHeaders: false })
  );

  app.get('/health', (_req, res) => res.json({ ok: true }));

  app.use('/auth', authRouter);
  app.use('/student', studentRouter);
  app.use('/company', companyRouter);
  app.use('/university', universityRouter);
  app.use('/admin', adminRouter);

  app.use((err: any, _req: express.Request, res: express.Response, _next: express.NextFunction) => {
    const status = err?.statusCode || 500;
    res.status(status).json({ message: err?.message || 'Server error' });
  });

  return app;
}
