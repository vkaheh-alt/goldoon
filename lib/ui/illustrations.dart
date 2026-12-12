// ساخته‌شده از روی تصویرسازی‌های وکتور فیگما (صفحه‌ی Components) — لایه‌های متحرک هر تصویر
import 'package:flutter/painting.dart';

import 'motion_illustration.dart';

const illHero = IllSpec('hero', 664, 603, [
  IllLayer('hero_d0.svg', IllMotion.twinkle, 331.2, 52.4, 0.0),
  IllLayer('hero_d1.svg', IllMotion.bob, 566.6, 100.4, 0.37),
  IllLayer('hero_d2.svg', IllMotion.bob, 611.2, 331.3, 0.74),
  IllLayer('hero_d3.svg', IllMotion.leaf, 602.1, 429.2, 0.11),
  IllLayer('hero_d4.svg', IllMotion.leaf, 49.9, 242.8, 0.48),
  IllLayer('hero_d5.svg', IllMotion.bob, 46.1, 340.2, 0.85),
  IllLayer('hero_d6.svg', IllMotion.bob, 376.8, 122.1, 0.22),
]);

const illRelax = IllSpec('relax', 606, 543, [
  IllLayer('relax_d0.svg', IllMotion.bob, 287.8, 149.4, 0.0),
  IllLayer('relax_d1.svg', IllMotion.leaf, 264.1, 48.8, 0.37),
  IllLayer('relax_d2.svg', IllMotion.bob, 469.8, 163.0, 0.74),
  IllLayer('relax_d3.svg', IllMotion.bob, 62.0, 127.3, 0.11),
  IllLayer('relax_d4.svg', IllMotion.bob, 582.6, 443.6, 0.48),
  IllLayer('relax_d5.svg', IllMotion.leaf, 104.4, 53.5, 0.85),
  IllLayer('relax_d6.svg', IllMotion.leaf, 52.2, 410.3, 0.22),
  IllLayer('relax_d7.svg', IllMotion.leaf, 400.6, 124.6, 0.59),
  IllLayer('relax_d8.svg', IllMotion.twinkle, 351.7, 82.6, 0.96),
  IllLayer('relax_d9.svg', IllMotion.twinkle, 35.0, 197.5, 0.33),
  IllLayer('relax_d10.svg', IllMotion.twinkle, 580.8, 178.5, 0.7),
  IllLayer('relax_d11.svg', IllMotion.twinkle, 289.2, 242.0, 0.07),
  IllLayer('relax_d12.svg', IllMotion.twinkle, 178.9, 32.6, 0.44),
]);

const illEmpty = IllSpec('empty', 647, 511, [
  IllLayer('empty_d0.svg', IllMotion.twinkle, 435.1, 161.3, 0.0),
  IllLayer('empty_d1.svg', IllMotion.bob, 139.4, 104.0, 0.37),
  IllLayer('empty_d2.svg', IllMotion.twinkle, 363.7, 46.5, 0.74),
  IllLayer('empty_d3.svg', IllMotion.bob, 566.0, 227.8, 0.11),
  IllLayer('empty_d4.svg', IllMotion.leaf, 65.5, 322.3, 0.48),
  IllLayer('empty_d5.svg', IllMotion.leaf, 593.8, 300.9, 0.85),
  IllLayer('empty_d6.svg', IllMotion.twinkle, 447.2, 63.7, 0.22),
  IllLayer('empty_d7.svg', IllMotion.bob, 326.0, 178.1, 0.59),
  IllLayer('empty_d8.svg', IllMotion.twinkle, 206.5, 40.4, 0.96),
]);

/// جای تاج درخت، لوله‌ی آب‌پاش و خاک در تصویر «باغبان» (مختصات SVG، پیش از قرینه‌شدن)
const gardenerFx = GardenerFx(
  swayRect: Rect.fromLTRB(70, 78, 288, 405),
  swayPivot: Offset(190, 432),
  spout: Offset(291, 338),
  soil: Offset(214, 430),
);
