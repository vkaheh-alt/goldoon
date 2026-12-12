import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config.dart';
import '../data/app.dart';
import '../data/db.dart';
import '../doctor.dart';
import '../routes.dart';
import '../ui/glass.dart';
import '../ui/kit.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import '../util/fa.dart';
import '../ui/ph.dart';

/// گیاه‌پزشک: گفتگو درباره‌ی یک گیاه، با امکان فرستادن عکس.
/// همراه هر سؤال اطلاعات دانشنامه و (اگر گیاه خود کاربر باشد) نور و تاریخچه‌ی آب‌دهی فرستاده می‌شود.
class DoctorScreen extends StatefulWidget {
  final String? speciesId;
  final int? myPlantId;
  const DoctorScreen({super.key, this.speciesId, this.myPlantId});

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<DoctorMessage> _messages = [];
  File? _photo;
  bool _busy = false;
  String? _error;

  static const _starters = [
    'برگ‌هاش زرد شده، چی کار کنم؟',
    'نوک برگ‌هاش قهوه‌ای شده',
    'جای فعلیش براش مناسبه؟',
    'چند وقت یک‌بار آب بدم؟',
  ];

  MyPlant? get _mine => widget.myPlantId == null ? null : App.I.myPlant(widget.myPlantId!);

  String? get _speciesId => _mine?.speciesId ?? widget.speciesId;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (source == ImageSource.camera) {
      final st = await Permission.camera.request();
      if (!st.isGranted) return;
    }
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 80);
    if (x != null && mounted) setState(() => _photo = File(x.path));
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    final app = App.I;
    if (!app.prefs.subscribed && app.prefs.questionsToday() >= freeDailyQuestions) {
      await openPaywall(context, 'doctor');
      return;
    }
    final photo = _photo;
    setState(() {
      _messages.add(DoctorMessage(true, text, imagePath: photo?.path));
      _input.clear();
      _photo = null;
      _busy = true;
      _error = null;
    });
    _toEnd();
    try {
      final logs = _mine == null ? <CareLog>[] : await app.db.logs(_mine!.id);
      final ctx = DoctorService.context(app.plants.byId(_speciesId), _mine, logs);
      final reply = await DoctorService.ask(ctx, _messages, image: photo);
      app.prefs.registerQuestion();
      if (!mounted) return;
      setState(() => _messages.add(DoctorMessage(false, reply)));
    } on DoctorError catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
      _toEnd();
    }
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final p = App.I.plants.byId(_speciesId);
    final title = _mine?.nickname ?? p?.nameFa;

    return Scaffold(
      backgroundColor: g.ground,
      appBar: AppBar(
        backgroundColor: g.ground,
        titleSpacing: 0,
        title: Row(children: [
          if (_speciesId != null) ...[PlantBubble(_speciesId, 36), const SizedBox(width: 10)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('گیاه‌پزشک', style: T.headline),
              if (title != null) Text(title, style: T.caption.copyWith(color: g.muted)),
            ]),
          ),
        ]), actions: kHomeActions(context)),
      body: !DoctorService.available
          ? const Center(
              child: StateMessage(Ph.firstAidKit, 'گیاه‌پزشک هنوز وصل نیست',
                  'این بخش هنوز روشن نشده؛ به‌زودی میاد.'),
            )
          : Column(children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    BannerBox('جواب‌ها رو هوش مصنوعی می‌ده و ممکنه اشتباه باشه. برای مشکل جدی با گل‌فروش یا کارشناس گیاه‌پزشکی مشورت کن.',
                        Ph.info, BannerKind.neutral),
                    const SizedBox(height: 14),
                    if (_messages.isEmpty) ...[
                      Text('درباره‌ی ${title ?? 'گیاهت'} چی می‌خوای بدونی؟ می‌تونی عکس هم بفرستی.',
                          style: T.callout.copyWith(color: g.muted)),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final s in _starters)
                          ActionChip(label: Text(s), onPressed: () => _send(s), shape: const StadiumBorder()),
                      ]),
                    ],
                    for (final m in _messages) _Bubble(m),
                    if (_busy)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(children: [
                          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
                          const SizedBox(width: 10),
                          Text('گیاه‌پزشک داره بررسی می‌کنه…', style: T.footnote.copyWith(color: g.muted)),
                        ]),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      BannerBox(_error!, Ph.warningCircle, BannerKind.danger),
                    ],
                  ],
                ),
              ),
              if (_photo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(children: [
                    ClipRSuperellipse(borderRadius: BorderRadius.circular(12), child: Image.file(_photo!, width: 56, height: 56, fit: BoxFit.cover)),
                    const SizedBox(width: 8),
                    Text('عکس همراه سؤال فرستاده می‌شه', style: T.footnote.copyWith(color: g.muted)),
                    const Spacer(),
                    IconButton(tooltip: 'حذف عکس', onPressed: () => setState(() => _photo = null), icon: const Icon(Ph.x)),
                  ]),
                ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Glass(
                  radius: BorderRadius.circular(30),
                  padding: const EdgeInsets.all(6),
                  child: Row(children: [
                    PopupMenuButton<ImageSource>(
                      tooltip: 'افزودن عکس',
                      icon: Icon(Ph.cameraPlus, color: g.ink),
                      onSelected: _pickPhoto,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: ImageSource.camera, child: Text('دوربین')),
                        PopupMenuItem(value: ImageSource.gallery, child: Text('گالری')),
                      ],
                    ),
                    Expanded(
                      child: TextField(
                        controller: _input,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'سؤالت رو بنویس…',
                          hintStyle: T.callout.copyWith(color: g.muted),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        ),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: 'فرستادن',
                      onPressed: _busy ? null : () => _send(),
                      style: IconButton.styleFrom(backgroundColor: g.tint, foregroundColor: g.dark ? Colors.black : Colors.white),
                      icon: const Icon(Ph.arrowUp),
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  App.I.prefs.subscribed
                      ? ''
                      : 'سؤال‌های رایگان امروز: ${fa((freeDailyQuestions - App.I.prefs.questionsToday()).clamp(0, freeDailyQuestions))} از ${fa(freeDailyQuestions)}',
                  style: T.caption.copyWith(color: g.muted),
                ),
              ),
            ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  final DoctorMessage m;
  const _Bubble(this.m);

  @override
  Widget build(BuildContext context) {
    final g = G.of(context);
    final user = m.fromUser;
    return Align(
      alignment: user ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        padding: const EdgeInsets.all(12),
        decoration: ShapeDecoration(color: user ? g.tint : g.card, shape: RoundedSuperellipseBorder(side: user ? BorderSide.none : BorderSide(color: g.line), borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(20),
            topEnd: const Radius.circular(20),
            bottomStart: Radius.circular(user ? 6 : 20),
            bottomEnd: Radius.circular(user ? 20 : 6),
          ))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (m.imagePath != null) ...[
            ClipRSuperellipse(borderRadius: BorderRadius.circular(14), child: Image.file(File(m.imagePath!), height: 160, fit: BoxFit.cover)),
            const SizedBox(height: 8),
          ],
          SelectableText(m.text, style: T.callout.copyWith(color: user ? (g.dark ? Colors.black : Colors.white) : g.ink)),
        ]),
      ),
    );
  }
}
