import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/forms.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../data/session.dart';
import '../ui/widgets.dart';
import 'admin.dart';
import 'cycles.dart';
import 'learn.dart';
import 'sopk.dart';
import 'stats.dart';

Future<void> doLogout(BuildContext context) async {
  if (Repo.i.hasPending) {
    final ok = await confirmDialog(context,
        title: 'Se déconnecter ?',
        message: 'Des saisies faites hors ligne n’ont pas encore été envoyées. Se déconnecter les supprimera définitivement.',
        confirmLabel: 'Se déconnecter',
        danger: true);
    if (!ok) return;
  }
  if (context.mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  await Repo.i.logout();
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _go(BuildContext c, Widget w) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.i,
      builder: (context, _) {
        final s = Session.i;
        return LunaPage(
          title: 'Plus',
          children: [
            Muted('Connectée en tant que ${s.user?['email'] ?? ''}'),
            ItemTile(icon: 'book', title: 'Apprendre (articles)', onTap: () => _go(context, const LearnScreen())),
            ItemTile(icon: 'drop', title: 'Historique des cycles', onTap: () => _go(context, const CyclesScreen())),
            ItemTile(icon: 'chart', title: 'Statistiques', onTap: () => _go(context, const StatsScreen())),
            ItemTile(icon: 'heart', title: 'Suivi SOPK', onTap: () => _go(context, const SopkScreen())),
            ItemTile(icon: 'user', title: 'Mon profil', onTap: () => _go(context, const ProfileScreen())),
            if (s.isAdmin)
              ItemTile(icon: 'sliders', title: 'Gestion (catalogues et contenus)', onTap: () => _go(context, const AdminScreen())),
            ItemTile(icon: 'out', title: 'Se déconnecter', chevron: false, onTap: () => doLogout(context)),
            const SectionTitle('Apparence'),
            Seg(
              items: const [MapEntry('auto', 'Auto'), MapEntry('light', 'Clair'), MapEntry('dark', 'Sombre')],
              selected: s.themeMode,
              onSelect: s.setTheme,
            ),
            ListenableBuilder(
              listenable: Repo.i,
              builder: (c, _) => Muted(
                Repo.i.lastSync == null
                    ? 'Aucune synchronisation effectuée.'
                    : 'Dernière synchronisation : ${fmt(Repo.i.lastSync!.substring(0, 10), 'd MMMM')} à ${hhmm(Repo.i.lastSync)}',
                center: true,
                size: 12.5,
              ),
            ),
            LBtn('Synchroniser maintenant', kind: BtnKind.ghost, onTap: () => Repo.i.sync(force: true)),
          ],
        );
      },
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final prenom = TextEditingController(), nom = TextEditingController(), pseudo = TextEditingController();
  final cycle = TextEditingController(), regles = TextEditingController();
  final ancien = TextEditingController(), nouveau = TextEditingController();
  String? naissance;
  String langue = 'fr';
  bool loading = true, saving = false;
  String error = '';
  String email = '';

  @override
  void initState() {
    super.initState();
    email = '${Session.i.user?['email'] ?? ''}';
    _load();
  }

  void _fill(Map d) {
    email = '${d['email'] ?? email}';
    prenom.text = '${d['prenom'] ?? ''}';
    nom.text = '${d['nom'] ?? ''}';
    pseudo.text = '${d['pseudonyme'] ?? ''}';
    naissance = (d['dateNaissance'] as String?)?.isEmpty == true ? null : d['dateNaissance'] as String?;
    langue = '${d['langue'] ?? 'fr'}';
    cycle.text = d['dureeCycleHabituelle'] == null ? '' : '${d['dureeCycleHabituelle']}';
    regles.text = d['dureeReglesHabituelle'] == null ? '' : '${d['dureeReglesHabituelle']}';
  }

  Future<void> _load() async {
    if (Repo.i.profil != null) {
      _fill(Repo.i.profil!);
      loading = false;
      setState(() {});
      return;
    }
    try {
      final d = await Api.get('/profil/');
      _fill(d as Map);
    } catch (e) {
      error = errorMessage(e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      final body = compact({
        'prenom': prenom.text,
        'nom': nom.text,
        'pseudonyme': pseudo.text,
        'dateNaissance': naissance,
        'langue': langue,
        'dureeCycleHabituelle': cycle.text,
        'dureeReglesHabituelle': regles.text,
      }, ['dureeCycleHabituelle', 'dureeReglesHabituelle']);
      final synced = await Repo.i.updateProfil(body);
      Toasts.ok(synced ? 'Profil mis à jour' : 'Profil enregistré sur ce téléphone (envoi au retour du réseau)');
    } catch (e) {
      Toasts.err(errorMessage(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> changePw() async {
    if (nouveau.text.length < 8) {
      Toasts.err('Le nouveau mot de passe doit contenir au moins 8 caractères.');
      return;
    }
    final ok = await act(() => Api.post('/auth/mot-de-passe/changer/', {'ancienMotDePasse': ancien.text, 'nouveauMotDePasse': nouveau.text}), 'Mot de passe modifié');
    if (ok) {
      ancien.clear();
      nouveau.clear();
    }
  }

  void supprimer() {
    final pw = TextEditingController();
    String err = '';
    showSheet(context, 'Supprimer mon compte', (ctx) {
      return StatefulBuilder(builder: (ctx, setS) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Muted('Cette action est définitive : toutes vos données (cycles, saisies, suivi SOPK) seront supprimées. Saisissez votre mot de passe pour confirmer.'),
          const SizedBox(height: 14),
          LField('Mot de passe', pw, obscure: true),
          if (err.isNotEmpty) ...[const SizedBox(height: 12), ErrorBox(err)],
          const SizedBox(height: 14),
          LBtn('Supprimer définitivement', kind: BtnKind.danger, onTap: () async {
            try {
              await Api.delete('/compte/', {'motDePasse': pw.text});
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (context.mounted) Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
              Repo.i.wipeLocal();
            } catch (e) {
              setS(() => err = errorMessage(e));
            }
          }),
        ]);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final emailCtl = TextEditingController(text: email);
    return LunaPage(title: 'Mon profil', back: true, children: [
      if (loading)
        const Loader()
      else if (error.isNotEmpty)
        ErrorBox(error)
      else ...[
        LCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const CardTitle('Informations'),
            LField('Email', emailCtl, enabled: false),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: LField('Prénom', prenom)),
              const SizedBox(width: 12),
              Expanded(child: LField('Nom', nom)),
            ]),
            const SizedBox(height: 14),
            LField('Pseudonyme', pseudo),
            const SizedBox(height: 14),
            DateField('Date de naissance', naissance, (v) => setState(() => naissance = v), max: today(), required: false),
            const SizedBox(height: 14),
            LSelect('Langue', langue, const [MapEntry('fr', 'Français'), MapEntry('en', 'English')], (v) => setState(() => langue = v ?? 'fr')),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: LField('Durée du cycle (jours)', cycle, keyboard: TextInputType.number)),
              const SizedBox(width: 12),
              Expanded(child: LField('Durée des règles (jours)', regles, keyboard: TextInputType.number)),
            ]),
            const SizedBox(height: 16),
            LBtn('Enregistrer', busy: saving, onTap: save),
          ]),
        ),
        LCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const CardTitle('Changer de mot de passe'),
            LField('Ancien mot de passe', ancien, obscure: true),
            const SizedBox(height: 14),
            LField('Nouveau mot de passe', nouveau, obscure: true),
            const SizedBox(height: 16),
            LBtn('Modifier', kind: BtnKind.ghost, onTap: changePw),
          ]),
        ),
        LBtn('Se déconnecter', kind: BtnKind.ghost, onTap: () => doLogout(context)),
        LBtn('Supprimer mon compte', kind: BtnKind.danger, onTap: supprimer),
      ],
    ]);
  }
}
