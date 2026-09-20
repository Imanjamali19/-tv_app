# اپ تلویزیون بیمارستان (Hospital IPTV)

اپلیکیشن فلاتر که روی تلویزیون‌ها/تبلت‌های نصب‌شده در بخش‌های بیمارستان فوق‌تخصصی آیت‌الله یثربی کاشان اجرا می‌شود و به بیماران و همراهان محتوای سرگرمی، آموزشی و اطلاع‌رسانی نمایش می‌دهد: پخش زنده شبکه‌های تلویزیون، فیلم و انیمیشن، موزیک، فیلم‌های آموزشی، معرفی بیمارستان، اوقات شرعی، امکانات/خدمات و منوی غذای هفتگی.

این مخزن دو بخش مستقل دارد:

| بخش | مسیر | توضیح |
|---|---|---|
| اپ فلاتر | [`lib/`](lib/), [`android/`](android/) | همان اپلیکیشنی که روی تلویزیون‌ها نصب می‌شود |
| پنل مدیریت محتوا | [`cms/`](cms/) | برنامه‌ی وب برای افزودن/ویرایش محتوا بدون دست‌کاری دستی فایل دیتابیس |

---

## ۱. معماری کلی

هیچ بک‌اندی در کار نیست؛ همه‌چیز حول یک فایل JSON می‌چرخد:

```
سرور IIS (http://172.30.16.49)
 ├─ db.json                 ← تمام محتوای اپ (لیست فیلم‌ها، موزیک، بنرها، متن‌ها، ...)
 └─ media/                  ← فایل‌های واقعی (ویدیو، صدا، عکس)
      ├─ movie/  animation/  ed/  about/  background/  music/...
```

- **اپ فلاتر** در هر بار باز شدن (و در بعضی صفحات هر چند ثانیه) `db.json` را با یک درخواست HTTP ساده می‌خواند (`databaseUrl` در [`lib/home_screen.dart`](lib/home_screen.dart)) و بر اساس آن UI را می‌سازد. اپ خودش هرگز چیزی روی سرور نمی‌نویسد.
- **پنل مدیریت** ([`cms/`](cms/)) یک برنامه‌ی وب مجزاست که روی همان سرور اجرا می‌شود، رابط گرافیکی برای افزودن/ویرایش/حذف/آپلود می‌دهد و در نهایت همان `db.json` را با ساختار و ترتیب کلیدهای فعلی بازنویسی می‌کند. اپ فلاتر از وجود پنل بی‌خبر است و تغییری در آن لازم نبوده.

### ساختار db.json

```jsonc
{
  "homeBackgroundVideoUrl": "...",       // ویدیوی پس‌زمینه صفحه اصلی
  "moviesBannerUrl": "...", "musicBannerUrl": "...", "...BannerUrl": "...",
  "tickerText": "متن ۱__متن ۲__متن ۳",   // نوار خبری پایین صفحه، بخش‌ها با __ جدا می‌شوند
  "introductionText": "...", "facilitiesText": "...",

  "channels":            [{ "name", "iconPath", "streamUrl" }],           // بدون id
  "movies":              [{ "id", "title", "category", "coverUrl", "videoUrl" }],
  "educational_movies":  [{ "id", "title", "category", "coverUrl", "videoUrl" }],
  "introduction_videos": [{ "id", "title", "category", "coverUrl", "videoUrl" }],
  "music":                [{ "id", "title", "artist", "coverUrl", "audioUrl" }],
  "facilities_list":     [{ "title", "image_url" }],                     // بدون id
  "food_menu":           [{ "day_name", "menu_image_url" }],             // بدون id
  "prayer_config":       { "city_name", "latitude", "longitude", "backgroundUrl" },
  "appUpdate":           { "latestVersionCode": 3, "apkUrl": "http://.../app-release.apk" }  // اختیاری، برای بروزرسانی خودکار
}
```

هر صفحه‌ی اپ، خودش مسئول خواندن کلید مربوط به خودش از این فایل است (نگاه کنید به جدول بخش ۲).

