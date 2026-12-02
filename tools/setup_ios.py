#!/usr/bin/env python3
"""تنظیم پوشه‌ی ios بعد از `flutter create --platforms ios .`

  - شناسه‌ی ir.goldoon.app، اسم «گلدون»، زبان فارسی، حداقل iOS 13
  - متن اجازه‌ها (دوربین، گالری) و فعال کردن همان اجازه‌ها در permission_handler
  - کد بومی (native/ios/GoldoonNative.swift) ته AppDelegate.swift + ثبت کنار افزونه‌ها
  - آیکون و رنگ پس‌زمینه‌ی صفحه‌ی شروع
تکرارپذیر است: اجرای دوباره چیزی را دو بار اضافه نمی‌کند.
"""
import os
import plistlib
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IOS = os.path.join(ROOT, "ios")
RUNNER = os.path.join(IOS, "Runner")
if not os.path.isdir(RUNNER):
    sys.exit("✗ پوشه‌ی ios/Runner نیست؛ اول `flutter create --platforms ios .` را اجرا کن.")

BUNDLE = "ir.goldoon.app"
MIN_IOS = "15.0"

# ---------------------------------------------------------------- Info.plist
pl_path = os.path.join(RUNNER, "Info.plist")
with open(pl_path, "rb") as f:
    pl = plistlib.load(f)
pl["CFBundleDisplayName"] = "گلدون"
pl["CFBundleName"] = "goldoon"
pl["CFBundleDevelopmentRegion"] = "fa"
pl["CFBundleLocalizations"] = ["fa"]
pl["NSCameraUsageDescription"] = "برای شناسایی گیاه با عکس و تخمین نور جای گلدون از دوربین استفاده می‌شه."
pl["NSPhotoLibraryUsageDescription"] = "برای انتخاب عکس گیاه از گالری."
pl["ITSAppUsesNonExemptEncryption"] = False
pl["UIStatusBarStyle"] = "UIStatusBarStyleLightContent"
pl["UIViewControllerBasedStatusBarAppearance"] = True
# فقط حالت عمودی روی آیفون (طرح‌ها عمودی‌اند)
pl["UISupportedInterfaceOrientations"] = ["UIInterfaceOrientationPortrait"]
with open(pl_path, "wb") as f:
    plistlib.dump(pl, f)
print("✓ Info.plist")

# ---------------------------------------------------------------- project.pbxproj
pbx_path = os.path.join(IOS, "Runner.xcodeproj", "project.pbxproj")
pbx = open(pbx_path, encoding="utf-8").read()
# شناسه‌ی برنامه (تست‌ها RunnerTests شناسه‌ی جدا دارند)
pbx = re.sub(r"PRODUCT_BUNDLE_IDENTIFIER = [^;]*?\.RunnerTests;", f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE}.RunnerTests;", pbx)
pbx = re.sub(r"PRODUCT_BUNDLE_IDENTIFIER = (?![^;]*RunnerTests)[^;]*;", f"PRODUCT_BUNDLE_IDENTIFIER = {BUNDLE};", pbx)
pbx = re.sub(r"IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;", f"IPHONEOS_DEPLOYMENT_TARGET = {MIN_IOS};", pbx)
open(pbx_path, "w", encoding="utf-8").write(pbx)
print("✓ project.pbxproj:", BUNDLE, "· iOS", MIN_IOS)

# ---------------------------------------------------------------- Podfile
pod_path = os.path.join(IOS, "Podfile")
if os.path.exists(pod_path):
    pod = open(pod_path, encoding="utf-8").read()
    pod = re.sub(r"^#?\s*platform :ios, '[0-9.]+'", f"platform :ios, '{MIN_IOS}'", pod, flags=re.M)
    if "PERMISSION_CAMERA" not in pod:
        hook = """
    target.build_configurations.each do |config|
      # permission_handler: فقط اجازه‌هایی که اپ لازم دارد (بقیه خاموش تا اپل ایراد نگیرد)
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= ['$(inherited)']
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] += [
        'PERMISSION_CAMERA=1',
        'PERMISSION_PHOTOS=1',
        'PERMISSION_NOTIFICATIONS=1',
      ]
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '""" + MIN_IOS + """'
    end"""
        pod, n = re.subn(r"(flutter_additional_ios_build_settings\(target\))", r"\1" + hook.replace("\\", "\\\\"), pod, count=1)
        if n == 0:
            sys.exit("✗ جای post_install در Podfile پیدا نشد")
    open(pod_path, "w", encoding="utf-8").write(pod)
    print("✓ Podfile: اجازه‌های دوربین، گالری و اعلان")
else:
    print("! Podfile هنوز ساخته نشده؛ بعد از `flutter pub get` دوباره همین اسکریپت را اجرا کن.")

# ---------------------------------------------------------------- AppDelegate.swift
ad_path = os.path.join(RUNNER, "AppDelegate.swift")
ad = open(ad_path, encoding="utf-8").read()
if "class GoldoonNative" not in ad:
    native = open(os.path.join(ROOT, "native", "ios", "GoldoonNative.swift"), encoding="utf-8").read()
    imports = re.findall(r"^import \w+\s*$", native, flags=re.M)
    body = re.sub(r"^import \w+\s*$\n?", "", native, flags=re.M)
    m = re.search(r"^(\s*)GeneratedPluginRegistrant\.register\(with: ([^)]+)\)", ad, flags=re.M)
    if not m:
        sys.exit("✗ ثبت افزونه‌ها در AppDelegate.swift پیدا نشد")
    indent, target = m.group(1), m.group(2)
    ad = ad[: m.end()] + f"\n{indent}GoldoonNative.register(with: {target})" + ad[m.end():]
    head = "\n".join(i.strip() for i in imports if i.strip() not in ad)
    ad = (head + "\n" if head else "") + ad.rstrip() + "\n\n" + body
    open(ad_path, "w", encoding="utf-8").write(ad)
print("✓ AppDelegate.swift: کد بومی گلدون")

# ---------------------------------------------------------------- آیکون
icon_dst = os.path.join(RUNNER, "Assets.xcassets", "AppIcon.appiconset")
shutil.rmtree(icon_dst, ignore_errors=True)
shutil.copytree(os.path.join(ROOT, "native", "ios", "AppIcon.appiconset"), icon_dst)
print("✓ آیکون")

# ---------------------------------------------------------------- رنگ صفحه‌ی شروع (همان زمینه‌ی تیره‌ی اپ)
ls_path = os.path.join(RUNNER, "Base.lproj", "LaunchScreen.storyboard")
if os.path.exists(ls_path):
    ls = open(ls_path, encoding="utf-8").read()
    ls = re.sub(
        r'<color key="backgroundColor"[^/]*/>',
        '<color key="backgroundColor" red="0.0431" green="0.0667" blue="0.0549" alpha="1" colorSpace="custom" customColorSpace="sRGB"/>',
        ls,
    )
    open(ls_path, "w", encoding="utf-8").write(ls)
    print("✓ صفحه‌ی شروع تیره")
