# جسر المستقبل — نسخة جاهزة للإنتاج (Flutter + Backend)

## تشغيل محلي (Android Emulator)
1) شغّل قاعدة البيانات والسيرفر:
   docker compose up -d

2) تأكد أن السيرفر شغال:
   افتح http://localhost:4000/health

3) شغّل Flutter:
   cd flutter_app
   flutter pub get
   flutter run

## نشر على Render (للجوال)
- ارفع المشروع إلى GitHub.
- في Render استخدم Blueprint عبر ملف render.yaml.
