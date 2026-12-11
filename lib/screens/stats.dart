import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String periode = '3M';
  Map<String, J?> d = {};
  bool loading = true;
  int seq = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final my = ++seq;
    setState(() => loading = true);
    Future<J?> safe(String k) async {
      try {
        return await Repo.i.stats(k, periode);
      } catch (_) {
        return null;
      }
    }

    final r = await Future.wait([safe('cycles'), safe('symptomes'), safe('humeurs'), safe('sopk')]);
    if (my != seq || !mounted) return;
    setState(() {
      d = {'cycles': r[0], 'symptomes': r[1], 'humeurs': r[2], 'sopk': r[3]};
      loading = false;
    });
  }

  Widget _card(String title, List<Widget> kids) => LCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [CardTitle(title), ...kids]),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final cy = d['cycles'];
    final cycles = ((cy?['cycles'] as List?) ?? []).cast<Map>();
    final sy = ((d['symptomes']?['symptomes'] as List?) ?? []).cast<Map>();
    final hu = ((d['humeurs']?['humeurs'] as List?) ?? []).cast<Map>();
    final so = d['sopk'];
    final sm = ((so?['manifestations'] as List?) ?? []).cast<Map>();
    final maxCycle = cycles.fold<num>(1, (a, c) => math.max(a, toNum(c['dureeCycle'])));
    final maxFreq = sy.fold<num>(1, (a, s) => math.max(a, toNum(s['frequence'])));

    Widget trackList(List<Map> l, String key) => Column(children: [
          for (var i = 0; i < l.length; i++)
            TrackRow(
              last: i == l.length - 1,
              left: Text.rich(TextSpan(children: [
                TextSpan(text: '${(l[i][key] as Map)['nom']}'),
                TextSpan(text: ' · ${l[i]['frequence']} jour(s), moy. ${numStr(l[i]['intensiteMoyenne'])}', style: sans(12.5, color: p.muted)),
              ]), style: sans(15, color: p.text)),
              right: SizedBox(
                width: 110,
                height: 30,
                child: CustomPaint(painter: _Spark(((l[i]['evolution'] as List?) ?? []).map((e) => toNum((e as Map)['intensite'])).toList(), p.primary)),
              ),
            ),
        ]);

    return LunaPage(
      title: 'Statistiques',
      back: true,
      children: [
        Seg(
          items: const [MapEntry('1M', '1 mois'), MapEntry('3M', '3 mois'), MapEntry('6M', '6 mois'), MapEntry('TOUT', 'Tout')],
          selected: periode,
          onSelect: (v) {
            setState(() => periode = v);
            load();
          },
        ),
        if (loading)
          const Loader()
        else ...[
          _card('Cycles', [
            if (cycles.isNotEmpty) ...[
              Row(children: [
                Expanded(child: _MiniStat(numStr(cy!['moyennes']['dureeCycle']), 'jours de cycle (moy.)')),
                const SizedBox(width: 12),
                Expanded(child: _MiniStat(numStr(cy['moyennes']['dureeRegles']), 'jours de règles (moy.)')),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                height: 130,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final c in cycles)
                    SizedBox(
                      width: 54,
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('${c['dureeCycle']}', style: sans(12, w: FontWeight.w700, color: p.primaryText)),
                        const SizedBox(height: 3),
                        Container(
                          width: 26,
                          height: math.max(6, toNum(c['dureeCycle']) / maxCycle * 80).toDouble(),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.primary2, p.primary]),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(fmtShort(c['dateDebut'] as String?), style: sans(10.5, color: p.muted)),
                      ]),
                    ),
                ]),
              ),
            ] else
              Muted('${cy?['message'] ?? 'Pas de données.'}'),
          ]),
          _card('Symptômes', [
            if (sy.isNotEmpty)
              for (final s in sy)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Flexible(
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: '${(s['symptome'] as Map)['nom']}'),
                          TextSpan(text: ' · ${s['frequence']} jour(s)', style: sans(12.5, color: p.muted)),
                        ]), style: sans(15, color: p.text)),
                      ),
                      Stars(value: toNum(s['intensiteMoyenne']).round(), size: 14),
                    ]),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(children: [
                        Container(height: 7, color: p.primarySoft),
                        FractionallySizedBox(
                          widthFactor: (toNum(s['frequence']) / maxFreq).toDouble().clamp(0.02, 1.0),
                          child: Container(height: 7, decoration: BoxDecoration(gradient: primaryGradient(p))),
                        ),
                      ]),
                    ),
                  ]),
                )
            else
              Muted('${d['symptomes']?['message'] ?? 'Pas de données.'}'),
          ]),
          _card('Humeurs', [
            if (hu.isNotEmpty) trackList(hu, 'humeur') else Muted('${d['humeurs']?['message'] ?? 'Pas de données.'}'),
          ]),
          if (so != null)
            _card('Manifestations SOPK', [
              if (sm.isNotEmpty) trackList(sm, 'manifestation') else Muted('${so['message'] ?? 'Pas de données.'}'),
            ]),
        ],
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String v, l;
  const _MiniStat(this.v, this.l);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Text(v, style: display(34, color: p.primaryText, h: 1.1)),
        Muted(l, center: true, size: 12.5),
      ]),
    );
  }
}

class _Spark extends CustomPainter {
  final List<num> v;
  final Color c;
  _Spark(this.v, this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (v.length < 2) {
      canvas.drawCircle(Offset(s.width / 2, s.height / 2), 3, Paint()..color = c);
      return;
    }
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = i / (v.length - 1) * s.width;
      final y = s.height - ((v[i] - 1) / 4) * (s.height - 6) - 3;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _Spark old) => old.v != v || old.c != c;
}
