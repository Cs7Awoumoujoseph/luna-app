import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/session.dart';
import '../ui/widgets.dart';
import 'auth.dart';

const _slides = [
  ['cycle', 'Suivez chaque cycle, sans effort', 'Notez le début de vos règles en un geste, puis retrouvez tout votre historique dans un calendrier clair.'],
  ['prediction', 'Anticipez vos prochaines règles', 'Luna estime la date de vos prochaines règles à partir de vos cycles passés, et s’affine avec le temps. Une estimation, qui peut varier.'],
  ['humeur', 'Écoutez votre corps', 'Enregistrez votre humeur et vos symptômes jour après jour, et repérez ce qui revient d’un cycle à l’autre.'],
  ['assistant', 'Une assistante à votre écoute', 'Posez vos questions sur le cycle ou le SOPK, à toute heure. Des informations générales, sans diagnostic.'],
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final pc = PageController();
  late final AnimationController spin = AnimationController(vsync: this, duration: const Duration(seconds: 44))..repeat();
  int cur = 0;

  @override
  void dispose() {
    pc.dispose();
    spin.dispose();
    super.dispose();
  }

  void go(int i) => pc.animateToPage(i.clamp(0, _slides.length - 1),
      duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);

  void finish(bool register) {
    Session.i.setOnboarded();
    if (register) {
      Toasts.navKey.currentState?.push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final last = cur == _slides.length - 1;
    final h = MediaQuery.of(context).size.height;
    final visH = (h * .47).clamp(300.0, 410.0);
    return Scaffold(
      backgroundColor: p.bg,
      body: Backdrop(
        child: Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 1300),
            curve: Curves.easeOutCubic,
            right: -180 + cur * 46.0,
            top: -140 + cur * 70.0,
            child: _Blob(460, p.orb1),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 1300),
            curve: Curves.easeOutCubic,
            left: -190 - cur * 40.0,
            bottom: h * .10 + cur * 50.0,
            child: _Blob(420, p.orb2),
          ),
          SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 14, 0),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const LunaLogo(width: 112),
                  if (!last) LBtn('Passer', kind: BtnKind.link, block: false, onTap: () => finish(true)) else const SizedBox(height: 40),
                ]),
              ),
              Expanded(
                child: PageView.builder(
                  controller: pc,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => cur = i),
                  itemBuilder: (c, i) => _Slide(
                    id: _slides[i][0],
                    title: _slides[i][1],
                    text: _slides[i][2],
                    active: i == cur,
                    visH: visH,
                    spin: spin,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < _slides.length; i++)
                      GestureDetector(
                        onTap: () => go(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          width: i == cur ? 30 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            gradient: i == cur ? primaryGradient(p) : null,
                            color: i == cur ? null : p.lineStrong,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: last
                        ? Column(children: [
                            LBtn('Créer mon compte', onTap: () => finish(true)),
                            const SizedBox(height: 10),
                            LBtn('J’ai déjà un compte', kind: BtnKind.ghost, onTap: () => finish(false)),
                          ])
                        : LBtn('Continuer', trailingIcon: 'next', onTap: () => go(cur + 1)),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob(this.size, this.color);
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withAlpha(0)], stops: const [0, .68]),
          ),
        ),
      );
}

