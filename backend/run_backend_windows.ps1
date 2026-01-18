# تشغيل الباك-إند على Windows (PowerShell)
# 1) انسخ .env.example إلى .env إذا لم يكن موجود
if (!(Test-Path -Path .env)) { Copy-Item .env.example .env }

# 2) تثبيت الحزم
npm install

# 3) توليد Prisma Client
npx prisma generate

# 4) إنشاء/تحديث قاعدة البيانات (SQLite)
# أول مرة سيُنشئ migrations تلقائيا
npx prisma migrate dev

# 5) Seed بيانات تجريبية (حسابات جاهزة)
npx prisma db seed

# 6) تشغيل السيرفر
npm run dev
