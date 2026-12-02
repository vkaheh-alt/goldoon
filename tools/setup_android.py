#!/usr/bin/env python3
"""
بعد از «flutter create» اجرا می‌شود و پوشه‌ی android را برای گلدون تنظیم می‌کند:
  - شناسه‌ی برنامه ir.goldoon.app و حداقل اندروید ۷ (minSdk 24)
  - نام برنامه «گلدون»، مجوزها (دوربین، اعلان، اینترنت، راه‌اندازی دوباره)
  - گیرنده‌های یادآور و کدهای بومی (سنسور نور، لوکس دوربین)
اجرای چندباره مشکلی ندارد.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(ROOT, "android", "app")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def write(p, s):
    with open(p, "w", encoding="utf-8") as f:
        f.write(s)


def fail(msg):
    print("✗ " + msg)
    sys.exit(1)


if not os.path.isdir(APP):
    fail("پوشه‌ی android/app پیدا نشد؛ اول «flutter create» اجرا شود (setup.sh این کار را می‌کند).")

# ---------------------------------------------------------------- build.gradle(.kts)
gradle = next((p for p in (os.path.join(APP, "build.gradle.kts"), os.path.join(APP, "build.gradle")) if os.path.exists(p)), None)
if not gradle:
    fail("فایل build.gradle برنامه پیدا نشد.")
g = read(gradle)
kts = gradle.endswith(".kts")
g = re.sub(r'applicationId\s*=?\s*"[^"]*"', 'applicationId = "ir.goldoon.app"', g)
g = re.sub(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion", "minSdk = 24", g)
g = re.sub(r"minSdk(Version)?\s*=?\s*\b(1\d|2[0-3])\b", "minSdk = 24", g)
write(gradle, g)
ns = re.search(r'namespace\s*=?\s*"([^"]+)"', g)
if not ns:
    fail("namespace در build.gradle پیدا نشد.")
pkg = ns.group(1)
print("✓ build.gradle: applicationId = ir.goldoon.app ، minSdk = 24 ، namespace =", pkg)

# ---------------------------------------------------------------- کدهای بومی
kotlin_dir = os.path.join(APP, "src", "main", "kotlin", *pkg.split("."))
os.makedirs(kotlin_dir, exist_ok=True)
# MainActivity پیش‌فرض flutter create (اگر جای دیگری ساخته شده) حذف می‌شود تا دوتا نشود
for old in glob.glob(os.path.join(APP, "src", "main", "**", "MainActivity.*"), recursive=True):
    if os.path.dirname(old) != kotlin_dir or old.endswith(".java"):
        os.remove(old)
for name in ("MainActivity.kt", "GoldoonNative.kt"):
    src = read(os.path.join(ROOT, "native", name)).replace("__PKG__", pkg)
    write(os.path.join(kotlin_dir, name), src)
print("✓ کدهای بومی در", os.path.relpath(kotlin_dir, ROOT))

# ---------------------------------------------------------------- آیکون برنامه و اعلان
import shutil
res_src = os.path.join(ROOT, "native", "res")
for path in glob.glob(os.path.join(res_src, "**", "*.xml"), recursive=True):
    dst = os.path.join(APP, "src", "main", "res", os.path.relpath(path, res_src))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy(path, dst)
print("✓ آیکون گلدون")

# ---------------------------------------------------------------- AndroidManifest
mf = os.path.join(APP, "src", "main", "AndroidManifest.xml")
m = read(mf)
perms = [
    "android.permission.INTERNET",
    "android.permission.CAMERA",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.RECEIVE_BOOT_COMPLETED",
]
add = "".join(f'\n    <uses-permission android:name="{p}"/>' for p in perms if p not in m)
if 'android.hardware.camera"' not in m:
    add += '\n    <uses-feature android:name="android.hardware.camera" android:required="false"/>'
if add:
    m = re.sub(r"(<manifest[^>]*>)", r"\1" + add.replace("\\", "\\\\"), m, count=1)
m = re.sub(r'android:label="[^"]*"', 'android:label="گلدون"', m, count=1)
if "ReminderReceiver" not in m:
    receivers = (
        '\n        <receiver android:name=".ReminderReceiver" android:exported="false"/>'
        '\n        <receiver android:name=".BootReceiver" android:exported="true">'
        '\n            <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/></intent-filter>'
        "\n        </receiver>\n    "
    )
    m = m.replace("</application>", receivers + "</application>", 1)
if 'android:scheme="https"' not in m:
    q = ('\n    <queries>\n        <intent>\n            <action android:name="android.intent.action.VIEW"/>'
         '\n            <data android:scheme="https"/>\n        </intent>\n    </queries>\n')
    m = m.replace("</manifest>", q + "</manifest>", 1)
write(mf, m)
print("✓ AndroidManifest: نام «گلدون»، مجوزها، یادآور")

# ---------------------------------------------------------------- تست پیش‌فرض flutter create (به MyApp اشاره دارد)
t = os.path.join(ROOT, "test", "widget_test.dart")
if os.path.exists(t) and "MyApp" in read(t):
    os.remove(t)
print("✓ آماده است")
