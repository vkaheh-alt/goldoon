import 'package:flutter/material.dart';

import 'ph.dart';
import 'theme.dart';

/// تصویرسازی‌های تخت خود گلدون (tools/illustrations.py)
class Ill {
  Ill._();
  static String _a(String n) => 'assets/illustrations/$n.webp';
  static final pottedPlant = _a('tulip_pot'),
      seedling = _a('sprout_hand'),
      sun = _a('sun'),
      sunCloud = _a('sun_cloud'),
      droplet = _a('droplet'),
      magnifier = _a('magnifier'),
      camera = _a('camera'),
      luggage = _a('suitcase'),
      airplane = _a('suitcase'),
      gift = _a('gift'),
      house = _a('house'),
      office = _a('office'),
      cat = _a('cat'),
      bell = _a('bell'),
      scissors = _a('scissors'),
      bug = _a('ladybug'),
      ladybug = _a('ladybug'),
      stethoscope = _a('aid'),
      microscope = _a('magnifier'),
      bulb = _a('bulb'),
      herb = _a('monstera'),
      cactus = _a('cactus'),
      sparkles = _a('sparkles'),
      thermometer = _a('thermometer'),
      snowflake = _a('snowflake'),
      calendar = _a('calendar'),
      bags = _a('gift'),
      party = _a('sparkles'),
      leafWind = _a('monstera'),
      bookmark = _a('bookmark'),
      check = _a('check'),
      phone = _a('phone'),
      cloud = _a('cloud'),
      hourglass = _a('calendar'),
      moon = _a('moon'),
      sunflower = _a('sunflower'),
      tulip = _a('tulip_pot'),
      watering = _a('watering');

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
