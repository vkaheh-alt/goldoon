/// آدرس سرور واسط گلدون (server/worker.js)، بدون / در انتها؛ مثلاً https://goldoon.example.workers.dev
/// وقتی پر شود، شناسایی و گیاه‌پزشک از طریق سرور انجام می‌شوند و کلیدها داخل اپ نمی‌مانند.
const serverUrl = '';

/// رمز مشترک با سرور (همان APP_TOKEN در تنظیمات سرور)
const serverToken = '';

/// کلید Pl@ntNet برای دوره‌ی تست (تا وقتی سرور راه نیفتاده).
/// داخل کد نیست؛ از فایل keys.json (بیرون از گیت) با --dart-define-from-file=keys.json می‌آید.
const plantNetApiKey = String.fromEnvironment('PLANTNET_KEY');

/// کلید Plant.id (kindwise) برای تشخیص بیماری با عکس در دوره‌ی تست. قبل از انتشار خالی شود.
/// کلید را می‌شود از تنظیمات اپ هم وارد کرد.
const plantIdApiKey = String.fromEnvironment('PLANTID_KEY');

/// سقف‌های نسخه‌ی رایگان
// دوره‌ی تست: سقف بالاتر تا تست‌ها گیر نکنند؛ برای انتشار به ۳ برگردان
const freeDailyScans = 30;
/// ۰ = بدون سقف. فعلاً نامحدود؛ بعد از جذب کاربر دوباره سقف گذاشته می‌شود.
const freeMaxPlants = 0;

/// سؤال‌های رایگان روزانه از گیاه‌پزشک
const freeDailyQuestions = 10;

/// آدرس سرور حساب کاربری (PocketBase، پوشه‌ی server/pocketbase)، بدون / در انتها.
/// خالی = ورود غیرفعال؛ اپ فقط روی گوشی کار می‌کند.
const accountServerUrl = '';

const appVersion = '0.20.0';

/// قیمت پلن‌های اشتراک (تومان). تا وقتی پرداخت کافه‌بازار وصل نشده null می‌مانند و اپ قیمتی نشان نمی‌دهد.
const int? planYearPrice = null;
const int? planMonthPrice = null;

/// اسم اپ در متن‌ها (اسم نهایی که انتخاب شد فقط همین‌جا عوض می‌شود)
const appNameFa = 'بَرگا';
const appNameEn = 'Barga';

/// آدرس صفحه‌ی حریم خصوصی (برای ورود و انتشار در کافه‌بازار لازم است)
const privacyPolicyUrl = '';
