/// <reference path="../pb_data/types.d.ts" />
// پرسش و پاسخ (جامعه‌ی باغچه‌دارها)
// questions: سؤال با عکس و اطلاعات گیاه · answers: جواب‌ها · votes: «مفید بود» · reports: گزارش محتوا
// خواندن برای همه‌ی کاربران واردشده؛ نوشتن فقط با حساب. محدودیت‌ها، فیلتر و شمارنده‌ها در pb_hooks/community.pb.js
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  // نقش را فقط مدیر از پنل تعیین می‌کند: member / experienced (باغچه‌دار باتجربه) / expert (کارشناس)
  users.fields.add(new SelectField({ name: "role", values: ["member", "experienced", "expert"], maxSelect: 1 }));
  users.fields.add(new BoolField({ name: "banned" }));
  app.save(users);

  const authed = "@request.auth.id != '' && @request.auth.banned = false";

  const questions = new Collection({
    type: "base",
    name: "questions",
    fields: [
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
      { name: "author_name", type: "text", max: 60 },
      { name: "author_role", type: "text", max: 20 },
      { name: "text", type: "text", required: true, min: 10, max: 500 },
      { name: "photo", type: "file", maxSelect: 1, maxSize: 3000000, mimeTypes: ["image/jpeg", "image/png", "image/webp"], thumbs: ["400x400", "120x120"] },
      { name: "species_id", type: "text", max: 80 },
      { name: "species_fa", type: "text", max: 80 },
      { name: "context", type: "json", maxSize: 4000 },
      { name: "status", type: "select", values: ["open", "solved", "hidden"], maxSelect: 1 },
      { name: "solved_answer", type: "text", max: 20 },
      { name: "solved_at", type: "number" },
      { name: "outcome", type: "select", values: ["better", "same", "worse"], maxSelect: 1 },
      { name: "answers_count", type: "number" },
      { name: "created", type: "autodate", onCreate: true },
      { name: "updated", type: "autodate", onCreate: true, onUpdate: true },
    ],
    indexes: [
      "CREATE INDEX idx_q_species ON questions (species_id, status)",
      "CREATE INDEX idx_q_user ON questions (user)",
      "CREATE INDEX idx_q_created ON questions (created)",
    ],
    listRule: `${authed} && (status != 'hidden' || user = @request.auth.id)`,
    viewRule: `${authed} && (status != 'hidden' || user = @request.auth.id)`,
    createRule: `${authed} && user = @request.auth.id`,
    // فیلدهای قابل تغییر را هوک محدود می‌کند (status، solved_answer، outcome)
    updateRule: "user = @request.auth.id && @request.body.user:isset = false",
    deleteRule: "user = @request.auth.id",
  });
  app.save(questions);

  const answers = new Collection({
    type: "base",
    name: "answers",
    fields: [
      { name: "question", type: "relation", required: true, collectionId: questions.id, maxSelect: 1, cascadeDelete: true },
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
      { name: "author_name", type: "text", max: 60 },
      { name: "author_role", type: "text", max: 20 },
      { name: "text", type: "text", required: true, min: 5, max: 1500 },
      { name: "helpful_count", type: "number" },
      { name: "hidden", type: "bool" },
      { name: "created", type: "autodate", onCreate: true },
    ],
    indexes: ["CREATE INDEX idx_a_question ON answers (question)", "CREATE INDEX idx_a_user ON answers (user)"],
    listRule: `${authed} && (hidden = false || user = @request.auth.id)`,
    viewRule: `${authed} && (hidden = false || user = @request.auth.id)`,
    createRule: `${authed} && user = @request.auth.id`,
    updateRule: null,
    deleteRule: "user = @request.auth.id",
  });
  app.save(answers);

  const votes = new Collection({
    type: "base",
    name: "votes",
    fields: [
      { name: "answer", type: "relation", required: true, collectionId: answers.id, maxSelect: 1, cascadeDelete: true },
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_votes_once ON votes (answer, user)"],
    listRule: "user = @request.auth.id",
    viewRule: "user = @request.auth.id",
    createRule: `${authed} && user = @request.auth.id`,
    updateRule: null,
    deleteRule: "user = @request.auth.id",
  });
  app.save(votes);

  const reports = new Collection({
    type: "base",
    name: "reports",
    fields: [
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
      { name: "target_type", type: "select", required: true, values: ["question", "answer"], maxSelect: 1 },
      { name: "target_id", type: "text", required: true, max: 20 },
      { name: "reason", type: "select", values: ["spam", "rude", "wrong", "other"], maxSelect: 1 },
      { name: "created", type: "autodate", onCreate: true },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_reports_once ON reports (user, target_type, target_id)"],
    listRule: null, viewRule: null, updateRule: null, deleteRule: null,
    createRule: `${authed} && user = @request.auth.id`,
  });
  app.save(reports);
}, (app) => {
  for (const n of ["reports", "votes", "answers", "questions"]) {
    try { app.delete(app.findCollectionByNameOrId(n)); } catch (_) {}
  }
});
