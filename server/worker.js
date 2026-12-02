/**
 * سرور واسط گلدون (Cloudflare Worker)
 * ------------------------------------
 * کلیدها فقط این‌جا (در Secrets) نگه داشته می‌شوند و هیچ‌وقت داخل اپ نیستند.
 *
 * مسیرها:
 *   POST /identify   multipart، فیلد image (JPEG)
 *        → {"isPlant":true,"suggestions":[{"scientificName","probability","family","commonNames"}],"remaining":498}
 *   POST /doctor     JSON {"plant":{…}, "messages":[{"role":"user"|"assistant","text":"…"}], "image":"<base64 jpeg>"?}
 *        → {"reply":"…"}
 *
 * تنظیمات (wrangler secret put … / یا Settings › Variables در داشبورد Cloudflare):
 *   APP_TOKEN        رمز مشترک با اپ (همان serverToken در lib/config.dart) — جلوی استفاده‌ی غریبه‌ها را می‌گیرد
 *   PLANTNET_KEY     کلید Pl@ntNet  (اولویت دارد)
 *   PLANT_ID_KEY     یا کلید Plant.id (kindwise)
 *   AI_PROVIDER      "anthropic" یا "openai"  (openai یعنی هر سرویس سازگار با OpenAI، از جمله مدل متن‌باز روی سرور خودت)
 *   AI_API_KEY       کلید سرویس هوش مصنوعی
 *   AI_MODEL         مثلاً claude-haiku-5-5  یا نام مدل سرویس سازگار
 *   AI_BASE_URL      فقط برای openai: آدرس پایه، مثلاً https://example.com/v1
 *
 * عوض کردن سرویس هوش مصنوعی = فقط عوض کردن همین متغیرها؛ اپ دست نمی‌خورد.
 * قبل از استفاده، شرایط استفاده و کشورهای مجاز هر سرویس را خودت بررسی کن.
 */

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method !== "POST") return json({ error: "method" }, 405);
    if (env.APP_TOKEN && request.headers.get("x-goldoon-token") !== env.APP_TOKEN) {
      return json({ error: "unauthorized" }, 401);
    }
    try {
      if (url.pathname === "/identify") return await identify(request, env);
      if (url.pathname === "/doctor") return await doctor(request, env);
      if (url.pathname === "/health") return await health(request, env);
      return json({ error: "not found" }, 404);
    } catch (e) {
      return json({ error: "server", detail: String(e).slice(0, 200) }, 500);
    }
  },
};

/* ------------------------------------------------------------------ شناسایی */

async function identify(request, env) {
  const form = await request.formData();
  const file = form.get("image");
  if (!file || typeof file === "string") return json({ error: "image required" }, 400);
  if (file.size > 6 * 1024 * 1024) return json({ error: "too large" }, 413);

  if (env.PLANTNET_KEY) {
    const fd = new FormData();
    fd.append("images", file, "plant.jpg");
    fd.append("organs", "auto");
    const r = await fetch(
      `https://my-api.plantnet.org/v2/identify/all?nb-results=5&lang=en&api-key=${encodeURIComponent(env.PLANTNET_KEY)}`,
      { method: "POST", body: fd },
    );
    if (r.status === 404) return json({ isPlant: false, suggestions: [] });
    if (r.status === 429) return json({ error: "quota" }, 429);
    if (!r.ok) return json({ error: "upstream", status: r.status }, 502);
    const d = await r.json();
    return json({
      isPlant: true,
      remaining: d.remainingIdentificationRequests ?? null,
      suggestions: (d.results || []).slice(0, 3).map((x) => ({
        scientificName: x.species?.scientificNameWithoutAuthor || x.species?.scientificName || "",
        probability: x.score || 0,
        family: x.species?.family?.scientificNameWithoutAuthor || "",
        commonNames: (x.species?.commonNames || []).slice(0, 2),
      })),
    });
  }

  if (env.PLANT_ID_KEY) {
    const base64 = toBase64(await file.arrayBuffer());
    const r = await fetch("https://plant.id/api/v3/identification", {
      method: "POST",
      headers: { "Api-Key": env.PLANT_ID_KEY, "Content-Type": "application/json" },
      body: JSON.stringify({ images: [`data:image/jpeg;base64,${base64}`], similar_images: false }),
    });
    if (r.status === 429 || r.status === 402) return json({ error: "quota" }, 429);
    if (!r.ok) return json({ error: "upstream", status: r.status }, 502);
    const d = await r.json();
    const res = d.result || {};
    return json({
      isPlant: (res.is_plant?.binary ?? true) === true,
      suggestions: (res.classification?.suggestions || []).slice(0, 3).map((s) => ({
        scientificName: s.name,
        probability: s.probability,
        family: "",
        commonNames: [],
      })),
    });
  }
  return json({ error: "no identification key configured" }, 503);
}

/* ------------------------------------------------------------------ تشخیص بیماری با عکس */

