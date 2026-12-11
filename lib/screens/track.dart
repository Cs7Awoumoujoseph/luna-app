import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/repo.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});
  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  String date = today();

  static const abondances = [
    ['PEU_ABONDANTE', 'Léger'],
    ['MODEREE', 'Modéré'],
    ['TRES_ABONDANTE', 'Abondant'],
  ];

  @override
  void initState() {
    super.initState();
    AppBus.trackDate.addListener(_fromBus);
    _fromBus();
  }

  @override
  void dispose() {
    AppBus.trackDate.removeListener(_fromBus);
    super.dispose();
  }

  void _fromBus() {
    final d = AppBus.trackDate.value;
    if (d != null) {
      AppBus.trackDate.value = null;
      setState(() => date = d);
    }
  }

  void _shift(int n) {
    final d = addDays(date, n);
    if (d.compareTo(today()) <= 0) setState(() => date = d);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final r = Repo.i;
        final p = context.pal;
        final isToday = date == today();
        J? cur;
        for (final m in r.menstruations) {
          if ((m['dateDebut'] as String).compareTo(date) <= 0) {
            cur = m;
            break;
          }
        }
        final inPeriod = cur != null && date.compareTo((cur['finRegles'] ?? cur['dateDebut']) as String) <= 0;
        final flux = inPeriod ? r.fluxOf(cur!).where((f) => f['dateObservation'] == date).firstOrNull : null;

        int noteOf(List<J> list, String kind, dynamic id) {
          final e = list.where((e) => '${(e[kind] as Map)['id']}' == '$id' && e['dateObservation'] == date).firstOrNull;
          return e == null ? 0 : toNum(e['intensite']).toInt();
        }

        Widget block(String title, String kind, List<J> catalogue, List<J> enr, String empty) {
          return LCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardTitle(title),
              if (catalogue.isEmpty) Muted(empty),
              for (var i = 0; i < catalogue.length; i++)
                Builder(builder: (context) {
                  final c = catalogue[i];
                  final n = noteOf(enr, kind, c['id']);
                  return TrackRow(
                    last: i == catalogue.length - 1,
                    left: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c['nom']}', style: sans(15, w: FontWeight.w600, color: n > 0 ? p.primaryText : p.text)),
                      if ((c['description'] ?? '').toString().isNotEmpty) Muted('${c['description']}', size: 12.5),
                    ]),
                    right: Stars(value: n, size: 25, onPick: (v) => act(() => r.setIntensity(kind, c, date, v))),
                  );
                }),
            ]),
          );
        }

        return LunaPage(
          title: 'Saisie du jour',
          onRefresh: () => r.sync(force: true),
          children: [
            Row(children: [
              IconBtn(icon: 'prev', label: 'Jour précédent', onTap: () => _shift(-1)),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                        context: context,
                        locale: const Locale('fr'),
                        initialDate: parseD(date),
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now());
                    if (d != null) setState(() => date = iso(d));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: p.field,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.lineStrong),
                    ),
                    child: Center(child: Text(fmt(date, 'd MMMM y'), style: sans(15, w: FontWeight.w700, color: p.text))),
                  ),
                ),
              ),
              IconBtn(icon: 'next', label: 'Jour suivant', onTap: isToday ? null : () => _shift(1)),
            ]),
            Muted(isToday ? 'Aujourd’hui · ${fmtDay(date)}' : fmtDay(date), center: true, size: 13.5),
            if (inPeriod)
              LCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const CardTitle('Flux menstruel'),
                  const Muted('Ces règles ont commencé le jour de leur début : indiquez l’abondance du flux pour cette journée.'),
                  const SizedBox(height: 10),
                  ChipsRow(
                    items: [for (final a in abondances) MapEntry(a[0], a[1])],
                    selected: flux?['abondance'] as String?,
                    onSelect: (v) => act(() => r.setFlux('${cur!['id']}', date, v)),
                  ),
                ]),
              ),
            block('Humeur', 'humeur', r.humeurs, r.enrH, 'Aucune humeur disponible. Connectez-vous une première fois pour charger la liste.'),
            block('Symptômes', 'symptome', r.symptomes, r.enrS, 'Aucun symptôme disponible. Connectez-vous une première fois pour charger la liste.'),
            const Muted('Touchez une étoile pour noter l’intensité (1 à 5). Touchez la même étoile pour retirer la note.', center: true, size: 13),
          ],
        );
      },
    );
  }
}