---

## ۲. صفحات اپ

| صفحه (فایل) | کلید در db.json | توضیح |
|---|---|---|
| [`home_screen.dart`](lib/home_screen.dart) | `homeBackgroundVideoUrl`, `tickerText` | صفحه‌ی اصلی، ویدیوی پس‌زمینه، نوار خبری و منوی پایین برای رفتن به بقیه صفحات |
| [`tv_screen.dart`](lib/tv_screen.dart) | `channels` | پخش زنده‌ی شبکه‌های تلویزیون (استریم HLS/m3u8) |
| [`movies_screen.dart`](lib/movies_screen.dart) | `movies`, `moviesBannerUrl` | فیلم سینمایی و انیمیشن (با فیلتر دسته‌بندی) |
| [`educational_screen.dart`](lib/educational_screen.dart) | `educational_movies`, `educationalBannerUrl` | فیلم‌های آموزشی (خودمراقبتی، بهداشت و ...) |
| [`music_screen.dart`](lib/music_screen.dart) | `music`, `musicBannerUrl` | پخش موزیک |
| [`introduction_screen.dart`](lib/introduction_screen.dart) | `introduction_videos`, `introductionBannerUrl`, `introductionText` | ویدیوهای معرفی بیمارستان |
| [`prayer_screen.dart`](lib/prayer_screen.dart) | `prayer_config` | اوقات شرعی (بر اساس بسته `adhan`، با شهر/مختصات قابل‌تنظیم) |
| [`facilities_screen.dart`](lib/facilities_screen.dart) | `facilities_list`, `facilitiesBannerUrl`, `facilitiesText` | لیست خدمات و امکانات بیمارستان؛ یکی از آیتم‌ها («برنامه غذایی هفتگی») به `food_menu_screen.dart` می‌رود |
| [`food_menu_screen.dart`](lib/food_menu_screen.dart) | `food_menu` | تصویر منوی غذای هر روز هفته |
| [`video_player_screen.dart`](lib/video_player_screen.dart) | — | پلیر مشترک ویدیو (بر پایه‌ی `media_kit`) که صفحات فیلم/آموزشی/معرفی از آن استفاده می‌کنند |
| [`update_service.dart`](lib/update_service.dart) | `appUpdate` | بررسی خودکار بروزرسانی (توضیح در بخش ۳) |

---

## ۳. بروزرسانی خودکار اپ

[`update_service.dart`](lib/update_service.dart) موقع باز شدن اپ و سپس هر ۳ ساعت یک‌بار، کلید `appUpdate` را در `db.json` چک می‌کند:

```json
"appUpdate": { "latestVersionCode": 3, "apkUrl": "http://172.30.16.49/media/app-release.apk" }
```

اگر `latestVersionCode` از نسخه‌ی نصب‌شده روی دستگاه (که از `package_info_plus` خوانده می‌شود) بزرگ‌تر باشد، APK جدید در پس‌زمینه دانلود و صفحه‌ی نصب اندروید باز می‌شود. برای انتشار نسخه‌ی جدید:
1. `versionCode`/`versionName` را در [`pubspec.yaml`](pubspec.yaml) بالا ببرید.
2. `flutter build apk --release` بگیرید.
3. فایل APK را در `media/` سرور بگذارید.
4. کلید `appUpdate` را در `db.json` به‌روز کنید (فعلاً باید دستی ویرایش شود؛ پنل مدیریت هنوز فرمی برایش ندارد).

> ⚠️ برای نصب خودکار روی اندروید، مجوز `REQUEST_INSTALL_PACKAGES` در [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) اضافه شده و باید روی هر دستگاه یک‌بار اجازه‌ی «نصب از منابع ناشناس» برای این اپ داده شود.

---

## ۴. پنل مدیریت محتوا ([`cms/`](cms/))

به‌جای ویرایش دستی `db.json` روی سرور، یک پنل تصویری برای افزودن/ویرایش/حذف/جابه‌جایی آیتم‌ها و آپلود فایل (ویدیو تا ۴ گیگابایت، به‌صورت تکه‌تکه) ساخته شده است.

