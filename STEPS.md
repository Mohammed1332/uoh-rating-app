# خطوات التشغيل والرفع

## 1. التجهيز
ثبّت Node.js 20 أو أحدث، وGit، وCursor. فك الضغط وافتح المجلد في Cursor.

## 2. Supabase
1. أنشئ مشروع جديد في supabase.com.
2. في SQL Editor شغّل `supabase/schema.sql`.
3. في `supabase/security.sql` غيّر `CHANGE-ME.edu.sa` للدومين الجامعي، ثم شغّله.

## 3. المفاتيح
انسخ `.env.example` إلى `.env.local`، وحط رابط المشروع ومفتاح anon ونفس الدومين.

## 4. التشغيل (طرفية Cursor)
    npm install
    npm run dev
افتح http://localhost:3000

## 5. حساب الإدارة
سجّل من الموقع، ثم في SQL Editor:

    update public.profiles set role = 'admin' where email = 'YOUR_EMAIL';

## 6. اختبار الأمان
- التسجيل بإيميل غير جامعي لازم ينرفض.
- حساب الطالب ما يدخل لوحة الإدارة.
- طلب `student_id` من جدول reviews بحساب طالب لازم ينرفض.

## 7. الرفع لـ GitHub
أنشئ مستودع فاضي خاص باسم uoh-rating-app، ثم:

    git init
    git add .
    git status
    git commit -m "Initial commit"
    git branch -M main
    git remote add origin https://github.com/Mohammed1332/uoh-rating-app.git
    git push -u origin main

تأكد قبل الـ commit إن `.env.local` مو ظاهر في git status.
