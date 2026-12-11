import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/repo.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';
import 'cycles.dart';
import 'learn.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final r = Repo.i;
        final p = context.pal;
        final dash = r.dashboard();
        final pred = (dash['prediction'] as Map?) ?? {};
        final prenom = (r.profil?['prenom'] ?? '').toString();
        final complete = pred['predictionPossible'] == true && pred['type'] == 'COMPLETE';
        final shell = Shell.of(context);
        final der = dash['derniereMenstruation'] as Map?;
        final moy = dash['moyennes'] as Map?;
        final hum = ((dash['dernieresHumeurs'] as List?) ?? []).cast<Map>();
        final sym = ((dash['derniersSymptomes'] as List?) ?? []).cast<Map>();

        String tag = 'Cycle', big = '—', text = (pred['message'] ?? 'Enregistrez vos règles pour obtenir une première estimation.').toString();
        if (complete) {
          final start = pred['dateDebutEstimee'] as String;
          final d = diffDays(today(), start);
          final late = (pred['enRetardDeJours'] as num?)?.toInt() ?? 0;
          tag = 'Prochaines règles';
          if (late > 0) {
            big = '+$late j';
            text = 'Vos règles ont $late jour${late > 1 ? 's' : ''} de retard sur l’estimation (${fmt(start, 'd MMMM')}).';
          } else if (d == 0) {
            big = 'Aujourd’hui';
            text = 'Vos règles sont estimées pour aujourd’hui.';
          } else {
            big = '$d j';
            text = 'Estimées vers le ${fmt(start, 'd MMMM')}, jusqu’au ${fmt(pred['finReglesEstimee'] as String?, 'd MMMM')}.';
          }
        } else if (pred['predictionPossible'] == true) {
          tag = 'Estimation partielle';
          big = '${pred['dureeReglesEstimee'] ?? 5} j';
          text = (pred['messageExplicatif'] ?? '').toString();
        }

        return LunaPage(
          title: prenom.isEmpty ? 'Bonjour' : 'Bonjour, $prenom',
          onRefresh: () => r.sync(force: true),
          children: [
            _Hero(tag: tag, big: big, text: text, note: complete ? (pred['messageExplicatif'] ?? '').toString() : ''),
            LBtn('Mes règles ont commencé', onTap: () => shell.goTab(4, push: const CyclesScreen(openAdd: true))),
            LBtn('Saisir ma journée', kind: BtnKind.ghost, onTap: () => shell.goTab(2)),
            if (moy != null)
              Row(children: [
                Expanded(child: _Stat(numStr(moy['dureeCycle']), 'jours de cycle (moy.)')),
                const SizedBox(width: 12),
                Expanded(child: _Stat(numStr(moy['dureeRegles']), 'jours de règles (moy.)')),
              ]),
            if (der != null)
              LCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const CardTitle('Dernières règles'),
                  Text('Du ${fmt(der['dateDebut'] as String?)} au ${fmt(der['finRegles'] as String?)}',
                      style: sans(15, w: FontWeight.w600, color: p.text)),
                  const SizedBox(height: 2),
                  Muted('${der['dureeRegles']} jours'),
                ]),
              ),
            if (hum.isNotEmpty || sym.isNotEmpty)
              LCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const CardTitle('Vos dernières saisies'),
                  for (final e in hum.take(3))
                    _Recent((e['humeur'] as Map?)?['nom'] ?? '', e['dateObservation'] as String, toNum(e['intensite']).toInt()),
                  for (final e in sym.take(3))
                    _Recent((e['symptome'] as Map?)?['nom'] ?? '', e['dateObservation'] as String, toNum(e['intensite']).toInt()),
                ]),
              ),
            ItemTile(
                icon: 'chat',
                title: 'Poser une question',
                subtitle: 'L’assistante répond à vos questions',
                onTap: () => shell.goTab(3)),
            ItemTile(
                icon: 'book',
                title: 'Apprendre',
                subtitle: 'Articles sur le cycle et le SOPK',
                onTap: () => shell.goTab(4, push: const LearnScreen())),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      child: Column(children: [
        Text(value, style: display(40, color: p.primaryText, h: 1.1)),
        const SizedBox(height: 4),
        Muted(label, center: true, size: 13),
      ]),
    );
  }
}

class _Recent extends StatelessWidget {
  final String name, date;
  final int note;
  const _Recent(this.name, this.date, this.note);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: sans(14.5, w: FontWeight.w600, color: p.text)),
            Muted(fmt(date, 'd MMM'), size: 12.5),
          ]),
        ),
        Stars(value: note, size: 15),
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  final String tag, big, text, note;
  const _Hero({required this.tag, required this.big, required this.text, required this.note});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment(-.6, -1),
          end: Alignment(.7, 1),
          colors: [Color(0xFFE58AA0), Color(0xFFC9507F), Color(0xFF9A2C5E)],
          stops: [0, .55, 1],
        ),
        boxShadow: [BoxShadow(color: context.pal.glow, blurRadius: 50, spreadRadius: -16, offset: const Offset(0, 24))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: CustomPaint(
          painter: _HeroPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(51),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withAlpha(71)),
                ),
                child: Text(tag, style: sans(12.5, w: FontWeight.w600, color: Colors.white)),
              ),
              const SizedBox(height: 14),
              Text(big, style: display(58, w: FontWeight.w300, italic: true, color: Colors.white, h: 1)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 270),
                child: Text(text, style: sans(15.5, color: Colors.white, h: 1.45)),
              ),
              if (note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(note, style: sans(12.5, color: Colors.white.withAlpha(215), h: 1.4)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width - 55, 61);
    canvas.drawCircle(c, 203, Paint()..color = Colors.white.withAlpha(9));
    canvas.drawCircle(c, 161, Paint()..color = Colors.white.withAlpha(15));
    final line = Paint()..style = PaintingStyle.stroke..strokeWidth = 1;
    canvas.drawCircle(c, 161.5, line..color = Colors.white.withAlpha(56));
    canvas.drawCircle(c, 125, line..color = Colors.white.withAlpha(87));
    // lune
    final m = Offset(s.width - 65, 63);
    canvas.drawCircle(m, 40, Paint()..color = Colors.white.withAlpha(60)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    final moon = Path()..addOval(Rect.fromCircle(center: m, radius: 29));
    final cut = Path()..addOval(Rect.fromCircle(center: m.translate(11, -8), radius: 25));
    canvas.drawPath(Path.combine(PathOperation.difference, moon, cut), Paint()..color = const Color(0xFFFFF0F5));
    canvas.drawCircle(m.translate(14, -22), math.max(2, 2.5), Paint()..color = Colors.white.withAlpha(220));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
