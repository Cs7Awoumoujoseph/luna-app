import 'package:flutter/material.dart';
import '../core/forms.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

/// Gestion (réservée au rôle SUPER_ADMIN) : nécessite une connexion Internet.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  String tab = 'symptomes';
  static const tabs = [
    MapEntry('symptomes', 'Symptômes'),
    MapEntry('humeurs', 'Humeurs'),
    MapEntry('manifestations-sopk', 'SOPK'),
    MapEntry('categories', 'Catégories'),
    MapEntry('contenus', 'Contenus'),
  ];

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (tab) {
      case 'symptomes':
        body = const _Catalogue(key: ValueKey('symptomes'), path: '/catalogues/symptomes/', label: 'symptôme', withDescription: true);
        break;
      case 'humeurs':
        body = const _Catalogue(key: ValueKey('humeurs'), path: '/catalogues/humeurs/', label: 'humeur');
        break;
      case 'manifestations-sopk':
        body = const _Catalogue(key: ValueKey('manif'), path: '/catalogues/manifestations-sopk/', label: 'manifestation', withDescription: true);
        break;
      case 'categories':
        body = const _Categories();
        break;
      default:
        body = const _Contenus();
    }
    return LunaPage(title: 'Gestion', back: true, children: [
      ChipsRow(items: tabs, selected: tab, onSelect: (v) => setState(() => tab = v)),
      body,
    ]);
  }
}

Future<List> _list(String path, [Map<String, dynamic>? params]) async {
  final d = await Api.get(path, params: {'pageSize': 100, ...?params});
  return (d['results'] as List?) ?? [];
}

class _Catalogue extends StatefulWidget {
  final String path, label;
  final bool withDescription;
  const _Catalogue({super.key, required this.path, required this.label, this.withDescription = false});
  @override
  State<_Catalogue> createState() => _CatalogueState();
}

