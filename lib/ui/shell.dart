import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../data/repo.dart';
import 'widgets.dart';
import '../screens/home.dart';
import '../screens/calendar.dart';
import '../screens/track.dart';
import '../screens/assistant.dart';
import '../screens/more.dart';

/// Canal entre onglets : date à saisir demandée depuis le calendrier.
class AppBus {
  static final ValueNotifier<String?> trackDate = ValueNotifier<String?>(null);
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  static ShellState of(BuildContext context) => context.findAncestorStateOfType<ShellState>()!;
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;
  final keys = List.generate(5, (_) => GlobalKey<NavigatorState>());
  final visited = <int>{0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Repo.i.sync(force: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) Repo.i.sync();
  }

  /// Change d'onglet ; `push` ouvre en plus un écran dans cet onglet (la barre reste visible).
  void goTab(int i, {Widget? push}) {
    setState(() {
      tab = i;
      visited.add(i);
    });
    if (push != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = keys[i].currentState;
        nav?.popUntil((r) => r.isFirst);
        nav?.push(MaterialPageRoute(builder: (_) => push));
      });
    }
  }

  Widget _root(int i) {
    switch (i) {
      case 0:
        return const HomeScreen();
      case 1:
        return const CalendarScreen();
      case 2:
        return const TrackScreen();
      case 3:
        return const AssistantScreen();
      default:
        return const MoreScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = keys[tab].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (tab != 0) {
          setState(() => tab = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Stack(children: [
        IndexedStack(index: tab, children: [
          for (var i = 0; i < 5; i++)
            visited.contains(i)
                ? Navigator(
                    key: keys[i],
                    onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _root(i)),
                  )
                : const SizedBox.shrink(),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BottomNav(
            current: tab,
            onTap: (i) {
              if (i == tab) {
                keys[i].currentState?.popUntil((r) => r.isFirst);
              } else {
                setState(() {
                  tab = i;
                  visited.add(i);
                });
              }
            },
          ),
        ),
      ]),
    );
  }
}

class BottomNav extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  const BottomNav({super.key, required this.current, required this.onTap});

  static const items = [
    ['Accueil', 'home'],
    ['Calendrier', 'calendar'],
    ['Saisie', 'plus'],
    ['Assistant', 'chat'],
    ['Plus', 'menu'],
  ];
  static const double _extra = 30; // zone au-dessus de la barre occupée par le bouton central

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 10 + bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            height: kNavH + _extra,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: kNavH,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: p.isDark ? const Color.fromRGBO(0, 0, 0, .8) : const Color.fromRGBO(90, 30, 60, .35),
                          blurRadius: 60,
                          spreadRadius: -18,
                          offset: const Offset(0, 24)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.navBg,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: p.line),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 6,
                right: 6,
                top: 0,
                bottom: 0,
                child: Row(children: [
                  for (var i = 0; i < items.length; i++) Expanded(child: i == 2 ? _main(p) : _item(p, i)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _label(Pal p, int i, bool active) => Text(items[i][0],
      style: sans(11, w: active ? FontWeight.w700 : FontWeight.w500, color: active ? p.primaryText : p.muted));

  Widget _item(Pal p, int i) {
    final active = current == i;
    final color = active ? p.primaryText : p.muted;
    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: kNavH,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 52,
              height: 30,
              decoration: BoxDecoration(
                color: active ? p.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(child: LIcon(items[i][1], size: 22, color: color)),
            ),
            const SizedBox(height: 3),
            _label(p, i, active),
          ]),
        ),
      ),
    );
  }

  Widget _main(Pal p) {
    final active = current == 2;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(2),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          top: 2,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: active ? LinearGradient(colors: [p.primary, p.primary]) : primaryGradient(p),
                border: Border.all(color: p.bg, width: 5),
                boxShadow: [BoxShadow(color: p.glow, blurRadius: 24, spreadRadius: -8, offset: const Offset(0, 12))],
              ),
              child: const Center(child: LIcon('plus', size: 26, color: Colors.white)),
            ),
          ),
        ),
        Positioned(bottom: 10, left: 0, right: 0, child: Center(child: _label(p, 2, active))),
      ]),
    );
  }
}
