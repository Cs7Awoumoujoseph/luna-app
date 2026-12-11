import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

class CyclesScreen extends StatefulWidget {
  final bool openAdd;
  const CyclesScreen({super.key, this.openAdd = false});
  @override
  State<CyclesScreen> createState() => _CyclesScreenState();
}

class _CyclesScreenState extends State<CyclesScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openAdd) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _add() : null);
  }

  void _add() => showSheet(context, 'Enregistrer des règles', (_) => const _MenForm());

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final items = Repo.i.menstruations;
        return LunaPage(
          title: 'Historique des cycles',
          back: true,
          onRefresh: () => Repo.i.sync(force: true),
          children: [
            LBtn('Enregistrer des règles', onTap: _add),
            if (items.isEmpty) const Muted('Aucune menstruation enregistrée.', center: true),
            for (final m in items)
              ItemTile(
                title: '${fmtShort(m['dateDebut'] as String?)} → ${fmtShort(m['finRegles'] as String?)}',
                subtitle:
                    '${m['dureeRegles']} jours de règles · ${m['dateFin'] != null ? 'cycle jusqu’au ${fmtShort(m['dateFin'] as String?)}' : 'cycle en cours'}',
                trailing: '${m['id']}'.startsWith('local-')
                    ? Padding(padding: const EdgeInsets.only(right: 6), child: LIcon('clock', size: 18, color: context.pal.muted))
                    : null,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CycleDetailScreen(id: '${m['id']}'))),
              ),
          ],
        );
      },
    );
  }
}

/// Formulaire d'ajout ou de modification de règles (feuille du bas).
class _MenForm extends StatefulWidget {
  final String? id;
  final String? dateDebut;
  final int? duree;
  const _MenForm({this.id, this.dateDebut, this.duree});
  @override
  State<_MenForm> createState() => _MenFormState();
}

class _MenFormState extends State<_MenForm> {
  late String date = widget.dateDebut ?? today();
  late final TextEditingController duree = TextEditingController(
      text: '${widget.duree ?? (Repo.i.profil?['dureeReglesHabituelle'] ?? 5)}');
  String error = '';
  bool saving = false;

  Future<void> save() async {
    setState(() {
      error = '';
      saving = true;
    });
    try {
      final d = int.tryParse(duree.text.trim()) ?? 0;
      final synced = widget.id == null
          ? await Repo.i.addMenstruation(date, d)
          : await Repo.i.updateMenstruation(widget.id!, date, d);
      if (mounted) Navigator.of(context).pop();
      Toasts.ok(synced
          ? (widget.id == null ? 'Règles enregistrées, prédiction mise à jour' : 'Règles modifiées')
          : 'Enregistré sur ce téléphone · envoi au retour du réseau');
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DateField('Premier jour des règles', date, (v) => setState(() => date = v ?? date), max: today()),
      const SizedBox(height: 14),
      LField('Nombre de jours de règles', duree, keyboard: TextInputType.number),
      if (error.isNotEmpty) ...[const SizedBox(height: 14), ErrorBox(error)],
      const SizedBox(height: 16),
      LBtn('Enregistrer', busy: saving, onTap: save),
    ]);
  }
}

class CycleDetailScreen extends StatefulWidget {
  final String id;
  const CycleDetailScreen({super.key, required this.id});
  @override
  State<CycleDetailScreen> createState() => _CycleDetailScreenState();
}

class _CycleDetailScreenState extends State<CycleDetailScreen> {
  static const labels = {'PEU_ABONDANTE': 'Léger', 'MODEREE': 'Modéré', 'TRES_ABONDANTE': 'Abondant'};

  @override
  void initState() {
    super.initState();
    final m = Repo.i.menById(widget.id);
    if (m != null && m['flux'] == null && !widget.id.startsWith('local-')) {
      Api.get('/menstruations/${widget.id}/').then((d) {
        if (d is Map) {
          m['flux'] = d['flux'] ?? [];
          Repo.i.touch();
        }
      }).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final m = Repo.i.menById(widget.id);
        if (m == null) return const LunaPage(title: 'Détail du cycle', back: true, children: [Muted('Ces règles n’existent plus.', center: true)]);
        final flux = m['flux'] == null ? null : Repo.i.fluxOf(m);
        final sorted = flux == null ? <J>[] : (List<J>.from(flux)..sort((a, b) => (a['dateObservation'] as String).compareTo(b['dateObservation'] as String)));
        return LunaPage(title: 'Détail du cycle', back: true, children: [
          LCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardTitle('Règles du ${fmt(m['dateDebut'] as String?)}'),
              Text('${m['dureeRegles']} jours, jusqu’au ${fmt(m['finRegles'] as String?)}.', style: sans(15, color: p.text)),
              const SizedBox(height: 4),
              Muted(m['dateFin'] != null ? 'Le cycle s’est terminé le ${fmt(m['dateFin'] as String?)}.' : 'Cycle en cours.'),
            ]),
          ),
          LCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardTitle('Flux enregistré'),
              if (flux == null)
                const Muted('Flux non disponible hors ligne pour ces règles.')
              else if (sorted.isEmpty)
                const Muted('Aucun flux saisi. Utilisez l’onglet Saisie pour noter l’abondance de chaque jour.'),
              for (var i = 0; i < sorted.length; i++)
                TrackRow(
                  last: i == sorted.length - 1,
                  left: Text.rich(TextSpan(children: [
                    TextSpan(text: fmtShort(sorted[i]['dateObservation'] as String?), style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: ' · ${labels[sorted[i]['abondance']] ?? sorted[i]['abondance']}'),
                  ]), style: sans(15, color: p.text)),
                  right: LBtn('Retirer', kind: BtnKind.link, block: false, onTap: () => act(() => Repo.i.removeFlux(widget.id, sorted[i]))),
                ),
            ]),
          ),
          LBtn('Modifier la date ou la durée', kind: BtnKind.ghost, onTap: () {
            showSheet(context, 'Modifier les règles', (_) => _MenForm(id: widget.id, dateDebut: m['dateDebut'] as String, duree: (m['dureeRegles'] as num).toInt()));
          }),
          LBtn('Supprimer', kind: BtnKind.danger, onTap: () async {
            final ok = await confirmDialog(context,
                title: 'Supprimer ces règles ?',
                message: 'Seule la menstruation la plus récente peut être supprimée. Ses flux seront aussi supprimés.',
                confirmLabel: 'Supprimer',
                danger: true);
            if (ok && await act(() => Repo.i.removeMenstruation(widget.id), 'Menstruation supprimée')) {
              if (context.mounted) Navigator.of(context).pop();
            }
          }),
        ]);
      },
    );
  }
}
