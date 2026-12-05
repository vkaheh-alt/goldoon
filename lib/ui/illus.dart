import 'package:flutter/material.dart';

import 'ph.dart';
import 'theme.dart';

/// تصویرسازی‌های سه‌بعدی Fluent Emoji مایکروسافت (مجوز MIT، github.com/microsoft/fluentui-emoji)
class Ill {
  Ill._();
  static String _a(String n) => 'assets/illustrations/$n.webp';
  static final pottedPlant = _a('potted_plant'),
      seedling = _a('seedling'),
      sun = _a('sun'),
      sunCloud = _a('sun_behind_cloud'),
      droplet = _a('droplet'),
      magnifier = _a('magnifying_glass_tilted_left'),
      camera = _a('camera'),
      luggage = _a('luggage'),
      airplane = _a('airplane'),
      gift = _a('wrapped_gift'),
      house = _a('house'),
      office = _a('office_building'),
      cat = _a('cat'),
      bell = _a('bell'),
      scissors = _a('scissors'),
      bug = _a('bug'),
      ladybug = _a('lady_beetle'),
      stethoscope = _a('stethoscope'),
      microscope = _a('microscope'),
      bulb = _a('light_bulb'),
      herb = _a('herb'),
      cactus = _a('cactus'),
      sparkles = _a('sparkles'),
      thermometer = _a('thermometer'),
      snowflake = _a('snowflake'),
      calendar = _a('calendar'),
      bags = _a('shopping_bags'),
      party = _a('party_popper'),
      leafWind = _a('leaf_fluttering_in_wind'),
      bookmark = _a('bookmark'),
      check = _a('check_mark_button'),
      phone = _a('mobile_phone'),
      cloud = _a('cloud'),
      hourglass = _a('hourglass_not_done'),
      moon = _a('crescent_moon'),
      sunflower = _a('sunflower'),
      tulip = _a('tulip');

  /// آیکون ردیف‌ها ← تصویر سه‌بعدی (اگر جفت مناسبی دارد)
  static final Map<IconData, String> forRow = {
    Ph.bellFill: bell,
    Ph.sunHorizon: sunCloud,
    Ph.pawPrintFill: cat,
    Ph.scan: camera,
    Ph.cameraFill: camera,
    Ph.bandaids: microscope,
    Ph.crownSimpleFill: sparkles,
    Ph.sun: sun,
    Ph.sunFill: sun,
    Ph.dropFill: droplet,
    Ph.thermometerSimpleFill: thermometer,
    Ph.wind: leafWind,
    Ph.firstAidKit: stethoscope,
    Ph.chatCircleDots: magnifier,
    Ph.scissors: scissors,
    Ph.bookOpenTextFill: herb,
    Ph.deviceMobile: phone,
    Ph.cloudCheck: cloud,
    Ph.suitcaseRolling: luggage,
    Ph.clock: hourglass,
  };

  /// آیکون حالت‌های خالی/خطا ← تصویر سه‌بعدی
  static final Map<IconData, String> forState = {
    Ph.plant: pottedPlant,
    Ph.slidersHorizontal: magnifier,
    Ph.bookmarkSimple: bags,
    Ph.firstAidKit: stethoscope,
    Ph.wind: leafWind,
    Ph.question: magnifier,
    Ph.binoculars: microscope,
    Ph.checkCircle: sparkles,
  };
}

/// یک تصویر سه‌بعدی؛ با float آرام (با «کاهش حرکت» ثابت)
class Illus extends StatefulWidget {
  final String asset;
  final double size;
  final bool float;
  const Illus(this.asset, {super.key, this.size = 120, this.float = false});

  @override
  State<Illus> createState() => _IllusState();
}

class _IllusState extends State<Illus> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.float && !Motion.reduced(context) && _c == null) {
      _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = ExcludeSemantics(
      child: Image.asset(widget.asset,
          width: widget.size, height: widget.size, fit: BoxFit.contain, filterQuality: FilterQuality.medium, cacheWidth: (widget.size * 3).round()),
    );
    final c = _c;
    if (c == null) return img;
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) => Transform.translate(offset: Offset(0, -6 * Curves.easeInOut.transform(c.value)), child: child),
      child: img,
    );
  }
}