**نکات فنی مهم:**
- با **ASP.NET Core 8** به‌صورت **self-contained single-file** نوشته شده — یعنی خروجی یک فایل `HospitalCms.exe` است و **هیچ‌چیزی (نه .NET، نه Python، نه Node) روی سرور نصب نمی‌شود**. این انتخاب چون سرور IIS است و بدون وابستگی اضافه اجرا می‌شود.
- منبع اصلی داده همان `db.json` است، نه یک دیتابیس جدا؛ پنل فقط آن را با حفظ کامل ساختار، ترتیب کلیدها و مقادیر فعلی (از جمله id های تکراری یا آیتم‌های بدون id که در دادهٔ واقعی وجود دارند) بازنویسی می‌کند.
- قبل از هر ذخیره یک نسخه‌ی پشتیبان از `db.json` در `data/backups` گرفته می‌شود (۳۰ نسخه‌ی آخر نگه داشته می‌شود) و نسخه‌ی اولیه‌ی دست‌نخورده هم در `data/db.original.json` می‌ماند.
- ورود با نام کاربری/رمز محافظت می‌شود (رمز با PBKDF2 هش می‌شود، نه متن ساده).
- بخش‌ها و فیلدهای فرم‌ها (نام‌ها، نوع فیلد، پوشه‌ی مقصد آپلود) در یک فایل تنظیمات ([`cms/src/schema.json`](cms/src/schema.json)) تعریف شده‌اند — برای افزودن یک بخش جدید یا فیلد جدید معمولاً کافی است همین فایل ویرایش شود.

راهنمای کامل نصب، تنظیم و اجرا (از جمله ساخت آن به‌صورت سرویس دائمی ویندوز) در **[`cms/README.md`](cms/README.md)** است.

### وضعیت فعلی روی سرور
پنل نصب و در حال اجراست و به‌صورت سرویس ویندوز (`HospitalCms`) روی سرور بالا می‌آید، روی پورت `8080` گوش می‌دهد و از `C:\inetpub\wwwroot` (همان مسیری که IIS از آن `db.json` و `media` را سرو می‌کند) می‌خواند و می‌نویسد. آدرس دسترسی: `http://172.30.16.49:8080`.

---

## ۵. توسعه‌ی اپ فلاتر

```bash
flutter pub get
flutter run            # اجرا روی دستگاه/شبیه‌ساز متصل
flutter build apk --release   # ساخت APK نهایی
```

نیازمندی‌ها: Flutter (نسخه‌ی پایدار)، برای اندروید Android SDK. پکیج‌های اصلی: `media_kit`/`media_kit_video` (پخش ویدیو)، `just_audio` (موزیک)، `http` (خواندن `db.json`)، `marquee` (نوار خبری)، `adhan`/`shamsi_date` (اوقات شرعی)، `flutter_pdfview` (پفلت)، `package_info_plus`/`open_filex` (بروزرسانی خودکار).

> **نکته:** `applicationId` پروژه در [`android/app/build.gradle.kts`](android/app/build.gradle.kts) هنوز مقدار پیش‌فرض قالب فلاتر (`com.example.hospital_tv_app`) است. قبل از توزیع رسمی یا انتشار در Play Console بهتر است به شناسه‌ی واقعی سازمان تغییر کند.

---

## ۶. نقشه راه (کارهای باقی‌مانده)

- افزودن فرمی برای مدیریت `appUpdate` داخل پنل مدیریت محتوا (فعلاً دستی ویرایش می‌شود).
- ادیتور متن غنی (بولد، لیست، تیتر و ...) برای فیلدهای متنی مثل توضیحات، به‌همراه نمایش HTML در اپ (نیازمند افزودن پکیجی مثل `flutter_html`).
- پشتیبانی از زیرنویس فایل‌های ویدیویی (آپلود فایل `.srt`/`.vtt` از پنل + نمایش در `video_player_screen.dart`).