class _CatalogueState extends State<_Catalogue> {
  List items = [];
  String error = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final l = await _list(widget.path);
      if (mounted) setState(() => items = l);
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void edit(Map? i) {
    final nom = TextEditingController(text: '${i?['nom'] ?? ''}');
    final desc = TextEditingController(text: '${i?['description'] ?? ''}');
    var actif = i == null ? true : i['actif'] == true;
    var err = '';
    showSheet(context, i == null ? 'Nouveau : ${widget.label}' : 'Modifier : ${widget.label}', (ctx) {
      return StatefulBuilder(builder: (ctx, setS) {
        final p = ctx.pal;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LField('Nom', nom),
          if (widget.withDescription) ...[const SizedBox(height: 14), LField('Description', desc)],
          if (i != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(children: [
                Switch(value: actif, activeColor: p.primary, onChanged: (v) => setS(() => actif = v)),
                Expanded(child: Text('Actif (visible par les utilisatrices)', style: sans(14, color: p.text))),
              ]),
            ),
          if (err.isNotEmpty) ...[const SizedBox(height: 12), ErrorBox(err)],
          const SizedBox(height: 14),
          LBtn('Enregistrer', onTap: () async {
            final corps = <String, dynamic>{'nom': nom.text.trim(), if (widget.withDescription) 'description': desc.text.trim()};
            if (i != null) corps['actif'] = actif;
            try {
              if (i != null) {
                await Api.patch('${widget.path}${i['id']}/', corps);
              } else {
                await Api.post(widget.path, compact(corps));
              }
              Toasts.ok('Enregistré');
              if (ctx.mounted) Navigator.of(ctx).pop();
              await Repo.i.sync(force: true);
              load();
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LBtn('Ajouter : ${widget.label}', onTap: () => edit(null)),
      const SizedBox(height: 14),
      if (error.isNotEmpty) ErrorBox(error) else if (loading) const Loader(),
      for (final i in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ItemTile(
            title: '${i['nom']}',
            subtitle: '${i['description'] ?? ''}',
            trailing: Text(i['actif'] == true ? 'Actif' : 'Désactivé', style: sans(12.5, color: context.pal.muted)),
            onTap: () => edit(i as Map),
          ),
        ),
    ]);
  }
}

class _Categories extends StatefulWidget {
  const _Categories();
  @override
  State<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends State<_Categories> {
  List items = [];
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final l = await _list('/categories/');
      if (mounted) setState(() => items = l);
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    }
  }

  void edit(Map? c) {
    final nom = TextEditingController(text: '${c?['nom'] ?? ''}');
    var err = '';
    showSheet(context, c == null ? 'Nouvelle catégorie' : 'Modifier la catégorie', (ctx) {
      return StatefulBuilder(builder: (ctx, setS) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LField('Nom', nom),
          if (err.isNotEmpty) ...[const SizedBox(height: 12), ErrorBox(err)],
          const SizedBox(height: 14),
          LBtn('Enregistrer', onTap: () async {
            try {
              final corps = {'nom': nom.text.trim()};
              if (c == null) {
                await Api.post('/categories/', corps);
              } else {
                await Api.patch('/categories/${c['id']}/', corps);
              }
              Toasts.ok('Enregistré');
              if (ctx.mounted) Navigator.of(ctx).pop();
              load();
            } catch (e) {
              setS(() => err = errorMessage(e));
            }
          }),
          if (c != null) ...[
            const SizedBox(height: 10),
            LBtn('Supprimer', kind: BtnKind.danger, onTap: () async {
              final ok = await confirmDialog(ctx,
                  title: 'Supprimer cette catégorie ?', message: 'Impossible si elle contient des contenus.', confirmLabel: 'Supprimer', danger: true);
              if (ok && await act(() => Api.delete('/categories/${c['id']}/'), 'Catégorie supprimée')) {
                if (ctx.mounted) Navigator.of(ctx).pop();
                load();
              }
            }),
          ],
        ]);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LBtn('Ajouter une catégorie', onTap: () => edit(null)),
      const SizedBox(height: 14),
      if (error.isNotEmpty) ErrorBox(error),
      for (final c in items)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: ItemTile(title: '${c['nom']}', onTap: () => edit(c as Map))),
    ]);
  }
}

class _Contenus extends StatefulWidget {
  const _Contenus();
  @override
  State<_Contenus> createState() => _ContenusState();
}

class _ContenusState extends State<_Contenus> {
  List items = [], cats = [];
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await Future.wait([_list('/contenus/'), _list('/categories/')]);
      if (mounted) {
        setState(() {
          items = r[0];
          cats = r[1];
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    }
  }

  Future<void> edit(Map? c) async {
    Map? d;
    if (c != null) {
      try {
        d = await Api.get('/contenus/${c['id']}/') as Map; // le texte complet n'est pas dans la liste
      } catch (e) {
        Toasts.err(errorMessage(e));
        return;
      }
    }
    final titre = TextEditingController(text: '${d?['titre'] ?? ''}');
    final sous = TextEditingController(text: '${d?['sousTitre'] ?? ''}');
    final auteur = TextEditingController(text: '${d?['auteur'] ?? ''}');
    final mots = TextEditingController(text: '${d?['motsCles'] ?? ''}');
    final texte = TextEditingController(text: '${d?['contenu'] ?? ''}');
    String? cat = d?['categorie'] is Map ? '${(d!['categorie'] as Map)['id']}' : null;
    var err = '';
    if (!mounted) return;
    showSheet(context, d == null ? 'Nouveau contenu' : 'Modifier le contenu', (ctx) {
      return StatefulBuilder(builder: (ctx, setS) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LField('Titre', titre),
          const SizedBox(height: 14),
          LField('Sous-titre', sous),
          const SizedBox(height: 14),
          LField('Auteur', auteur),
          const SizedBox(height: 14),
          LSelect('Catégorie', cat, [for (final x in cats) MapEntry('${x['id']}', '${x['nom']}')], (v) => setS(() => cat = v), hint: 'Choisir…'),
          const SizedBox(height: 14),
          LField('Mots-clés (séparés par des virgules)', mots),
          const SizedBox(height: 14),
          LField('Texte', texte, maxLines: 10, minLines: 5),
          if (err.isNotEmpty) ...[const SizedBox(height: 12), ErrorBox(err)],
          const SizedBox(height: 14),
          LBtn('Enregistrer', onTap: () async {
            final corps = compact({
              'titre': titre.text,
              'sousTitre': sous.text,
              'auteur': auteur.text,
              'categorie': cat,
              'motsCles': mots.text,
              'contenu': texte.text,
            });
            try {
              if (d == null) {
                await Api.post('/contenus/', corps);
              } else {
                await Api.patch('/contenus/${d['id']}/', corps);
              }
              Repo.i.dropCache('/contenus/');
              Toasts.ok('Contenu enregistré');
              if (ctx.mounted) Navigator.of(ctx).pop();
              load();
            } catch (e) {
              setS(() => err = errorMessage(e));
            }
          }),
          if (d != null) ...[
            const SizedBox(height: 10),
            LBtn('Supprimer', kind: BtnKind.danger, onTap: () async {
              final ok = await confirmDialog(ctx, title: 'Supprimer ce contenu ?', confirmLabel: 'Supprimer', danger: true);
              if (ok && await act(() => Api.delete('/contenus/${d!['id']}/'), 'Contenu supprimé')) {
                Repo.i.dropCache('/contenus/');
                if (ctx.mounted) Navigator.of(ctx).pop();
                load();
              }
            }),
          ],
        ]);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LBtn('Publier un contenu', onTap: () => edit(null)),
      const SizedBox(height: 14),
      if (error.isNotEmpty) ErrorBox(error),
      for (final c in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ItemTile(
              title: '${c['titre']}',
              subtitle: '${(c['categorie'] as Map?)?['nom'] ?? ''} · ${c['auteur'] ?? ''}',
              onTap: () => edit(c as Map)),
        ),
    ]);
  }
}
