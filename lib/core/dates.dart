import 'package:intl/intl.dart';

// Toutes les dates de l'API sont au format YYYY-MM-DD (date locale de l'utilisatrice).
String _p(int n) => n.toString().padLeft(2, '0');
String iso(DateTime d) => '${d.year}-${_p(d.month)}-${_p(d.day)}';
String today() => iso(DateTime.now());
DateTime parseD(String s) {
  final p = s.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String addDays(String s, int n) {
  final d = parseD(s);
  return iso(DateTime(d.year, d.month, d.day + n));
}

/// Nombre de jours de a à b (positif si b est après a).
int diffDays(String a, String b) {
  final da = parseD(a), db = parseD(b);
  return DateTime.utc(db.year, db.month, db.day)
      .difference(DateTime.utc(da.year, da.month, da.day))
      .inDays;
}

String fmt(String? s, [String pattern = 'd MMMM y']) =>
    (s == null || s.isEmpty) ? '' : DateFormat(pattern, 'fr_FR').format(parseD(s));
String fmtShort(String? s) => fmt(s, 'd MMM');
String fmtDay(String? s) => fmt(s, 'EEEE d MMMM');
String monthKey(DateTime d) => '${d.year}-${_p(d.month)}';
String shiftMonth(String key, int n) {
  final p = key.split('-').map(int.parse).toList();
  return monthKey(DateTime(p[0], p[1] + n, 1));
}

String monthLabel(String key) {
  final p = key.split('-').map(int.parse).toList();
  final t = DateFormat('MMMM y', 'fr_FR').format(DateTime(p[0], p[1], 1));
  return t[0].toUpperCase() + t.substring(1);
}

String hhmm(String? isoDateTime) {
  if (isoDateTime == null || isoDateTime.isEmpty) return '';
  final d = DateTime.tryParse(isoDateTime);
  if (d == null) return '';
  final l = d.toLocal();
  return '${_p(l.hour)}:${_p(l.minute)}';
}

/// Affiche 28 plutôt que 28.0 ; garde une décimale sinon.
String num1(num? v) {
  if (v == null) return '';
  final r = (v * 10).round() / 10;
  return r == r.roundToDouble() ? r.round().toString() : r.toString();
}
