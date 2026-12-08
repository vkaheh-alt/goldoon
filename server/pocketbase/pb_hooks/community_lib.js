// توابع کمکی پرسش و پاسخ؛ در PocketBase هر هندلر جدا اجرا می‌شود، پس با require آورده می‌شوند
function since(ms) {
  return new Date(Date.now() - ms).toISOString().replace("T", " ");
}

// پیام خطا برای محتوای نامناسب، یا null
function badContent(text) {
  const u = require(`${__hooks}/utils.js`);
  const t = u.toLatinDigits(String(text || "")).replace(/[\s\-]/g, "");
  if (/(\+98|0098|09)\d{9}/.test(t)) return "شماره‌ی تلفن نذار؛ برای امنیت خودت.";
  if (/(https?:\/\/|www\.|t\.me\/|\.ir\b|\.com\b)/i.test(String(text))) return "لینک گذاشتن مجاز نیست.";
  if (/@[a-z0-9_]{4,}/i.test(String(text))) return "آیدی گذاشتن مجاز نیست.";
  const words = ($os.getenv("BLOCKED_WORDS") || "").split(",").map((w) => w.trim()).filter(Boolean);
  for (const w of words) if (String(text).indexOf(w) >= 0) return "متن کلمه‌ی نامناسب داره.";
  return null;
}

function author(e) {
  const a = e.auth;
  const name = (a.getString("display_name") || "").trim() || "باغچه‌دار";
  return { name: name.slice(0, 60), role: a.getString("role") || "member" };
}

function recountAnswers(qid) {
  try {
    const q = $app.findRecordById("questions", qid);
    const n = $app.findRecordsByFilter("answers", "question = {:q} && hidden = false", "", 0, 0, { q: qid }).length;
    q.set("answers_count", n);
    $app.save(q);
  } catch (_) {}
}
function recountVotes(aid) {
  try {
    const a = $app.findRecordById("answers", aid);
    a.set("helpful_count", $app.findRecordsByFilter("votes", "answer = {:a}", "", 0, 0, { a: aid }).length);
    $app.save(a);
  } catch (_) {}
}

module.exports = { since, badContent, author, recountAnswers, recountVotes };
