import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme.dart';
import 'data/repo.dart';
import 'data/session.dart';
import 'data/store.dart';
import 'screens/auth.dart';
import 'screens/onboarding.dart';
import 'ui/shell.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('fr_FR');
    await Store.init();
    Session.i.load();
    Repo.i.init();
    Repo.i.onSyncError = (m) => Toasts.err('Une saisie n’a pas pu être synchronisée : $m');
    await Repo.i.start();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    runApp(const LunaApp());
  }, (error, stack) {
    // Ex. : police Google indisponible hors ligne au tout premier lancement. Sans gravité.
    debugPrint('Erreur ignorée : $error');
  });
}

class LunaApp extends StatelessWidget {
  const LunaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.i,
      builder: (context, _) {
        final mode = {
          'light': ThemeMode.light,
          'dark': ThemeMode.dark,
        }[Session.i.themeMode] ?? ThemeMode.system;
        return MaterialApp(
          navigatorKey: Toasts.navKey,
          title: 'Luna',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: mode,
          locale: const Locale('fr'),
          supportedLocales: const [Locale('fr'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
                statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
                systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
              ),
              child: child!,
            );
          },
          home: const Gate(),
        );
      },
    );
  }
}

/// Aiguillage : présentation (1re visite) → connexion → application.
/// L'application s'ouvre directement, même sans réseau, tant qu'une session est enregistrée.
class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.i,
      builder: (context, _) {
        final s = Session.i;
        if (s.isLogged) return const Shell();
        if (!s.onboarded) return const OnboardingScreen();
        return const LoginScreen();
      },
    );
  }
}
