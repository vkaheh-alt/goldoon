#!/bin/bash
# ساخت APK نسخه‌ی release با نام Goldoon-<نسخه>.apk در همین پوشه
set -e
cd "$(dirname "$0")"
DEFINES=""
[ -f keys.json ] && DEFINES="--dart-define-from-file=keys.json"
flutter build apk --release $DEFINES
VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')
cp build/app/outputs/flutter-apk/app-release.apk "Goldoon-$VERSION.apk"
echo "✓ Goldoon-$VERSION.apk ساخته شد"
