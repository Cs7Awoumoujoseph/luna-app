import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../ui/widgets.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  List items = [];
  int page = 1;
  bool more = false, loading = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load([bool reset = true]) async {
    if (reset) page = 1;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final d = await Repo.i.cachedGet('/conversations/', params: {'page': page, 'pageSize': 20});
      if (!mounted) return;
      setState(() {
        final res = (d['results'] as List?) ?? [];
        items = reset ? res : [...items, ...res];
        more = d['next'] != null;
      });
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> open(String? id) async {
    await Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => ChatScreen(convId: id)));
    Repo.i.dropCache('/conversations/');
    load();
  }

  void menu(Map c) {
    final ctrl = TextEditingController(text: '${c['titre']}');
    showSheet(context, 'Conversation', (ctx) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LField('Titre', ctrl, maxLength: 200),
        const SizedBox(height: 14),
        LBtn('Renommer', onTap: () async {
          final t = ctrl.text.trim();
          if (t.isEmpty) return;
          if (await act(() => Api.patch('/conversations/${c['id']}/', {'titre': t}), 'Conversation renommée')) {
            if (ctx.mounted) Navigator.of(ctx).pop();
            Repo.i.dropCache('/conversations/');
            load();
          }
        }),
        const SizedBox(height: 10),
        LBtn('Supprimer la conversation', kind: BtnKind.danger, onTap: () async {
          final ok = await confirmDialog(ctx,
              title: 'Supprimer cette conversation ?',
              message: 'Tous ses messages seront supprimés définitivement.',
              confirmLabel: 'Supprimer',
              danger: true);
          if (ok && await act(() => Api.delete('/conversations/${c['id']}/'), 'Conversation supprimée')) {
            if (ctx.mounted) Navigator.of(ctx).pop();
            Repo.i.dropCache('/conversations/');
            load();
          }
        }),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LunaPage(
      title: 'Assistant',
      onRefresh: () => load(),
      children: [
        LCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const CardTitle('Votre assistant santé menstruelle'),
            const Muted(
                'Il donne des informations générales sur le cycle et le SOPK. Il ne pose aucun diagnostic et ne remplace pas un professionnel de santé. Vos messages sont traités par un service d’IA externe : n’y indiquez pas votre identité.'),
          ]),
        ),
        LBtn('Nouvelle conversation', onTap: () => open(null)),
        if (error.isNotEmpty)
          ErrorBox(error)
        else if (loading && items.isEmpty)
          const Loader()
        else if (items.isEmpty)
          const Muted('Aucune conversation pour le moment.', center: true),
        for (final c in items)
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.line),
              boxShadow: shadow(p),
            ),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => open('${c['id']}'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 13, 0, 13),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c['titre']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(15.5, w: FontWeight.w600, color: p.text)),
                      Muted(fmt('${c['dateCreation']}'.substring(0, 10)), size: 13),
                    ]),
                  ),
                ),
              ),
              IconBtn(icon: 'dots', label: 'Options de la conversation', color: p.muted, onTap: () => menu(c as Map)),
            ]),
          ),
        if (more && !loading)
          LBtn('Voir plus', kind: BtnKind.ghost, onTap: () {
            page++;
            load(false);
          }),
      ],
    );
  }
}

class ChatText extends StatelessWidget {
  final String text;
  final Color color;
  const ChatText(this.text, {super.key, required this.color});

  List<InlineSpan> _parts(String s) {
    final clean = s.replaceFirst(RegExp(r'^#{1,6}\s+'), '');
    final out = <InlineSpan>[];
    for (final part in clean.split(RegExp(r'(\*\*[^*]+\*\*)'))) {
      if (part.isEmpty) continue;
      if (part.startsWith('**') && part.endsWith('**') && part.length > 4) {
        out.add(TextSpan(text: part.substring(2, part.length - 2), style: const TextStyle(fontWeight: FontWeight.w700)));
      } else {
        out.add(TextSpan(text: part));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final style = sans(15, color: color, h: 1.45);
    final bullet = RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+(.*)$');
    final children = <Widget>[];
    for (final raw in text.split('\n')) {
      final m = bullet.firstMatch(raw);
      if (m != null) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 4, top: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('•  ', style: style),
            Expanded(child: Text.rich(TextSpan(children: _parts(m.group(1)!)), style: style)),
          ]),
        ));
      } else if (raw.trim().isNotEmpty) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text.rich(TextSpan(children: _parts(raw.trim())), style: style),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}

