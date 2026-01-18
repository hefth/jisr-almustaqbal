import dotenv from 'dotenv';
dotenv.config();

import express from 'express';
import path from 'path';
import fs from 'fs';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import pinoHttp from 'pino-http';
import { v4 as uuid } from 'uuid';

import { authRouter } from './modules/auth/auth.routes';
import { studentRouter } from './modules/student/student.routes';
import { companyRouter } from './modules/company/company.routes';
import { universityRouter } from './modules/university/university.routes';
import { adminRouter } from './modules/admin/admin.routes';
import { prisma } from './prisma';

const app = express();

app.use((req, res, next) => {
  (req as any).id = uuid();
  res.setHeader('x-request-id', (req as any).id);
  next();
});

app.use(pinoHttp({
  serializers: {
    req(req) {
      return { id: (req as any).id, method: req.method, url: req.url };
    },
  },
}));

app.use(helmet());
app.use(
  cors({
    origin: (process.env.CORS_ORIGIN ?? 'http://localhost:3000').split(','),
    credentials: true,
  })
);

app.use(
  rateLimit({
    windowMs: 60 * 1000,
    limit: 120,
    standardHeaders: true,
    legacyHeaders: false,
  })
);

app.use(express.json({ limit: '2mb' }));

// Static uploads (local storage)
const uploadsDir = path.join(process.cwd(), 'uploads');
if (!fs.existsSync(uploadsDir)) fs.mkdirSync(uploadsDir, { recursive: true });
app.use('/uploads', express.static(uploadsDir));

// Public CV share page (no auth)
app.get('/public/cv/:token', async (req, res) => {
  const token = req.params.token;
  const cv = await prisma.cVProfile.findFirst({
    where: { shareToken: token, shareEnabled: true },
    include: { student: { include: { user: true, university: true } } },
  });
  if (!cv) return res.status(404).send('CV not found');

  const content = cv.content as any;
  const pdfUrl = content?.pdfUrl as string | undefined;
  const name = cv.student.user.name;
  const uni = cv.student.university?.name;

  // Simple HTML to view/download
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.send(`<!doctype html>
  <html lang="ar" dir="rtl"><head><meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>السيرة الذاتية - ${name}</title>
  <style>body{font-family:system-ui,Segoe UI,Arial;max-width:820px;margin:24px auto;padding:0 16px} .card{border:1px solid #ddd;border-radius:12px;padding:16px;margin:12px 0} .muted{color:#666}</style>
  </head><body>
    <h2>السيرة الذاتية</h2>
    <div class="card">
      <div><strong>${name}</strong></div>
      <div class="muted">${uni ? `الجامعة: ${uni}` : ''}</div>
      <div class="muted">التخصص: ${content?.major ?? '—'} • المستوى: ${content?.level ?? '—'}</div>
    </div>
    <div class="card"><strong>نبذة</strong><div class="muted">${content?.bio ?? '—'}</div></div>
    <div class="card"><strong>المهارات</strong><div class="muted">${(content?.skills ?? []).map((s:any)=>`${s.name} (${s.level}/5)`).join(' • ') || '—'}</div></div>
    <div class="card"><strong>المشاريع</strong><ul>${(content?.projects ?? []).map((p:any)=>`<li>${p.title}${p.url ? ` - <a href="${p.url}">رابط</a>` : ''}</li>`).join('') || '<li>—</li>'}</ul></div>
    <div class="card"><strong>الشهادات</strong><ul>${(content?.certificates ?? []).map((c:any)=>`<li>${c.title}${c.url ? ` - <a href="${c.url}">ملف</a>` : ''}</li>`).join('') || '<li>—</li>'}</ul></div>
    <div class="card"><strong>PDF</strong><div class="muted">${pdfUrl ? `<a href="/public/cv/${token}/pdf">تحميل PDF</a>` : 'لا يوجد PDF مرفوع'}</div></div>
  </body></html>`);
});

app.get('/public/cv/:token/pdf', async (req, res) => {
  const token = req.params.token;
  const cv = await prisma.cVProfile.findFirst({ where: { shareToken: token, shareEnabled: true } });
  if (!cv) return res.status(404).json({ message: 'CV not found' });
  const content = cv.content as any;
  const pdfUrl = content?.pdfUrl as string | undefined;
  if (!pdfUrl) return res.status(404).json({ message: 'PDF not available' });
  return res.redirect(pdfUrl);
});

app.get('/health', (_req, res) => res.json({ ok: true }));

app.use('/auth', authRouter);
app.use('/student', studentRouter);
app.use('/company', companyRouter);
app.use('/university', universityRouter);
app.use('/admin', adminRouter);

// Fallback
app.use((_req, res) => res.status(404).json({ message: 'Not Found' }));

const port = Number(process.env.PORT ?? 4000);
app.listen(port, () => {
  // eslint-disable-next-line no-console
  console.log(`API listening on :${port}`);
});