class _Slide extends StatelessWidget {
  final String id, title, text;
  final bool active;
  final double visH;
  final Animation<double> spin;
  const _Slide({required this.id, required this.title, required this.text, required this.active, required this.visH, required this.spin});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final w = math.min(340.0, MediaQuery.of(context).size.width - 52);
    Widget visual;
    switch (id) {
      case 'cycle':
        visual = const _CycleVisual();
        break;
      case 'prediction':
        visual = _PredVisual(active: active);
        break;
      case 'humeur':
        visual = const _MoodVisual();
        break;
      default:
        visual = const _ChatVisual();
    }
    final chips = <String, List<Widget>>{
      'cycle': <Widget>[],
      'prediction': [
        _Chip('17 décembre', icon: 'calendar', top: visH * .07, right: -6),
        _Chip('Cycle moyen : 28 j', bottom: visH * .06, left: -6),
      ],
      'humeur': [
        _Chip('Énergique', top: visH * .07, right: -6),
        _Chip('Apaisée', bottom: visH * .06, left: -6),
      ],
      'assistant': [_Chip('Informations générales, sans diagnostic', bottom: visH * .06, left: -6)],
    }[id]!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(
            width: w,
            height: visH,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: spin,
                  builder: (c, _) => CustomPaint(painter: _HaloPainter(p, spin.value)),
                ),
              ),
              Positioned.fill(
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _Appear(active: active, child: visual))),
              ),
              ...chips,
            ]),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(children: [
              Text(title, textAlign: TextAlign.center, style: display(31, h: 1.1, color: p.text)),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: sans(15.5, color: p.muted, h: 1.5)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Appear extends StatefulWidget {
  final bool active;
  final Widget child;
  const _Appear({required this.active, required this.child});
  @override
  State<_Appear> createState() => _AppearState();
}

class _AppearState extends State<_Appear> {
  bool shown = false;
  @override
  void initState() {
    super.initState();
    if (widget.active) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => shown = true) : null);
  }

  @override
  void didUpdateWidget(covariant _Appear old) {
    super.didUpdateWidget(old);
    if (widget.active && !shown) setState(() => shown = true);
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 800),
        opacity: shown ? 1 : 0,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          offset: shown ? Offset.zero : const Offset(0, .08),
          child: widget.child,
        ),
      );
}

class _Chip extends StatelessWidget {
  final String text;
  final String? icon;
  final double? top, bottom, left, right;
  const _Chip(this.text, {this.icon, this.top, this.bottom, this.left, this.right});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.line),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(p.isDark ? 120 : 40), blurRadius: 40, spreadRadius: -14, offset: const Offset(0, 22))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[LIcon(icon!, size: 15, color: p.primaryText), const SizedBox(width: 7)],
          Text(text, style: sans(13, w: FontWeight.w600, color: p.text)),
        ]),
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  final Pal p;
  final double t;
  _HaloPainter(this.p, this.t);

  void _dashed(Canvas c, Offset ctr, double r, Paint paint, double rot) {
    final path = Path()..addOval(Rect.fromCircle(center: ctr, radius: r));
    for (final m in path.computeMetrics()) {
      var d = (rot % 1) * 12;
      while (d < m.length) {
        c.drawPath(m.extractPath(d, math.min(d + 4, m.length)), paint);
        d += 8;
      }
    }
  }

  @override
  void paint(Canvas canvas, Size s) {
    final ctr = s.center(Offset.zero);
    final w = s.width;
    final ringColor = p.isDark ? const Color.fromRGBO(242, 160, 189, .22) : const Color.fromRGBO(181, 58, 105, .2);
    final shader = ui.Gradient.radial(ctr, w * .56, [p.primarySoft, p.primarySoft.withAlpha(0)], [0, .66]);
    canvas.drawCircle(ctr, w * .56, Paint()..shader = shader);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ringColor;
    canvas.drawCircle(ctr, w * .35, ring..color = ringColor.withAlpha(170));
    canvas.drawCircle(ctr, w * .46, ring..color = ringColor);
    _dashed(canvas, ctr, w * .59, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = ringColor.withAlpha(120), t * 6);
    // petite lune en orbite
    final a = t * 2 * math.pi - math.pi / 2;
    final pos = ctr + Offset(math.cos(a), math.sin(a)) * (w * .46);
    canvas.drawCircle(pos, 11, Paint()..color = const Color.fromRGBO(255, 190, 210, .8)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawCircle(pos, 7, Paint()..shader = ui.Gradient.radial(pos.translate(-2, -2), 9, [Colors.white, const Color(0xFFFFDFE8)]));
  }

  @override
  bool shouldRepaint(covariant _HaloPainter old) => old.t != t || old.p != p;
}

