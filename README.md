# تشغيل Milano Bus كموقع ويب (مجاني)

## 1) قاعدة البيانات (Supabase)
1. أنشئ حسابا على supabase.com **باسم صاحب الشركة** ثم New project، واحفظ كلمة سر قاعدة البيانات.
2. SQL Editor ← الصق محتوى `schema.sql` كله ← Run (مرة واحدة فقط).
3. Authentication ← Sign In / Providers ← Email ← أوقف خيار Confirm email.
4. Project Settings ← API: انسخ Project URL ومفتاح anon (أو publishable).

## 2) ضبط الملف
افتح `index.html` بأي محرر نصوص، وفي أول السكربت (قرب نهاية الملف) غيّر `SB_URL` و `SB_KEY` بالقيمتين.

## 3) الرفع
ارفع `index.html` على استضافة مجانية (Netlify Drop أو GitHub Pages أو Cloudflare Pages). تاخد رابط https يفتح على كروم وسفاري وأي متصفح.

## 4) حساب المالك والمطور (قبل ما تشارك الرابط مع الطلاب)
1. سجّل حساب جديد من الموقع برقم المالك، وكرر برقم المطور.
2. في SQL Editor شغّل (غيّر الرقم لكل واحد):
```sql
insert into admins select id from auth.users where email='01011337726@milanobus.app';
```
3. اخرج وادخل تاني، هيظهر زر "لوحة الإدارة".

## 5) الإدارة اليومية
- **تغيير كلمة مرور أي حساب** (مفيش استعادة تلقائية):
```sql
update auth.users set encrypted_password=crypt('كلمة_جديدة',gen_salt('bf')) where email='01XXXXXXXXX@milanobus.app';
```
- **نسخة احتياطية**: Table Editor ← جدول `docs` ← Export CSV، مرة كل أسبوع. نفس الشيء لجدول `admins`.
- **نقل لمزود تاني**: كل البيانات في جدول `docs` العادي (Postgres)، وتتصدر بـ pg_dump أو CSV.
- مشروع Supabase المجاني بيتوقف لو النشاط قليل أسبوع كامل (مثلا في الإجازة). ادخل لوحة التحكم واضغط Resume.

## حدود معروفة
أي شخص معاه الرابط يقدر يسجل (بدون تحقق برسالة SMS). الإشعارات داخل التطبيق فقط. مفيش سائقين ومركبات وتقارير بعد.
