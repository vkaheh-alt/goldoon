/// <reference path="../pb_data/types.d.ts" />
// قانون‌های پرسش و پاسخ: سقف روزانه، فیلتر محتوا، نام و نقش نویسنده، شمارنده‌ها، پنهان‌سازی با گزارش
// متغیر محیطی اختیاری: BLOCKED_WORDS (کلمه‌های ممنوع، جداشده با کاما)

// ---------- سؤال‌ها ----------
onRecordCreateRequest((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  const recent = $app.findRecordsByFilter("questions", "user = {:u} && created >= {:t}", "-created", 10, 0, { u: e.auth.id, t: c.since(86400000) });
  if (recent.length >= 3) throw new BadRequestError("امروز ۳ تا سؤال پرسیدی؛ فردا دوباره می‌تونی بپرسی.");
  const bad = c.badContent(e.record.getString("text"));
  if (bad) throw new BadRequestError(bad);
  const a = c.author(e);
  e.record.set("author_name", a.name);
  e.record.set("author_role", a.role);
  e.record.set("status", "open");
  e.record.set("solved_answer", "");
  e.record.set("solved_at", 0);
  e.record.set("outcome", "");
  e.record.set("answers_count", 0);
  e.next();
}, "questions");

// صاحب سؤال فقط وضعیت، جواب حل‌کننده و نتیجه‌ی «بهتر شد؟» را عوض می‌کند
onRecordUpdateRequest((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  const old = e.record.original();
  for (const f of ["text", "photo", "species_id", "species_fa", "context", "answers_count", "author_name", "author_role"]) {
    if (JSON.stringify(e.record.get(f)) !== JSON.stringify(old.get(f))) throw new BadRequestError("این بخش قابل ویرایش نیست.");
  }
  const status = e.record.getString("status");
  if (old.getString("status") === "hidden" || status === "hidden") throw new BadRequestError("این سؤال پنهان شده.");
  if (status === "solved") {
    const aid = e.record.getString("solved_answer");
    let ans;
    try { ans = $app.findRecordById("answers", aid); } catch (_) { throw new BadRequestError("جواب پیدا نشد."); }
    if (ans.getString("question") !== e.record.id) throw new BadRequestError("جواب مال این سؤال نیست.");
    if (old.getString("status") !== "solved") e.record.set("solved_at", Date.now());
  } else {
    e.record.set("solved_answer", "");
    e.record.set("solved_at", 0);
  }
  // «فرقی نکرد» یا «بدتر شد» ← سؤال دوباره باز می‌شود
  const outcome = e.record.getString("outcome");
  if (outcome && outcome !== old.getString("outcome") && outcome !== "better") {
    e.record.set("status", "open");
    e.record.set("solved_answer", "");
  }
  e.next();
}, "questions");

// ---------- جواب‌ها ----------
onRecordCreateRequest((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  const recent = $app.findRecordsByFilter("answers", "user = {:u} && created >= {:t}", "-created", 40, 0, { u: e.auth.id, t: c.since(86400000) });
  if (recent.length >= 30) throw new BadRequestError("امروز خیلی جواب دادی؛ فردا ادامه بده.");
  let q;
  try { q = $app.findRecordById("questions", e.record.getString("question")); } catch (_) { throw new BadRequestError("سؤال پیدا نشد."); }
  if (q.getString("status") === "hidden") throw new BadRequestError("این سؤال پنهان شده.");
  const bad = c.badContent(e.record.getString("text"));
  if (bad) throw new BadRequestError(bad);
  const a = c.author(e);
  e.record.set("author_name", a.name);
  e.record.set("author_role", a.role);
  e.record.set("helpful_count", 0);
  e.record.set("hidden", false);
  e.next();
}, "answers");

onRecordAfterCreateSuccess((e) => { const c = require(`${__hooks}/community_lib.js`); c.recountAnswers(e.record.getString("question")); e.next(); }, "answers");
onRecordAfterDeleteSuccess((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  const qid = e.record.getString("question");
  try {
    const q = $app.findRecordById("questions", qid);
    if (q.getString("solved_answer") === e.record.id) { q.set("status", "open"); q.set("solved_answer", ""); q.set("solved_at", 0); $app.save(q); }
  } catch (_) {}
  c.recountAnswers(qid);
  e.next();
}, "answers");

// ---------- «مفید بود» ----------
onRecordCreateRequest((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  try {
    const a = $app.findRecordById("answers", e.record.getString("answer"));
    if (a.getString("user") === e.auth.id) throw new BadRequestError("به جواب خودت نمی‌شه رأی داد.");
  } catch (err) { if (err instanceof BadRequestError) throw err; throw new BadRequestError("جواب پیدا نشد."); }
  e.next();
}, "votes");
onRecordAfterCreateSuccess((e) => { const c = require(`${__hooks}/community_lib.js`); c.recountVotes(e.record.getString("answer")); e.next(); }, "votes");
onRecordAfterDeleteSuccess((e) => { const c = require(`${__hooks}/community_lib.js`); c.recountVotes(e.record.getString("answer")); e.next(); }, "votes");

// ---------- گزارش: سه گزارش از سه نفر ← پنهان تا بررسی مدیر ----------
onRecordAfterCreateSuccess((e) => {
  const c = require(`${__hooks}/community_lib.js`);
  const type = e.record.getString("target_type");
  const id = e.record.getString("target_id");
  const n = $app.findRecordsByFilter("reports", "target_type = {:t} && target_id = {:i}", "", 0, 0, { t: type, i: id }).length;
  if (n >= 3) {
    try {
      if (type === "question") { const q = $app.findRecordById("questions", id); q.set("status", "hidden"); $app.save(q); }
      else { const a = $app.findRecordById("answers", id); a.set("hidden", true); $app.save(a); c.recountAnswers(a.getString("question")); }
    } catch (_) {}
  }
  e.next();
}, "reports");