// بدنه از اپ: { images: [base64], similar_images: false } ← همان را به Plant.id Health (v3) می‌دهد
// و پاسخ را بی‌تغییر برمی‌گرداند (اپ خودش نتیجه را به راهنمای فارسی وصل می‌کند).
async function health(request, env) {
  if (!env.PLANT_ID_KEY) return json({ error: "no Plant.id key configured" }, 503);
  const body = await request.json();
  const images = (body.images || []).slice(0, 3);
  if (!images.length) return json({ error: "empty" }, 400);
  if (images.some((i) => typeof i !== "string" || i.length > 6_000_000)) return json({ error: "too large" }, 413);
  const res = await fetch(
    "https://plant.id/api/v3/health_assessment?details=local_name,description,treatment,cause,common_names,url&language=en",
    {
      method: "POST",
      headers: { "Api-Key": env.PLANT_ID_KEY, "Content-Type": "application/json" },
      body: JSON.stringify({ images, similar_images: false }),
    },
  );
  const text = await res.text();
  return new Response(text, { status: res.status, headers: { "content-type": "application/json; charset=utf-8" } });
}

/* ------------------------------------------------------------------ گیاه‌پزشک */

const SYSTEM = `تو «گیاه‌پزشک گلدون» هستی؛ دستیار نگهداری گیاه آپارتمانی در یک اپ فارسی.
قواعد:
- فارسی ساده، صمیمی و کوتاه جواب بده (حداکثر حدود ۱۲۰ کلمه)، مگر کاربر توضیح بیشتر بخواهد.
- اول به «اطلاعات گیاه» که اپ فرستاده تکیه کن (داده‌ی منبع‌دار دانشنامه، نور اندازه‌گیری‌شده، تاریخچه‌ی آب‌دهی). عددی از خودت نساز.
- اگر از روی عکس یا توضیح مطمئن نیستی، صادقانه بگو و دو سه علت محتمل را با راه بررسی هرکدام بگو.
- رایج‌ترین علت‌ها را اول بررسی کن: آب زیاد/کم، نور نامناسب، کوددهی، آفت.
- برای سم و آفت‌کش فقط بگو طبق برچسب محصول مصرف شود؛ دوز نده.
- اگر گیاه برای حیوانات سمی است و کاربر درباره‌ی حیوان خانگی پرسید، طبق داده‌ی اپ بگو و توصیه کن در صورت خوردن فوراً با دامپزشک تماس بگیرد.
- درباره‌ی موضوعات غیر از گیاه و باغبانی، مؤدبانه بگو فقط درباره‌ی گیاه کمک می‌کنی.`;

async function doctor(request, env) {
  const body = await request.json();
  const msgs = (body.messages || []).slice(-10).filter((m) => m && m.text);
  if (!msgs.length) return json({ error: "empty" }, 400);
  if (body.image && body.image.length > 6_000_000) return json({ error: "too large" }, 413);

  const context = "اطلاعات گیاه (از اپ گلدون):\n" + JSON.stringify(body.plant || {}, null, 1).slice(0, 6000);
  const provider = (env.AI_PROVIDER || "anthropic").toLowerCase();
  const reply = provider === "openai" ? await askOpenAI(env, context, msgs, body.image) : await askAnthropic(env, context, msgs, body.image);
  return json({ reply });
}

async function askAnthropic(env, context, msgs, image) {
  const messages = msgs.map((m, i) => {
    const content = [];
    if (i === msgs.length - 1 && m.role !== "assistant") {
      if (image) content.push({ type: "image", source: { type: "base64", media_type: "image/jpeg", data: image } });
    }
    content.push({ type: "text", text: m.text });
    return { role: m.role === "assistant" ? "assistant" : "user", content };
  });
  const r = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: { "x-api-key": env.AI_API_KEY, "anthropic-version": "2023-06-01", "content-type": "application/json" },
    body: JSON.stringify({ model: env.AI_MODEL || "claude-haiku-5-5", max_tokens: 700, system: SYSTEM + "\n\n" + context, messages }),
  });
  if (!r.ok) throw new Error("anthropic " + r.status);
  const d = await r.json();
  return (d.content || []).filter((c) => c.type === "text").map((c) => c.text).join("\n").trim();
}

async function askOpenAI(env, context, msgs, image) {
  const messages = [{ role: "system", content: SYSTEM + "\n\n" + context }];
  msgs.forEach((m, i) => {
    if (i === msgs.length - 1 && m.role !== "assistant" && image) {
      messages.push({
        role: "user",
        content: [
          { type: "text", text: m.text },
          { type: "image_url", image_url: { url: `data:image/jpeg;base64,${image}` } },
        ],
      });
    } else {
      messages.push({ role: m.role === "assistant" ? "assistant" : "user", content: m.text });
    }
  });
  const base = (env.AI_BASE_URL || "").replace(/\/$/, "");
  const r = await fetch(`${base}/chat/completions`, {
    method: "POST",
    headers: { Authorization: `Bearer ${env.AI_API_KEY}`, "content-type": "application/json" },
    body: JSON.stringify({ model: env.AI_MODEL, max_tokens: 700, messages }),
  });
  if (!r.ok) throw new Error("openai-compatible " + r.status);
  const d = await r.json();
  return (d.choices?.[0]?.message?.content || "").trim();
}

/* ------------------------------------------------------------------ ابزار */

function json(obj, status = 200) {
  return new Response(JSON.stringify(obj), { status, headers: { "Content-Type": "application/json; charset=utf-8" } });
}

function toBase64(buf) {
  let binary = "";
  const bytes = new Uint8Array(buf);
  for (let i = 0; i < bytes.length; i += 0x8000) binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return btoa(binary);
}
