/// Retire les champs vides ; convertit en nombre les champs listés (comme compact() du front Vue).
Map<String, dynamic> compact(Map<String, dynamic> obj, [List<String> numeric = const []]) {
  final out = <String, dynamic>{};
  obj.forEach((k, v) {
    if (v == null) return;
    if (v is String) {
      final t = v.trim();
      if (t.isEmpty) return;
      out[k] = numeric.contains(k) ? (num.tryParse(t) ?? t) : t;
    } else {
      out[k] = v;
    }
  });
  return out;
}
