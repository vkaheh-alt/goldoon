/// <reference path="../pb_data/types.d.ts" />
// ساختار داده‌ی گلدون روی PocketBase (نسخه‌ی ۰٫۲۳ به بعد)
// users: حساب با شماره موبایل · otps: کدهای پیامکی موقت · backups: نسخه‌ی پشتیبان هر کاربر
migrate((app) => {
  const users = app.findCollectionByNameOrId("users");
  users.fields.add(new TextField({ name: "phone", pattern: "^09[0-9]{9}$" }));
  users.fields.add(new TextField({ name: "display_name", max: 60 }));
  users.indexes.push("CREATE UNIQUE INDEX idx_users_phone ON users (phone) WHERE phone != ''");
  // کاربر فقط حساب خودش را می‌بیند/ویرایش/حذف می‌کند؛ ساخت حساب فقط از مسیر کد پیامکی
  users.listRule = "id = @request.auth.id";
  users.viewRule = "id = @request.auth.id";
  users.createRule = null;
  users.updateRule = "id = @request.auth.id";
  users.deleteRule = "id = @request.auth.id";
  app.save(users);

  const otps = new Collection({
    type: "base",
    name: "otps",
    fields: [
      { name: "phone", type: "text", required: true },
      { name: "code_hash", type: "text", required: true },
      { name: "expires", type: "number", required: true },
      { name: "attempts", type: "number" },
      { name: "sent_at", type: "number" },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_otps_phone ON otps (phone)"],
    // هیچ دسترسی عمومی؛ فقط هوک‌های سرور
    listRule: null, viewRule: null, createRule: null, updateRule: null, deleteRule: null,
  });
  app.save(otps);

  const backups = new Collection({
    type: "base",
    name: "backups",
    fields: [
      { name: "user", type: "relation", required: true, collectionId: users.id, maxSelect: 1, cascadeDelete: true },
      { name: "data", type: "json", maxSize: 5000000 },
      { name: "plants_count", type: "number" },
      { name: "app_version", type: "text" },
      { name: "device", type: "text" },
      { name: "updated", type: "autodate", onCreate: true, onUpdate: true },
    ],
    indexes: ["CREATE UNIQUE INDEX idx_backups_user ON backups (user)"],
    listRule: "user = @request.auth.id",
    viewRule: "user = @request.auth.id",
    createRule: "@request.auth.id != '' && user = @request.auth.id",
    updateRule: "user = @request.auth.id && @request.body.user:isset = false",
    deleteRule: "user = @request.auth.id",
  });
  app.save(backups);
}, (app) => {
  for (const n of ["backups", "otps"]) {
    try { app.delete(app.findCollectionByNameOrId(n)); } catch (_) {}
  }
});
