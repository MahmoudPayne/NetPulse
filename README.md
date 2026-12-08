# NetPulse (نبض الشبكة)

تطبيق iOS أصلي بـ **SwiftUI** (iOS 16+) لمراقبة جودة الاتصال وحالة الجهاز بشكل حقيقي ومباشر، بتصميم **Dark Neon Glassmorphism**، ومناسب للتشغيل داخل **LiveContainer** بدون الحاجة لحساب مطوّر مدفوع.

## المزايا
- **دعم العربية والإنجليزية** مع زر تبديل (`AR / EN`) واتجاه **RTL** كامل في العربية.
- **مراقبة نوع الاتصال** (`Wi-Fi / Cellular / Wired / Offline`) لحظياً عبر `NWPathMonitor`.
- **قياس Ping حقيقي** عبر **TCP Handshake (`NWConnection`)** أو **HTTP HEAD (`URLSession`)**.
- **تنبيه تلقائي** يظهر فوراً عند ارتفاع التذبذب (**Jitter**) فوق `30ms` أو عند انقطاع الشبكة.
- **عداد دائري نيون** مع زر تشغيل/إيقاف القياس الحي.
- **4 بطاقات قياس**: الثبات (`%`)، التذبذب (`Jitter ms`)، حالة الحرارة (`ProcessInfo.thermalState`: بارد / طبيعي / دافئ / ساخن)، والسيرفر المختار مع التبديل بين:
  - Cloudflare (`1.1.1.1`)
  - Google (`8.8.8.8`)
  - سيرفرات أوروبا للألعاب (فرانكفورت، لندن، باريس)
- **رسم بياني حي** باستخدام `Swift Charts` يعرض آخر **30 قراءة** مع الأدنى / المتوسط / التقييم `%` وزر **قياس فوري**.

---

## طريقة البناء وتحميل ملف `.ipa` من GitHub Actions

1. أنشئ مستودعاً جديداً (Repository) على حسابك في GitHub (مثل `NetPulse`).
2. ارفع جميع ملفات هذا المجلد إلى المستودع على فرع `main`:
   ```bash
   git init
   git add .
   git commit -m "Initial NetPulse iOS project"
   git branch -M main
   git remote add origin https://github.com/<USERNAME>/NetPulse.git
   git push -u origin main
   ```
3. افتح تبويب **Actions** داخل المستودع على GitHub — سيبدأ مسار **Build Unsigned iOS IPA** تلقائياً.
4. بعد انتهاء البناء وظهور علامة الصح الخضراء ✅، ادخل على آخر Run ثم انزل إلى قسم **Artifacts**.
5. حمّل ملف **`NetPulse-unsigned-ipa`** وفك الضغط عنه لتحصل على **`NetPulse-unsigned.ipa`**، ثم ثبّته مباشرة داخل **LiveContainer**.
