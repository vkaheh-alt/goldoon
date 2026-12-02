# سرور واسط گلدون

اپ مستقیم به سرویس‌های شناسایی و هوش مصنوعی وصل نمی‌شود؛ به این سرور وصل می‌شود.
کلیدها فقط روی سرور می‌مانند (از داخل APK قابل استخراج نیستند) و عوض کردن سرویس‌ها نیازی به انتشار نسخه‌ی جدید اپ ندارد.

| مسیر | کار |
|---|---|
| `POST /identify` | عکس را به Pl@ntNet (یا Plant.id) می‌فرستد |
| `POST /health` | عکس را برای تشخیص بیماری به Plant.id Health می‌فرستد (کلید `PLANT_ID_KEY`) |
| `POST /doctor` | سؤال کاربر + اطلاعات گیاه را به هوش مصنوعی می‌دهد («گیاه‌پزشک») |

## راه‌اندازی روی Cloudflare Workers (رایگان برای حجم کم)

۱. در https://dash.cloudflare.com ثبت‌نام کن ← Workers & Pages ← Create ← Worker.
۲. محتوای `worker.js` را جایگزین کد پیش‌فرض کن و Deploy بزن.
۳. در Settings › Variables and Secrets این‌ها را اضافه کن (نوع Secret):

| نام | مقدار |
|---|---|
| `APP_TOKEN` | یک رمز تصادفی طولانی؛ همان را در `lib/config.dart` → `serverToken` بگذار |
| `PLANTNET_KEY` | کلید Pl@ntNet |
| `PLANT_ID_KEY` | کلید Plant.id (kindwise) برای تشخیص بیماری با عکس |
| `AI_PROVIDER` | `anthropic` یا `openai` |
| `AI_API_KEY` | کلید سرویس هوش مصنوعی |
| `AI_MODEL` | مثلاً `claude-haiku-5-5`، یا نام مدل سرویس سازگار با OpenAI |
| `AI_BASE_URL` | فقط برای `openai`؛ آدرس پایه، مثلاً `https://…/v1` |

۴. آدرس Worker (مثلاً `https://goldoon.<نام>.workers.dev`) را در `lib/config.dart` → `serverUrl` بگذار و `plantNetApiKey` را خالی کن.

## انتخاب سرویس هوش مصنوعی

- **Anthropic (Claude):** `AI_PROVIDER=anthropic`. ایران جزو کشورهای پشتیبانی‌شده‌ی API نیست؛ حساب، پرداخت و استفاده باید با شرایط Anthropic سازگار باشد.
- **هر سرویس سازگار با OpenAI:** `AI_PROVIDER=openai` و `AI_BASE_URL`. این شامل مدل‌های متن‌باز (مثل Qwen-VL یا Llama Vision) روی سرور ابری خودت هم می‌شود (با vLLM یا Ollama که هر دو آدرس سازگار با OpenAI می‌دهند).

قبل از استفاده‌ی واقعی، شرایط استفاده و کشورهای مجاز هر سرویس را خودت بررسی کن.

## نکته‌ها

- Cloudflare Workers ممکن است از داخل ایران همیشه در دسترس نباشد؛ سرور را می‌شود روی هر میزبانی که Node/Workers اجرا می‌کند هم گذاشت.
- برای جلوگیری از سوءاستفاده، سقف روزانه‌ی هر کاربر در خود اپ هست (`freeDailyScans`، `freeDailyQuestions`). برای محدودیت جدی‌تر روی سرور، Cloudflare Rate Limiting یا KV اضافه کن.
