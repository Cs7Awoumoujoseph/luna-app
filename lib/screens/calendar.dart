import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/repo.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  String mois = monthKey(DateTime.now());

  bool _in(String d, String a, String b) => d.compareTo(a) >= 0 && d.compareTo(b) <= 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final p = context.pal;
        final r = Repo.i;
        final pred = (r.dashboard()['prediction'] as Map?) ?? {};
        final estDebut = pred['predictionPossible'] == true && pred['type'] == 'COMPLETE' ? pred['dateDebutEstimee'] as String? : null;
        final estFin = pred['finReglesEstimee'] as String?;
        final reelles = r.menstruations.map((m) => [m['dateDebut'] as String, (m['finRegles'] ?? m['dateDebut']) as String]).toList();

        final parts = mois.split('-').map(int.parse).toList();
        final first = DateTime(parts[0], parts[1], 1);
        final nb = DateTime(parts[0], parts[1] + 1, 0).day;
        final offset = (first.weekday + 6) % 7; // lundi = 0
        final cells = <int?>[...List<int?>.filled(offset, null), ...List.generate(nb, (i) => i + 1)];
        while (cells.length % 7 != 0) {
          cells.add(null);
        }
        final td = today();

        Widget cell(int? n) {
          if (n == null) return const SizedBox();
          final d = '$mois-${n.toString().padLeft(2, '0')}';
          final real = reelles.any((e) => _in(d, e[0], e[1]));
          final est = !real && estDebut != null && estFin != null && _in(d, estDebut, estFin);
          final isToday = d == td;
          return GestureDetector(
            onTap: () => _openDay(context, d),
            child: Container(
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: real ? primaryGradient(p) : null,
                color: est ? p.primarySoft : null,
                border: est ? Border.all(color: p.primary2, width: 1.5) : null,
                boxShadow: [
                  if (real) BoxShadow(color: p.glow, blurRadius: 12, spreadRadius: -4, offset: const Offset(0, 5)),
                  if (isToday) BoxShadow(color: p.primaryText, spreadRadius: 3.5),
                  if (isToday) BoxShadow(color: p.card, spreadRadius: 1.5),
                ].reversed.toList(),
              ),
              child: Center(
                child: Text('$n',
                    style: sans(15,
                        w: real || isToday ? FontWeight.w700 : FontWeight.w500,
                        color: real ? Colors.white : (est ? p.primaryText : p.text))),
              ),
            ),
          );
        }

        return LunaPage(
          title: 'Calendrier',
          onRefresh: () => r.sync(force: true),
          children: [
            LCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  IconBtn(icon: 'prev', label: 'Mois précédent', onTap: () => setState(() => mois = shiftMonth(mois, -1))),
                  Text(monthLabel(mois), style: display(22, italic: true, color: p.text)),
                  IconBtn(icon: 'next', label: 'Mois suivant', onTap: () => setState(() => mois = shiftMonth(mois, 1))),
                ]),
                const SizedBox(height: 6),
                Row(children: [
                  for (final d in ['L', 'M', 'M', 'J', 'V', 'S', 'D'])
                    Expanded(child: Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(d, style: sans(12, w: FontWeight.w600, color: p.muted))))),
                ]),
                for (var i = 0; i < cells.length / 7; i++)
                  Row(children: [for (var c = 0; c < 7; c++) Expanded(child: AspectRatio(aspectRatio: 1, child: cell(cells[i * 7 + c])))]),
              ]),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _Legend(true, 'Règles'),
              const SizedBox(width: 22),
              _Legend(false, 'Estimation'),
            ]),
            const Muted('Touchez un jour pour saisir ou consulter cette journée.', center: true, size: 13),
          ],
        );
      },
    );
  }

  void _openDay(BuildContext context, String d) {
    final shell = Shell.of(context);
    final can = d.compareTo(today()) <= 0;
    showSheet(context, fmtDay(d), (ctx) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Muted(can ? 'Souhaitez-vous saisir vos symptômes, humeurs ou flux pour ce jour ?' : 'Cette date est dans le futur : la saisie n’est pas encore possible.'),
        const SizedBox(height: 16),
        if (can)
          LBtn('Saisir cette journée', onTap: () {
            Navigator.of(ctx).pop();
            AppBus.trackDate.value = d;
            shell.goTab(2);
          }),
      ]);
    });
  }
}

class _Legend extends StatelessWidget {
  final bool real;
  final String label;
  const _Legend(this.real, this.label);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: real ? primaryGradient(p) : null,
          color: real ? null : p.primarySoft,
          border: real ? null : Border.all(color: p.primary2, width: 1.5),
        ),
      ),
      const SizedBox(width: 8),
      Muted(label, size: 13.5),
    ]);
  }
}
