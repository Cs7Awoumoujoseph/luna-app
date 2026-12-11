import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Petite base locale JSON (un fichier dans le stockage privé de l'application).
/// Elle conserve la session, les préférences, le miroir des données et la file
/// d'attente des saisies faites hors ligne.
class Store {
  static late File _file;
  static Map<String, dynamic> _m = {};
  static Timer? _t;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/luna_store.json');
    try {
      if (await _file.exists()) {
        final d = jsonDecode(await _file.readAsString());
        if (d is Map) _m = Map<String, dynamic>.from(d);
      }
    } catch (_) {
      _m = {};
    }
  }

  static dynamic get(String k) => _m[k];

  static void put(String k, dynamic v) {
    if (v == null) {
      _m.remove(k);
    } else {
      _m[k] = v;
    }
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 250), flush);
  }

  static Future<void> flush() async {
    try {
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsString(jsonEncode(_m));
      await tmp.rename(_file.path);
    } catch (_) {}
  }

  /// Efface tout sauf les clés données (ex. préférences d'apparence).
  static void wipe({List<String> keep = const []}) {
    final saved = {for (final k in keep) if (_m.containsKey(k)) k: _m[k]};
    _m = saved;
    _t?.cancel();
    flush();
  }
}