class _MiniCard extends StatelessWidget {
  final Widget child;
  final double width;
  const _MiniCard({required this.child, this.width = 292});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: width,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: p.line),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(p.isDark ? 150 : 60), blurRadius: 60, spreadRadius: -18, offset: const Offset(0, 24))],
      ),
      child: child,
    );
  }
}

// ---- 1. Calendrier (décembre 2026 commence un mardi)
class _CycleVisual extends StatelessWidget {
  const _CycleVisual();
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final cells = <int?>[null, ...List.generate(31, (i) => i + 1)];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    Widget cell(int? n) {
      if (n == null) return const SizedBox();
      final real = n >= 9 && n <= 13, est = n >= 27, today = n == 16;
      return Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: real ? primaryGradient(p) : null,
          color: est ? p.primarySoft : null,
          border: est ? Border.all(color: p.primary2, width: 1.3) : null,
          boxShadow: today
              ? [BoxShadow(color: p.primaryText, spreadRadius: 3), BoxShadow(color: p.card, spreadRadius: 1.5)]
              : null,
        ),
        child: Center(
          child: Text('$n',
              style: sans(11.5,
                  w: real || today ? FontWeight.w700 : FontWeight.w400,
                  color: real ? Colors.white : (est ? p.primaryText : p.text))),
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      _MiniCard(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Décembre', style: display(20, italic: true, color: p.text)),
              Text('2026', style: sans(13, color: p.muted)),
            ]),
          ),
          Row(children: [
            for (final d in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
              Expanded(child: Center(child: Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(d, style: sans(10.5, w: FontWeight.w600, color: p.muted))))),
          ]),
          for (var r = 0; r < cells.length / 7; r++)
            Row(children: [for (var c = 0; c < 7; c++) Expanded(child: AspectRatio(aspectRatio: 1, child: cell(cells[r * 7 + c])))]),
        ]),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        decoration: BoxDecoration(
          gradient: primaryGradient(p),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [BoxShadow(color: p.glow, blurRadius: 22, spreadRadius: -10, offset: const Offset(0, 12))],
        ),
        child: Text('Mes règles ont commencé', style: sans(13.5, w: FontWeight.w700, color: Colors.white)),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(color: p.okBg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          LIcon('check', size: 15, color: p.ok),
          const SizedBox(width: 7),
          Text('Cycle enregistré', style: sans(13, w: FontWeight.w700, color: p.ok)),
        ]),
      ),
    ]);
  }
}

// ---- 2. Prédiction (anneau + compte à rebours)
class _PredVisual extends StatefulWidget {
  final bool active;
  const _PredVisual({required this.active});
  @override
  State<_PredVisual> createState() => _PredVisualState();
}

