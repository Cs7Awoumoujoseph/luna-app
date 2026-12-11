import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Reprend les variables CSS de styles.css (poudre rosée · bois de rose · prune · lilas brume).
class Pal {
  final bool isDark;
  final Color bg, card, field, text, muted, line, lineStrong;
  final Color primary, primary2, primaryText, primarySoft, onPrimary;
  final Color ring, glow, orb1, orb2, orb3, star;
  final Color danger, dangerBg, ok, okBg, navBg, toastBg, segBg, overlay;
  const Pal({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.field,
    required this.text,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.primary,
    required this.primary2,
    required this.primaryText,
    required this.primarySoft,
    required this.onPrimary,
    required this.ring,
    required this.glow,
    required this.orb1,
    required this.orb2,
    required this.orb3,
    required this.star,
    required this.danger,
    required this.dangerBg,
    required this.ok,
    required this.okBg,
    required this.navBg,
    required this.toastBg,
    required this.segBg,
    required this.overlay,
  });

  static const light = Pal(
    isDark: false,
    bg: Color(0xFFFBF4F3),
    card: Color(0xFFFFFFFF),
    field: Color(0xFFFDF8F7),
    text: Color(0xFF2C1B26),
    muted: Color(0xFF8A7580),
    line: Color.fromRGBO(120, 50, 80, .10),
    lineStrong: Color(0xFFE6D3DA),
    primary: Color(0xFFB53A69),
    primary2: Color(0xFFD2638C),
    primaryText: Color(0xFFA52F5C),
    primarySoft: Color(0xFFF9E5EC),
    onPrimary: Color(0xFFFFFFFF),
    ring: Color.fromRGBO(181, 58, 105, .16),
    glow: Color.fromRGBO(181, 58, 105, .38),
    orb1: Color.fromRGBO(244, 178, 200, .55),
    orb2: Color.fromRGBO(214, 200, 240, .55),
    orb3: Color.fromRGBO(250, 205, 180, .45),
    star: Color(0xFFE8A05A),
    danger: Color(0xFFB3263E),
    dangerBg: Color(0xFFFBE9EC),
    ok: Color(0xFF2F7A56),
    okBg: Color(0xFFE5F3EC),
    navBg: Color.fromRGBO(255, 255, 255, .82),
    toastBg: Color(0xFF2C1B26),
    segBg: Color(0xFFF3E6EA),
    overlay: Color.fromRGBO(44, 20, 34, .45),
  );

  static const dark = Pal(
    isDark: true,
    bg: Color(0xFF150E14),
    card: Color(0xFF211721),
    field: Color(0xFF2A1E2A),
    text: Color(0xFFF8EAF0),
    muted: Color(0xFFB5A0AC),
    line: Color.fromRGBO(255, 220, 235, .09),
    lineStrong: Color(0xFF3D2C39),
    primary: Color(0xFFC4487B),
    primary2: Color(0xFFDD6E97),
    primaryText: Color(0xFFF2A0BD),
    primarySoft: Color.fromRGBO(242, 160, 189, .13),
    onPrimary: Color(0xFFFFFFFF),
    ring: Color.fromRGBO(242, 160, 189, .22),
    glow: Color.fromRGBO(221, 110, 151, .30),
    orb1: Color.fromRGBO(196, 72, 123, .22),
    orb2: Color.fromRGBO(120, 90, 190, .20),
    orb3: Color.fromRGBO(230, 140, 110, .10),
    star: Color(0xFFF0B56E),
    danger: Color(0xFFE5566F),
    dangerBg: Color.fromRGBO(229, 86, 111, .13),
    ok: Color(0xFF5CC592),
    okBg: Color.fromRGBO(92, 197, 146, .13),
    navBg: Color.fromRGBO(38, 27, 38, .82),
    toastBg: Color(0xFF3A2938),
    segBg: Color(0xFF2A1E2A),
    overlay: Color.fromRGBO(8, 3, 8, .62),
  );
}

extension PalX on BuildContext {
  Pal get pal => Theme.of(this).brightness == Brightness.dark ? Pal.dark : Pal.light;
}

Color alpha(Color c, double o) => c.withAlpha((o * 255).round());

LinearGradient primaryGradient(Pal p) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [p.primary2, p.primary],
    );

/// Titres : Fraunces (serif doux). Texte : Plus Jakarta Sans.
TextStyle display(double size,
    {FontWeight w = FontWeight.w400, bool italic = false, Color? color, double? h}) {
  return GoogleFonts.fraunces(
    fontSize: size,
    fontWeight: w,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
    color: color,
    height: h,
    letterSpacing: -size * 0.01,
  );
}

TextStyle sans(double size, {FontWeight w = FontWeight.w400, Color? color, double? h}) {
  return GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: w, color: color, height: h);
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Pal.dark : Pal.light;
  final base = ThemeData(
    brightness: b,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: p.primary, brightness: b)
        .copyWith(primary: p.primary, surface: p.card),
    scaffoldBackgroundColor: p.bg,
  );
  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: p.text, displayColor: p.text),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.primary,
      selectionColor: p.primarySoft,
      selectionHandleColor: p.primary,
    ),
  );
}
