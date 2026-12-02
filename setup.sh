#!/bin/bash
# راه‌اندازی پروژه‌ی فلاتر گلدون (یک بار، بعد از نصب فلاتر)
set -e
cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "✗ فلاتر نصب نیست یا در PATH نیست. راهنمای README را ببین."
  exit 1
fi

echo "← ساخت پوشه‌ی android (فایل‌های موجود دست نمی‌خورند)…"
flutter create --org ir.goldoon --project-name goldoon --platforms android .

echo "← تنظیم شناسه، مجوزها، آیکون و کدهای بومی…"
python3 tools/setup_android.py

echo "← دریافت کتابخانه‌ها…"
flutter pub get

echo ""
echo "✓ تمام. حالا در Android Studio پوشه‌ی goldoon_flutter را باز کن و ▶ را بزن،"
echo "  یا برای ساخت APK:  ./build_apk.sh"