class _PredVisualState extends State<_PredVisual> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1850));
  bool started = false;
  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    started = true;
    c.forward();
  }

  @override
  void didUpdateWidget(covariant _PredVisual old) {
    super.didUpdateWidget(old);
    if (widget.active && !started) _start();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(
      width: 258,
      height: 258,
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          shape: BoxShape.circle,
          border: Border.all(color: p.line),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(p.isDark ? 150 : 60), blurRadius: 60, spreadRadius: -18, offset: const Offset(0, 24))],
        ),
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) {
            final k = ((c.value * 1850 - 350) / 1500).clamp(0.0, 1.0);
            final e = 1 - math.pow(1 - k, 3).toDouble();
            final jours = (28 - 19 * e).round();
            return CustomPaint(
              painter: _RingPainter(p, (28 - jours) / 28),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Prochaines règles', style: sans(12.5, w: FontWeight.w500, color: p.muted)),
                  Text('Dans $jours j', style: display(44, w: FontWeight.w300, italic: true, color: p.primaryText, h: 1.05)),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Pal p;
  final double frac;
  _RingPainter(this.p, this.frac);
  @override
  void paint(Canvas canvas, Size s) {
    final k = (s.width - 32) / 200;
    canvas.save();
    canvas.translate(16, 16);
    canvas.scale(k);
    const ctr = Offset(100, 100);
    const r = 82.0;
    canvas.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 14..color = p.primarySoft);
    final rect = Rect.fromCircle(center: ctr, radius: r);
    final sweep = 2 * math.pi * frac;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [p.primary2, p.primary], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(const Rect.fromLTWH(0, 0, 200, 200)),
    );
    final a = -math.pi / 2 + sweep;
    final pos = ctr + Offset(math.cos(a), math.sin(a)) * r;
    canvas.drawCircle(pos, 9, Paint()..color = const Color.fromRGBO(181, 58, 105, .3)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawCircle(pos, 9, Paint()..color = p.card);
    canvas.drawCircle(pos, 9, Paint()..style = PaintingStyle.stroke..strokeWidth = 3.5..color = p.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.frac != frac || old.p != p;
}

// ---- 3. Humeurs et symptômes
class _MoodVisual extends StatelessWidget {
  const _MoodVisual();
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const notes = [['Sereine', 4], ['Fatigue', 2], ['Crampes', 3]];
    return _MiniCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final r in notes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(r[0] as String, style: sans(15, w: FontWeight.w600, color: p.text)),
              Stars(value: r[1] as int, size: 19),
            ]),
          ),
        const SizedBox(height: 8),
        Text('Votre tendance', style: sans(12, color: p.muted)),
        const SizedBox(height: 4),
        SizedBox(height: 56, width: double.infinity, child: CustomPaint(painter: _TrendPainter(p))),
      ]),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final Pal p;
  _TrendPainter(this.p);
  @override
  void paint(Canvas canvas, Size s) {
    final sx = s.width / 220, sy = s.height / 56;
    Offset o(double x, double y) => Offset(x * sx, y * sy);
    final line = Path()
      ..moveTo(o(0, 40).dx, o(0, 40).dy)
      ..cubicTo(o(25, 34).dx, o(25, 34).dy, o(35, 12).dx, o(35, 12).dy, o(62, 18).dx, o(62, 18).dy)
      ..cubicTo(o(89, 24).dx, o(89, 24).dy, o(100, 46).dx, o(100, 46).dy, o(128, 30).dx, o(128, 30).dy)
      ..cubicTo(o(156, 14).dx, o(156, 14).dy, o(178, 6).dx, o(178, 6).dy, o(220, 14).dx, o(220, 14).dy);
    final fill = Path.from(line)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [alpha(p.primary2, .35), alpha(p.primary2, 0)])
              .createShader(Offset.zero & s));
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round..color = p.primary);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) => old.p != p;
}

// ---- 4. Assistant
class _ChatVisual extends StatelessWidget {
  const _ChatVisual();
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget bubble(Widget child, {required bool me}) => Align(
          alignment: me ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 230),
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              gradient: me ? primaryGradient(p) : null,
              color: me ? null : p.card,
              border: me ? null : Border.all(color: p.line),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(me ? 20 : 6),
                bottomRight: Radius.circular(me ? 6 : 20),
              ),
            ),
            child: child,
          ),
        );
    return _MiniCard(
      child: Column(children: [
        bubble(Text('Mon cycle est irrégulier, est-ce normal ?', style: sans(13, color: Colors.white)), me: true),
        bubble(Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(width: 7, height: 7, margin: const EdgeInsets.symmetric(horizontal: 2.5), decoration: BoxDecoration(shape: BoxShape.circle, color: alpha(p.primary2, .6 + i * .15))),
        ]), me: false),
        bubble(Text('Des variations sont fréquentes. Stress, sommeil et alimentation peuvent les influencer. Voici comment y voir plus clair.', style: sans(13, color: p.text, h: 1.4)), me: false),
      ]),
    );
  }
}
