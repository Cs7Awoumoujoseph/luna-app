import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

class SopkScreen extends StatefulWidget {
  const SopkScreen({super.key});
  @override
  State<SopkScreen> createState() => _SopkScreenState();
}

class _SopkScreenState extends State<SopkScreen> {
  String? manif;
  String date = today();
  int intensite = 3;
  final zones = TextEditingController();

  @override
  void dispose() {
    zones.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    await Repo.i.pull();
    Repo.i.touch();
  }

  String _nom(J o) {
    final m = o['manifestation'];
    if (m is Map) return '${m['nom']}';
    final f = Repo.i.manifestations.where((x) => '${x['id']}' == '$m').firstOrNull;
    return f == null ? 'Manifestation' : '${f['nom']}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final r = Repo.i;
        final p = context.pal;
        final suivi = r.sopk;
        return LunaPage(
          title: 'Suivi SOPK',
          back: true,
          onRefresh: () => r.sync(force: true),
          children: [
            if (suivi == null)
              LCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const CardTitle('Suivi spécialisé'),
                  const Muted('Réservé aux personnes dont le SOPK a déjà été diagnostiqué par un professionnel de santé. Vous pourrez noter l’évolution de vos manifestations (acné, pilosité, perte de cheveux…).'),
                  const SizedBox(height: 14),
                  LBtn('Activer le suivi', onTap: () async {
                    final ok = await confirmDialog(context,
                        title: 'Activer le suivi SOPK ?',
                        message: 'Ce suivi suppose un diagnostic de SOPK déjà posé par un professionnel de santé. En l’activant, vous confirmez ce diagnostic.',
                        confirmLabel: 'Je confirme');
                    if (ok && await act(() => Api.post('/sopk/'), 'Suivi SOPK activé')) _reload();
                  }),
                ]),
              )
            else ...[
              LCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CardTitle('Suivi ${suivi['actif'] == true ? 'actif' : 'en pause'}'),
                  Muted('Déclaré le ${fmt(suivi['dateDeclaration'] as String?)}'),
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (suivi['actif'] == true)
                      LBtn('Mettre en pause', kind: BtnKind.ghost, block: false, onTap: () async {
                        if (await act(() => Api.patch('/sopk/', {'actif': false}), 'Suivi mis en pause')) _reload();
                      })
                    else
                      LBtn('Réactiver', block: false, onTap: () async {
                        if (await act(() => Api.patch('/sopk/', {'actif': true}), 'Suivi réactivé')) _reload();
                      }),
                    LBtn('Supprimer le suivi', kind: BtnKind.link, block: false, onTap: () async {
                      final ok = await confirmDialog(context,
                          title: 'Supprimer le suivi SOPK ?',
                          message: 'Le suivi et toutes ses observations seront supprimés. Pour conserver l’historique, mettez plutôt le suivi en pause.',
                          confirmLabel: 'Supprimer',
                          danger: true);
                      if (ok && await act(() => Api.delete('/sopk/'), 'Suivi supprimé')) _reload();
                    }),
                  ]),
                ]),
              ),
              if (suivi['actif'] == true) ...[
                LCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const CardTitle('Nouvelle observation'),
                    LSelect('Manifestation', manif, [for (final m in r.manifestations) MapEntry('${m['id']}', '${m['nom']}')],
                        (v) => setState(() => manif = v), hint: 'Choisir…'),
                    const SizedBox(height: 14),
                    DateField('Date', date, (v) => setState(() => date = v ?? date), max: today()),
                    const SizedBox(height: 14),
                    FieldLabel('Intensité', Align(alignment: Alignment.centerLeft, child: Stars(value: intensite, size: 28, onPick: (n) => setState(() => intensite = n)))),
                    const SizedBox(height: 14),
                    LField('Zones concernées (facultatif)', zones, hint: 'visage, dos…'),
                    const SizedBox(height: 16),
                    LBtn('Enregistrer', onTap: () async {
                      if (manif == null) {
                        Toasts.err('Choisissez une manifestation.');
                        return;
                      }
                      final m = r.manifestations.firstWhere((x) => '${x['id']}' == manif);
                      if (await act(() => r.addObservation(m, date, intensite, zones.text.trim()), 'Observation enregistrée')) zones.clear();
                    }),
                  ]),
                ),
                const SectionTitle('Observations'),
                if (r.sopkObs.isEmpty) const Muted('Aucune observation.', center: true),
                for (final o in r.sopkObs)
                  ItemTile(
                    title: _nom(o),
                    subtitle: '${fmt(o['dateObservation'] as String?)}${(o['zonesConcernees'] ?? '').toString().isNotEmpty ? ' · ${o['zonesConcernees']}' : ''}',
                    chevron: false,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Stars(value: toNum(o['intensite']).toInt(), size: 16),
                      IconBtn(icon: 'x', size: 18, label: 'Supprimer', color: p.muted, onTap: () => act(() => r.removeObservation(o))),
                    ]),
                  ),
              ],
            ],
          ],
        );
      },
    );
  }
}