class ChatScreen extends StatefulWidget {
  final String? convId;
  const ChatScreen({super.key, this.convId});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const defaut = 'Nouvelle conversation';
  static const suggestions = [
    'Qu’est-ce que le SOPK ?',
    'Mon cycle est irrégulier, est-ce normal ?',
    'Comment fonctionne la prédiction de mes règles ?',
  ];
  String? convId;
  String titre = defaut;
  List<Map<String, dynamic>> messages = [];
  final text = TextEditingController();
  final scroll = ScrollController();
  bool sending = false, loading = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    convId = widget.convId;
    if (convId != null) {
      loading = true;
      _load();
    }
  }

  @override
  void dispose() {
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) {
          scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });

  Future<void> _load() async {
    try {
      final d = await Repo.i.cachedGet('/conversations/$convId/');
      if (!mounted) return;
      setState(() {
        titre = '${d['titre']}';
        messages = ((d['messages'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
      _bottom();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _titreDepuis(String s) {
    final l = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return l.length <= 60 ? l : '${l.substring(0, 59).trimRight()}…';
  }

  Future<void> send([String? force]) async {
    final contenu = (force ?? text.text).trim();
    if (contenu.isEmpty || sending) return;
    setState(() {
      sending = true;
      error = '';
      messages.add({'id': 'tmp', 'auteur': 'UTILISATEUR', 'contenu': contenu, 'pending': true});
      text.clear();
    });
    _bottom();
    Map? cree;
    try {
      var id = convId;
      if (id == null) {
        cree = await Api.post('/conversations/', {}) as Map;
        id = '${cree['id']}';
      }
      final r = await Api.post('/conversations/$id/messages/', {'contenu': contenu}) as Map;
      setState(() {
        messages = [
          ...messages.where((m) => m['pending'] != true),
          Map<String, dynamic>.from(r['messageUtilisateur'] as Map),
          Map<String, dynamic>.from(r['messageIa'] as Map),
        ];
        convId ??= id;
        if (titre == defaut) titre = _titreDepuis(contenu);
      });
    } catch (e) {
      // Rien n'est enregistré côté serveur si l'IA ne répond pas : on restitue le message.
      final offline = e is ApiError && e.isNetwork;
      setState(() {
        messages = messages.where((m) => m['pending'] != true).toList();
        text.text = contenu;
        error = offline ? 'L’assistant nécessite une connexion Internet.' : errorMessage(e);
      });
      if (cree != null) Api.delete('/conversations/${cree['id']}/').catchError((_) {});
    } finally {
      if (mounted) setState(() => sending = false);
      _bottom();
    }
  }

  Future<void> supprimer() async {
    final ok = await confirmDialog(context,
        title: 'Supprimer cette conversation ?',
        message: 'Tous ses messages seront supprimés définitivement.',
        confirmLabel: 'Supprimer',
        danger: true);
    if (ok && await act(() => Api.delete('/conversations/$convId/'), 'Conversation supprimée')) {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(children: [
                AppHeader(title: titre, back: true, actions: [
                  if (convId != null) IconBtn(icon: 'trash', size: 20, label: 'Supprimer la conversation', onTap: supprimer),
                ]),
                const SyncBanner(),
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                    children: [
                      if (loading) const Loader(),
                      if (!loading && messages.isEmpty && error.isEmpty)
                        LCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text('Bonjour, comment puis-je vous aider ?', textAlign: TextAlign.center, style: display(21, color: p.text)),
                            const SizedBox(height: 8),
                            const Muted('Posez une question sur votre cycle, le SOPK ou l’application.', center: true),
                            const SizedBox(height: 12),
                            for (final s in suggestions)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ItemTile(title: s, chevron: false, onTap: sending ? null : () => send(s)),
                              ),
                          ]),
                        ),
                      for (final m in messages) _Bubble(m),
                      if (sending) const _Typing(),
                      if (error.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: ErrorBox('$error Votre message n’a pas été envoyé : vous pouvez le renvoyer.'),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  decoration: BoxDecoration(color: alpha(p.card, .92), border: Border(top: BorderSide(color: p.line))),
                  child: Column(children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                        child: TextField(
                          controller: text,
                          minLines: 1,
                          maxLines: 5,
                          maxLength: 2000,
                          onChanged: (_) => setState(() {}),
                          style: sans(15.5, color: p.text),
                          textCapitalization: TextCapitalization.sentences,
                          decoration: fieldDecoration(p, hint: 'Écrivez votre message…').copyWith(
                            counterText: '',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: p.lineStrong)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide(color: p.primary2, width: 1.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: sending || text.text.trim().isEmpty ? null : () => send(),
                        child: Opacity(
                          opacity: sending || text.text.trim().isEmpty ? .5 : 1,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: primaryGradient(p),
                              boxShadow: [BoxShadow(color: p.glow, blurRadius: 18, spreadRadius: -6, offset: const Offset(0, 8))],
                            ),
                            child: const Center(child: LIcon('send', size: 20, color: Colors.white)),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text('Informations générales, sans diagnostic. En cas d’urgence, contactez les services d’urgence.',
                        textAlign: TextAlign.center, style: sans(11.5, color: p.muted)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final Map<String, dynamic> m;
  const _Bubble(this.m);
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ia = m['auteur'] == 'IA';
    final heure = hhmm(m['dateEnvoi'] as String?);
    return Align(
      alignment: ia ? Alignment.centerLeft : Alignment.centerRight,
      child: Opacity(
        opacity: m['pending'] == true ? .6 : 1,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.fromLTRB(15, 11, 15, 9),
          decoration: BoxDecoration(
            gradient: ia ? null : primaryGradient(p),
            color: ia ? p.card : null,
            border: ia ? Border.all(color: p.line) : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(22),
              topRight: const Radius.circular(22),
              bottomLeft: Radius.circular(ia ? 6 : 22),
              bottomRight: Radius.circular(ia ? 22 : 6),
            ),
            boxShadow: ia ? shadow(p) : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            ia
                ? ChatText('${m['contenu']}', color: p.text)
                : Text('${m['contenu']}', style: sans(15, color: Colors.white, h: 1.45)),
            if (heure.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(heure, style: sans(11, color: ia ? p.muted : Colors.white.withAlpha(200))),
              ),
          ]),
        ),
      ),
    );
  }
}

class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: p.card, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(22)),
        child: AnimatedBuilder(
          animation: c,
          builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alpha(p.primary2, .35 + .65 * ((((c.value * 3) - i) % 3) < 1 ? 1 - (((c.value * 3) - i) % 3) : 0)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
