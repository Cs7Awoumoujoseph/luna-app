import 'dart:async';
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});
  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  List cats = [], items = [];
  String cat = '';
  final q = TextEditingController();
  int page = 1, seq = 0;
  bool more = false, loading = true;
  String error = '';
  Timer? timer;

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final d = await Repo.i.cachedGet('/categories/', params: {'pageSize': 100});
        if (mounted) setState(() => cats = (d['results'] as List?) ?? []);
      } catch (_) {}
    }();
    load();
  }

  @override
  void dispose() {
    timer?.cancel();
    q.dispose();
    super.dispose();
  }

  Future<void> load([bool reset = true]) async {
    final my = ++seq;
    if (reset) page = 1;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final d = await Repo.i.cachedGet('/contenus/',
          params: {'categorie': cat, 'recherche': q.text.trim(), 'page': page, 'pageSize': 10});
      if (my != seq || !mounted) return;
      setState(() {
        final res = (d['results'] as List?) ?? [];
        items = reset ? res : [...items, ...res];
        more = d['next'] != null;
      });
    } catch (e) {
      if (my == seq && mounted) {
        setState(() => error = (e is ApiError && e.isNetwork)
            ? 'Hors ligne : cette recherche n’est pas encore disponible sur votre téléphone.'
            : errorMessage(e));
      }
    } finally {
      if (my == seq && mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LunaPage(
      title: 'Apprendre',
      back: true,
      children: [
        TextField(
          controller: q,
          style: sans(15.5, color: p.text),
          onChanged: (_) {
            timer?.cancel();
            timer = Timer(const Duration(milliseconds: 400), load);
          },
          decoration: fieldDecoration(p, hint: 'Rechercher un article…').copyWith(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.lineStrong)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide(color: p.primary2, width: 1.5)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          ),
        ),
        ChipsRow(
          items: [const MapEntry('', 'Tout'), for (final c in cats) MapEntry('${c['id']}', '${c['nom']}')],
          selected: cat,
          onSelect: (v) {
            setState(() => cat = v);
            load();
          },
        ),
        if (error.isNotEmpty) ErrorBox(error),
        for (final a in items)
          ItemTile(
            title: '${a['titre']}',
            subtitle: (a['sousTitre'] ?? '').toString(),
            subtitle2: '${(a['categorie'] as Map?)?['nom'] ?? ''} · ${a['auteur'] ?? ''} · ${fmt(a['datePublication'] as String?)}',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ArticleScreen(id: '${a['id']}'))),
          ),
        if (loading)
          const Loader()
        else if (items.isEmpty && error.isEmpty)
          const Muted('Aucun résultat', center: true),
        if (more && !loading)
          LBtn('Voir plus', kind: BtnKind.ghost, onTap: () {
            page++;
            load(false);
          }),
      ],
    );
  }
}

class ArticleScreen extends StatefulWidget {
  final String id;
  const ArticleScreen({super.key, required this.id});
  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  Map? a;
  String error = '';
  @override
  void initState() {
    super.initState();
    () async {
      try {
        final d = await Repo.i.cachedGet('/contenus/${widget.id}/');
        if (mounted) setState(() => a = d as Map);
      } catch (e) {
        if (mounted) setState(() => error = (e is ApiError && e.isNetwork) ? 'Cet article n’est pas encore disponible hors ligne.' : errorMessage(e));
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LunaPage(title: 'Article', back: true, children: [
      if (error.isNotEmpty)
        ErrorBox(error)
      else if (a == null)
        const Loader()
      else
        LCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${a!['titre']}', style: display(24, color: p.text, h: 1.2)),
            if ((a!['sousTitre'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 6), Muted('${a!['sousTitre']}')],
            const SizedBox(height: 6),
            Muted('${(a!['categorie'] as Map?)?['nom'] ?? ''} · ${a!['auteur'] ?? ''} · publié le ${fmt(a!['datePublication'] as String?)}'),
            const SizedBox(height: 14),
            Text('${a!['contenu'] ?? ''}', style: sans(15.5, color: p.text, h: 1.6)),
          ]),
        ),
    ]);
  }
}
