import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// پخش دقیق موشنی که روی تصویرسازی‌ها در فیگما ساخته شده.
///
/// هر تصویرسازی در assets/illustrations/anim/<name>/ به لایه‌ها شکسته شده
/// (لایه‌های ثابت + هر بخش متحرک جدا) و m.json کی‌فریم‌های فیگما را نگه می‌دارد:
/// rotate / translate / scale / opacity با همان زمان‌بندی و easing فیگما (حلقه‌ی ۶ ثانیه‌ای).
class FigmaMotion extends StatefulWidget {
  final String name;
  final bool play;
  final Alignment alignment;
  const FigmaMotion(this.name, {super.key, this.play = true, this.alignment = Alignment.bottomCenter});

  static final Map<String, Future<_Manifest>> _cache = {};

  static Future<_Manifest> load(String name) => _cache.putIfAbsent(
        name,
        () => rootBundle.loadString('assets/illustrations/anim/$name/m.json').then((s) => _Manifest.parse(jsonDecode(s) as Map<String, dynamic>)),
      );

  @override
  State<FigmaMotion> createState() => _FigmaMotionState();
}

class _FigmaMotionState extends State<FigmaMotion> with SingleTickerProviderStateMixin {
  _Manifest? m;
  List<Widget>? pics;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 6000));

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final name = widget.name;
    FigmaMotion.load(name).then((v) {
      if (!mounted || name != widget.name) return;
      if (!mounted) return;
      _c.duration = Duration(milliseconds: v.dur);
      setState(() {
        m = v;
        pics = [
          for (var i = 0; i < v.layers.length; i++)
            RepaintBoundary(
              child: SvgPicture.asset('assets/illustrations/anim/${widget.name}/$i.svg', fit: BoxFit.fill),
            ),
        ];
      });
      _sync();
    }, onError: (Object _) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FigmaMotion old) {
    super.didUpdateWidget(old);
    if (old.name != widget.name) {
      m = null;
      pics = null;
      _load();
    }
    _sync();
  }

  void _sync() {
    if (m == null) return;
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.play && !reduced) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      if (reduced) _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final man = m;
    final p = pics;
    if (man == null || p == null) return const SizedBox.expand();
    return FittedBox(
      fit: BoxFit.contain,
      alignment: widget.alignment,
      child: SizedBox(
        width: man.w,
        height: man.h,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return Stack(clipBehavior: Clip.none, children: [
              for (var i = 0; i < man.layers.length; i++) _layer(man, man.layers[i], p[i], t),
            ]);
          },
        ),
      ),
    );
  }

  Widget _layer(_Manifest man, _Layer l, Widget pic, double t) {
    Widget child = pic;
    if (l.k >= 0) {
      final tr = man.tracks[l.k];
      final rot = (tr.r?.sample1(t) ?? tr.ir) * l.sg;
      final s = tr.s?.sample1(t) ?? tr.iS;
      final sx = (tr.sx?.sample1(t) ?? tr.iSx) * s;
      final sy = (tr.sy?.sample1(t) ?? tr.iSy) * s;
      final off = tr.t?.sample2(t) ?? Offset.zero;
      final op = tr.o?.sample1(t) ?? 1.0;
      final ox = l.px - l.x, oy = l.py - l.y;
      final mtx = Matrix4.identity()
        ..translate(off.dx + ox, off.dy + oy)
        ..rotateZ(rot)
        ..scale(sx, sy)
        ..translate(-ox, -oy);
      child = Transform(transform: mtx, child: child);
      if (op < 0.999) child = Opacity(opacity: op.clamp(0.0, 1.0), child: child);
    }
    return Positioned(left: l.x, top: l.y, width: l.w, height: l.h, child: child);
  }
}

class _Manifest {
  final double w, h;
  final int dur;
  final List<_Tracks> tracks;
  final List<_Layer> layers;
  _Manifest(this.w, this.h, this.dur, this.tracks, this.layers);

  static _Manifest parse(Map<String, dynamic> j) => _Manifest(
        (j['w'] as num).toDouble(),
        (j['h'] as num).toDouble(),
        (j['dur'] as num).toInt(),
        [for (final t in j['tracks'] as List) _Tracks.parse(t as Map<String, dynamic>)],
        [for (final l in j['layers'] as List) _Layer.parse(l as List)],
      );
}

class _Layer {
  final int k, sg;
  final double x, y, w, h, px, py;
  _Layer(this.k, this.x, this.y, this.w, this.h, this.px, this.py, this.sg);
  static _Layer parse(List l) {
    double d(int i) => (l[i] as num).toDouble();
    return _Layer((l[0] as num).toInt(), d(1), d(2), d(3), d(4), d(5), d(6), (l[7] as num).toInt());
  }
}

class _Tracks {
  final _Track? r, s, sx, sy, o, t;
  final double ir, iS, iSx, iSy;
  _Tracks(this.r, this.s, this.sx, this.sy, this.o, this.t, this.ir, this.iS, this.iSx, this.iSy);

  static _Tracks parse(Map<String, dynamic> j) {
    _Track? tr(String k, int dim) => j[k] == null ? null : _Track.parse(j[k] as List, dim);
    final i = (j['i'] as Map<String, dynamic>?) ?? const {};
    double iv(String k, double d) => (i[k] as num?)?.toDouble() ?? d;
    return _Tracks(tr('r', 1), tr('s', 1), tr('sx', 1), tr('sy', 1), tr('o', 1), tr('t', 2), iv('r', 0), iv('s', 1), iv('sx', 1), iv('sy', 1));
  }
}

/// کی‌فریم‌ها با easing فیگما (CSS): linear، ease-in-out، ease-out، ease-in، ease
class _Track {
  static const _curves = <Curve>[
    Curves.linear,
    Cubic(0.42, 0, 0.58, 1),
    Cubic(0, 0, 0.58, 1),
    Cubic(0.42, 0, 1, 1),
    Cubic(0.25, 0.1, 0.25, 1),
  ];
  final List<double> at;
  final List<List<double>> v;
  final List<int> e;
  _Track(this.at, this.v, this.e);

  static _Track parse(List kfs, int dim) {
    final at = <double>[], e = <int>[];
    final v = <List<double>>[];
    for (final k in kfs) {
      final l = k as List;
      at.add((l[0] as num).toDouble());
      v.add([for (var d = 0; d < dim; d++) (l[1 + d] as num).toDouble()]);
      e.add((l[1 + dim] as num).toInt());
    }
    return _Track(at, v, e);
  }

  List<double> _sample(double t) {
    if (t <= at.first) return v.first;
    for (var i = 0; i < at.length - 1; i++) {
      if (t <= at[i + 1]) {
        final span = at[i + 1] - at[i];
        var u = span <= 0 ? 1.0 : (t - at[i]) / span;
        u = _curves[math.min(e[i], _curves.length - 1)].transform(u.clamp(0.0, 1.0));
        return [for (var d = 0; d < v[i].length; d++) v[i][d] + (v[i + 1][d] - v[i][d]) * u];
      }
    }
    return v.last;
  }

  double sample1(double t) => _sample(t)[0];
  Offset sample2(double t) {
    final s = _sample(t);
    return Offset(s[0], s[1]);
  }
}
