import 'dart:async';
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/forms.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';
import '../data/session.dart';
import '../ui/widgets.dart';

class AuthShell extends StatelessWidget {
  final List<Widget> children;
  const AuthShell({super.key, required this.children});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.bg,
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 40),
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 18),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => const Center(child: LunaLogo(width: 240));
}

Widget _linkText(BuildContext context, String text, VoidCallback onTap) => Center(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(text, style: sans(15, color: context.pal.primaryText)),
        ),
      ),
    );

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pw = TextEditingController();
  bool loading = false, slow = false;
  String error = '';
  Timer? _t;

  @override
  void dispose() {
    _t?.cancel();
    email.dispose();
    pw.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      error = '';
      loading = true;
      slow = false;
    });
    _t = Timer(const Duration(seconds: 6), () {
      if (mounted && loading) setState(() => slow = true);
    });
    try {
      final d = await Api.post('/auth/connexion/', {'email': email.text.trim(), 'motDePasse': pw.text}, false);
      await Repo.i.onAuth(d as Map);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      _t?.cancel();
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(children: [
      const _Brand(),
      const Muted('Connectez-vous pour suivre votre cycle.', center: true, size: 15),
      if (Session.i.expired)
        const InfoBox('Votre session a expiré. Reconnectez-vous : vos saisies faites hors ligne seront envoyées.'),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LField('Adresse email', email, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
        const SizedBox(height: 14),
        LField('Mot de passe', pw, obscure: true, autofill: const [AutofillHints.password]),
        if (error.isNotEmpty) ...[const SizedBox(height: 14), ErrorBox(error)],
        if (slow) ...[
          const SizedBox(height: 14),
          const Muted('Le serveur se réveille, cela peut prendre jusqu’à une minute…', center: true, size: 13),
        ],
        const SizedBox(height: 14),
        LBtn(loading ? 'Connexion…' : 'Se connecter', busy: loading, onTap: submit),
      ]),
      _linkText(context, 'Mot de passe oublié ?',
          () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotScreen()))),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Muted('Pas encore de compte ? '),
        GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
          child: Text('Créer un compte', style: sans(14, color: context.pal.primaryText)),
        ),
      ]),
    ]);
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final email = TextEditingController(), pw = TextEditingController(), conf = TextEditingController();
  final prenom = TextEditingController(), nom = TextEditingController(), pseudo = TextEditingController();
  final dureeR = TextEditingController(), dureeC = TextEditingController();
  String? naissance, dernieres;
  bool loading = false;
  String error = '';

  String verifier() {
    if (pw.text.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
    if (pw.text != conf.text) return 'Les mots de passe ne correspondent pas.';
    if (dernieres != null && dureeR.text.trim().isEmpty) return 'Indiquez la durée habituelle de vos règles.';
    final r = num.tryParse(dureeR.text.trim());
    if (dureeR.text.trim().isNotEmpty && (r == null || r < 1 || r > 15)) {
      return 'La durée des règles doit être comprise entre 1 et 15 jours.';
    }
    final c = num.tryParse(dureeC.text.trim());
    if (dureeC.text.trim().isNotEmpty && (c == null || c < 15 || c > 90)) {
      return 'La durée du cycle doit être comprise entre 15 et 90 jours.';
    }
    return '';
  }

  Future<void> submit() async {
    final v = verifier();
    setState(() => error = v);
    if (v.isNotEmpty) return;
    setState(() => loading = true);
    try {
      final body = compact({
        'email': email.text,
        'motDePasse': pw.text,
        'prenom': prenom.text,
        'nom': nom.text,
        'pseudonyme': pseudo.text,
        'dateNaissance': naissance,
        'dateDebutDernieresMenstruations': dernieres,
        'dureeReglesHabituelle': dureeR.text,
        'dureeCycleHabituelle': dureeC.text,
      }, ['dureeReglesHabituelle', 'dureeCycleHabituelle']);
      final d = await Api.post('/auth/inscription/', body, false);
      await Repo.i.onAuth(d as Map);
      Toasts.ok('Compte créé. Bienvenue !');
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _gap(Widget w) => Padding(padding: const EdgeInsets.only(top: 14), child: w);

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AuthShell(children: [
      const _Brand(),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Créer un compte', textAlign: TextAlign.center, style: display(28, color: p.text)),
        _gap(LField('Adresse email *', email, keyboard: TextInputType.emailAddress)),
        _gap(LField('Mot de passe * (8 caractères minimum)', pw, obscure: true)),
        _gap(LField('Confirmer le mot de passe *', conf, obscure: true)),
        const SizedBox(height: 18),
        const SectionTitle('À propos de vous (facultatif)'),
        _gap(Row(children: [
          Expanded(child: LField('Prénom', prenom)),
          const SizedBox(width: 12),
          Expanded(child: LField('Nom', nom)),
        ])),
        _gap(LField('Pseudonyme', pseudo)),
        _gap(DateField('Date de naissance', naissance, (v) => setState(() => naissance = v),
            max: today(), required: false)),
        const SizedBox(height: 18),
        const SectionTitle('Votre cycle (facultatif)'),
        const SizedBox(height: 6),
        const Muted('Ces informations permettent de calculer une première estimation. Une date approximative convient.'),
        _gap(DateField('Début de vos dernières règles', dernieres, (v) => setState(() => dernieres = v),
            max: today(), required: false)),
        _gap(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: LField('Durée des règles (jours)', dureeR, keyboard: TextInputType.number)),
          const SizedBox(width: 12),
          Expanded(child: LField('Durée du cycle (jours)', dureeC, keyboard: TextInputType.number)),
        ])),
        if (error.isNotEmpty) _gap(ErrorBox(error)),
        _gap(LBtn(loading ? 'Création…' : 'Créer mon compte', busy: loading, onTap: submit)),
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Muted('Déjà un compte ? '),
        GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          child: Text('Se connecter', style: sans(14, color: p.primaryText)),
        ),
      ]),
    ]);
  }
}

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  int step = 1;
  final email = TextEditingController(), code = TextEditingController(), nouveau = TextEditingController();
  bool loading = false;
  String error = '';

  Future<void> run(Future<void> Function() fn) async {
    setState(() {
      error = '';
      loading = true;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => error = errorMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> demander() => run(() async {
        await Api.post('/auth/mot-de-passe/oublie/', {'email': email.text.trim()}, false);
        if (mounted) setState(() => step = 2);
      });

  Future<void> reinitialiser() => run(() async {
        if (nouveau.text.length < 8) {
          throw ApiError(400, null, 'Le mot de passe doit contenir au moins 8 caractères.');
        }
        await Api.post('/auth/mot-de-passe/reinitialiser/',
            {'code': code.text.trim(), 'nouveauMotDePasse': nouveau.text}, false);
        Toasts.ok('Mot de passe modifié. Vous pouvez vous connecter.');
        if (mounted) Navigator.of(context).maybePop();
      });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AuthShell(children: [
      const _Brand(),
      Text('Mot de passe oublié', textAlign: TextAlign.center, style: display(28, color: p.text)),
      if (step == 1)
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Muted('Saisissez votre email : si un compte existe, un code de réinitialisation vous sera envoyé.'),
          const SizedBox(height: 14),
          LField('Adresse email', email, keyboard: TextInputType.emailAddress),
          if (error.isNotEmpty) ...[const SizedBox(height: 14), ErrorBox(error)],
          const SizedBox(height: 14),
          LBtn('Envoyer le code', busy: loading, onTap: demander),
        ])
      else
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const InfoBox('Si un compte existe pour cette adresse, un code vient d’être envoyé.'),
          const SizedBox(height: 14),
          LField('Code reçu par email', code),
          const SizedBox(height: 14),
          LField('Nouveau mot de passe', nouveau, obscure: true),
          if (error.isNotEmpty) ...[const SizedBox(height: 14), ErrorBox(error)],
          const SizedBox(height: 14),
          LBtn('Changer le mot de passe', busy: loading, onTap: reinitialiser),
          LBtn('Renvoyer un code', kind: BtnKind.link, onTap: () => setState(() => step = 1)),
        ]),
      _linkText(context, 'Retour à la connexion', () => Navigator.of(context).maybePop()),
    ]);
  }
}
