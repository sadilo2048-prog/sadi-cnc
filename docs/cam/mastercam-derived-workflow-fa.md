# مرجع گردش‌کار CAM الهام‌گرفته از Mastercam برای Sadi CNC

> وضعیت: سند طراحی/پیاده‌سازی؛ نه قابلیت تکمیل‌شده.  
> شاخه: `experiment/mastercam-workflow-reference-2026-12-15`  
> محدودیت: شاخه مرجع Bracket و نسخه‌های پایدار نباید تغییر کنند.

## 1. هدف

استخراج اصول عمومی گردش‌کار Mastercam برای طراحی یک CAM مستقل در Sadi CNC. این سند از مستندات عمومی رسمی استفاده می‌کند و شامل کد یا فایل اختصاصی Mastercam نیست.

## 2. مرجع کنترلر Siemens 808D

Mastercam در اطلاعیه رسمی 7 دسامبر 2018 یک Post فرز 3 و 4 محور برای SINUMERIK 808D معرفی کرده است. قابلیت‌های اعلام‌شده شامل CYCLE 832، Work Offset، سیکل‌های CYCLE 82/83/84/85/86/840، فراخوانی ابزار با D offset، جبران سایش TOFFR و دستورات FGROUP/FGREF است.

**این موارد فقط فهرست قابلیت‌های اعلام‌شده برای پست Mastercam هستند؛ نه اثبات پشتیبانی در دستگاه هدف Sadi CNC.** کنترلر هدف کاربر 808D/808DT روی Tabriz FP4ME است. مدل دقیق، نسخه NC software، گزینه‌ها و تنظیمات ماشین باید از خود دستگاه/دفترچه تأیید شوند. پشتیبانی 808D را به 808DT تعمیم نمی‌دهیم.

## 3. گردش‌کار محصول

ترتیب پیشنهادی رابط و داده:

1. Machine Definition: مدل ماشین، محورها، حدود حرکت، اسپیندل و تعویض ابزار.
2. Setup: Stock، فیکسچر، WCS و Work Offset.
3. Tool Library: هندسه ابزار، هولدر، طول/قطر، تعداد پره و پارامترهای برش.
4. Operation Manager: فهرست عملیات، ترتیب اجرا، ورودی‌ها، وضعیت محاسبه و هشدارها.
5. Toolpath Calculation: محاسبه در هسته مستقل از UI.
6. Verify: کنترل مسیر، محدوده، برخورد و باقی‌مانده مواد.
7. Backplot: نمایش مسیر نظری و سپس تحلیل مجدد G-code نهایی.
8. Post Processor: تولید خروجی مختص همان ماشین و نسخه کنترلر.
9. Final Review: گزارش هشدارها و تأیید اپراتور؛ بدون ارسال یا اجرای خودکار.

## 4. ترتیب توسعه CAM

### مرحله A — Setup
- Stock و Fixture
- WCS و صفرقطعه
- Machine profile
- کتابخانه ابزار و مواد

### مرحله B — عملیات 2.5 محور
- Face milling
- Profile / contour
- Pocket و island
- Drilling و boring
- Chamfer
- Tapping و thread milling
- Lead-in/out، ramping، helical entry، stepdown، stepover و allowance

### مرحله C — عملیات سه‌بعدی
پس از تثبیت و اعتبارسنجی عملیات 2.5 محور:
- Roughing و rest machining
- Parallel، waterline، scallop، pencil و 3D contour
- کنترل تلرانس مسیر، دسترسی و برخورد

## 5. معماری فنی

- UI Qt/C++ فقط وضعیت و دستورات را مدیریت کند.
- CAM Core مستقل، قابل آزمون و قابل اجرا خارج از UI باشد.
- Toolpath data model از Post Processor مستقل باشد.
- Post Processor موتور قواعد/قالب مستقل با پروفایل جدا برای هر ماشین/کنترلر باشد.
- عملیات سنگین در callback لمس یا چرخه فریم رندر اجرا نشوند.
- Verify و شبیه‌سازی، ورودی‌های نسخه‌دار و نتیجه قابل تکرار داشته باشند.

## 6. معیارهای پذیرش

- هر عملیات، ابزار، WCS، Stock و پارامترهایش را صریح ثبت کند.
- مسیر ابزار قبل از Post قابل مشاهده و Verify باشد.
- G-code نهایی دوباره Backplot شود.
- برای هر Post، golden test files و خروجی مورد انتظار نگهداری شود.
- آزمون خطا برای آفست ناموجود، ابزار نامعتبر، محدوده حرکت، تعویض ابزار و سیکل پشتیبانی‌نشده وجود داشته باشد.
- فقط Post تأییدشده برای همان پیکربندی ماشین می‌تواند وضعیت «اعتبارسنجی‌شده» بگیرد.

## 7. ایمنی

- تولید و ذخیره فایل برنامه با ارسال یا اجرای برنامه روی ماشین یکی نیست.
- انتقال خودکار و اجرای خودکار در نسخه‌های اولیه ممنوع است.
- dry-run، تأیید اپراتور و کنترل مستقل صفرقطعه، ابزار، آفست، سرعت و پیشروی الزامی است.
- هیچ G-code تولیدی برای FP4ME/808DT تا دریافت نمونه NC تأییدشده و مستندات کنترلر منتشر نمی‌شود.

## 8. اطلاعات موردنیاز برای Post زیمنس

- عکس پلاک دستگاه و صفحه مشخصات کنترلر
- نسخه دقیق NC software و گزینه‌های فعال
- نمونه NC تأییدشده از همین دستگاه
- تعریف Work Offset، ابزار و D offset
- سیکل‌های فعال و قالب صحیح فراخوانی آن‌ها
- حدود محور، جهت محورها، تعویض ابزار و فرمان‌های M ماشین

## 9. منابع رسمی

- [Mastercam — SINUMERIK 808D Post Processor announcement](https://www.mastercam.com/community/blog/mastercams-new-post-processor-for-sinumerik-808d-control/)
- [Mastercam — Mill Essentials](https://www.mastercam.com/support/product-training/courses/mill-essentials/)
- [Mastercam — File Translators](https://www.mastercam.com/solutions/add-ons/file-translators/)
- [Mastercam — Translator Support Matrix](https://www.mastercam.com/support/technical-support/translators/)

## 10. گام بعدی

پس از تثبیت نسخه هندسی و انتخاب لبه‌ها، یک CAM Setup قابل‌ذخیره طراحی شود. سپس Tool Library و Operation Manager پایه پیاده‌سازی شوند. Post زیمنس تا تکمیل فاز اعتبارسنجی ماشین خارج از دامنه خروجی تولیدی باقی می‌ماند.
