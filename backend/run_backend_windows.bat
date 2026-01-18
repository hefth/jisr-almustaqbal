@echo off
REM تشغيل الباك-إند على Windows (CMD)
if not exist .env copy .env.example .env

npm install
npx prisma generate
npx prisma migrate dev
npx prisma db seed
npm run dev
