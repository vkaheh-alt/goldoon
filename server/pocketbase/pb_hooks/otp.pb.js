/// <reference path="../pb_data/types.d.ts" />
// ورود با شماره موبایل و کد پیامکی (کاوه‌نگار، روش Verify Lookup)
// متغیرهای محیطی: KAVENEGAR_KEY ، KAVENEGAR_TEMPLATE (پیش‌فرض goldoon)
// اگر KAVENEGAR_KEY خالی باشد (فقط برای تست) کد در لاگ سرور چاپ می‌شود.
// نکته: در PocketBase هر هندلر در محیط جدا اجرا می‌شود؛ توابع کمکی با require از utils.js می‌آیند.

routerAdd("POST", "/api/goldoon/otp/request", (e) => {
  const u = require(`${__hooks}/utils.js`);
  const phone = u.normalizePhone((e.requestInfo().body || {}).phone);
  if (!phone) return e.json(400, { message: "شماره موبایل درست نیست" });

  const now = Date.now();
  let rec = null;
  try { rec = $app.findFirstRecordByData("otps", "phone", phone); } catch (_) {}
  if (rec && now - (rec.getInt("sent_at") || 0) < 60000) {
    return e.json(429, { message: "یک دقیقه صبر کن و دوباره امتحان کن" });
  }

  const code = String(10000 + Math.floor(Math.random() * 90000));
  const key = $os.getenv("KAVENEGAR_KEY");
  if (key) {
    const template = $os.getenv("KAVENEGAR_TEMPLATE") || "goldoon";
    const res = $http.send({
      url: `https://api.kavenegar.com/v1/${key}/verify/lookup.json?receptor=${phone}&token=${code}&template=${encodeURIComponent(template)}`,
      method: "GET",
      timeout: 15,
    });
    if (res.statusCode !== 200) {
      console.log("kavenegar error", res.statusCode, res.raw);
      return e.json(502, { message: "ارسال پیامک ناموفق بود؛ کمی بعد دوباره امتحان کن" });
    }
  } else {
    console.log(`[DEV] OTP for ${phone}: ${code}`);
  }

  if (!rec) rec = new Record($app.findCollectionByNameOrId("otps"));
  rec.set("phone", phone);
  rec.set("code_hash", $security.sha256(code + ":" + phone));
  rec.set("expires", now + 2 * 60 * 1000);
  rec.set("attempts", 0);
  rec.set("sent_at", now);
  $app.save(rec);
  return e.json(200, { ok: true, ttl: 120 });
});

routerAdd("POST", "/api/goldoon/otp/verify", (e) => {
  const u = require(`${__hooks}/utils.js`);
  const body = e.requestInfo().body || {};
  const phone = u.normalizePhone(body.phone);
  const code = u.toLatinDigits(String(body.code || "")).trim();
  if (!phone || !/^[0-9]{5}$/.test(code)) return e.json(400, { message: "کد درست نیست" });

  let rec;
  try { rec = $app.findFirstRecordByData("otps", "phone", phone); } catch (_) {
    return e.json(400, { message: "اول کد بگیر" });
  }
  if (Date.now() > rec.getInt("expires")) { $app.delete(rec); return e.json(400, { message: "کد منقضی شده؛ دوباره بگیر" }); }
  if (rec.getInt("attempts") >= 5) { $app.delete(rec); return e.json(429, { message: "تلاش زیاد؛ دوباره کد بگیر" }); }
  if (rec.getString("code_hash") !== $security.sha256(code + ":" + phone)) {
    rec.set("attempts", rec.getInt("attempts") + 1);
    $app.save(rec);
    return e.json(400, { message: "کد اشتباه است" });
  }
  $app.delete(rec);

  let user;
  try {
    user = $app.findFirstRecordByData("users", "phone", phone);
  } catch (_) {
    user = new Record($app.findCollectionByNameOrId("users"));
    user.set("phone", phone);
    user.setEmail(`${phone}@phone.goldoon.app`);
    user.setPassword($security.randomString(32));
    user.setVerified(true);
    $app.save(user);
  }
  return $apis.recordAuthResponse(e, user, "otp");
});
