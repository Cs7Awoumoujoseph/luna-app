import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../core/dates.dart';
import 'api.dart';
import 'predict.dart';
export 'predict.dart' show J;
import 'session.dart';
import 'store.dart';

J _m(dynamic x) => x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};
List<J> _ml(dynamic x) => x is List ? x.map((e) => _m(e)).toList() : <J>[];
bool _isLocal(String id) => id.startsWith('local-');

/// Dépôt « hors ligne d'abord » :
///  - l'interface lit toujours le miroir local (instantané, fonctionne sans réseau) ;
///  - chaque saisie modifie le miroir tout de suite puis part dans une file d'attente ;
///  - la file est envoyée au serveur dès que possible, puis le miroir est rafraîchi.
class Repo extends ChangeNotifier {
  static final Repo i = Repo._();
  Repo._();

  // ---- Miroir local ----
  J? profil;
  List<J> menstruations = []; // triées de la plus récente à la plus ancienne
  List<J> symptomes = [], humeurs = [], manifestations = [];
  List<J> enrS = [], enrH = [], sopkObs = [];
  J? sopk; // null = jamais déclaré
  J? dash; // dernier tableau de bord calculé par le serveur
  bool dashStale = true;
  List<J> outbox = [];
  Map<String, String> idMap = {};
  Map<String, dynamic> _cache = {};
  String? owner;
  String? lastSync;
  int seq = 0;
  int _rev = 0;

  // ---- État ----
  bool online = true;
  bool syncing = false;
  final Map<int, String> failed = {};
  final Set<int> _waiting = {};
  void Function(String message)? onSyncError;

  bool get hasPending => outbox.isNotEmpty;
  void touch() => notifyListeners();

  void init() {
    profil = Store.get('r_profil') is Map ? _m(Store.get('r_profil')) : null;
    menstruations = _ml(Store.get('r_men'));
    symptomes = _ml(Store.get('r_sym'));
    humeurs = _ml(Store.get('r_hum'));
    manifestations = _ml(Store.get('r_man'));
    enrS = _ml(Store.get('r_enrS'));
    enrH = _ml(Store.get('r_enrH'));
    sopkObs = _ml(Store.get('r_obs'));
    sopk = Store.get('r_sopk') is Map ? _m(Store.get('r_sopk')) : null;
    dash = Store.get('r_dash') is Map ? _m(Store.get('r_dash')) : null;
    dashStale = Store.get('r_dashStale') != false;
    outbox = _ml(Store.get('r_out'));
    final im = Store.get('r_idmap');
    idMap = im is Map ? im.map((k, v) => MapEntry('$k', '$v')) : {};
    final c = Store.get('r_cache');
    _cache = c is Map ? Map<String, dynamic>.from(c) : {};
    owner = Store.get('r_owner') as String?;
    lastSync = Store.get('r_last') as String?;
    seq = (Store.get('r_seq') as int?) ?? 0;
    _normalizeMen();
  }

  void _save() {
    Store.put('r_profil', profil);
    Store.put('r_men', menstruations);
    Store.put('r_sym', symptomes);
    Store.put('r_hum', humeurs);
    Store.put('r_man', manifestations);
    Store.put('r_enrS', enrS);
    Store.put('r_enrH', enrH);
    Store.put('r_obs', sopkObs);
    Store.put('r_sopk', sopk);
    Store.put('r_dash', dash);
    Store.put('r_dashStale', dashStale);
    Store.put('r_out', outbox);
    Store.put('r_idmap', idMap);
    Store.put('r_cache', _cache);
    Store.put('r_owner', owner);
    Store.put('r_last', lastSync);
    Store.put('r_seq', seq);
  }

  void resetData() {
    profil = null;
    menstruations = [];
    symptomes = [];
    humeurs = [];
    manifestations = [];
    enrS = [];
    enrH = [];
    sopkObs = [];
    sopk = null;
    dash = null;
    dashStale = true;
    outbox = [];
    idMap = {};
    _cache = {};
    lastSync = null;
    failed.clear();
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------- connexion réseau
  StreamSubscription? _sub;
  Timer? _timer;
  DateTime? _lastPull;

  Future<void> start() async {
    try {
      final r = await Connectivity().checkConnectivity();
      online = !r.contains(ConnectivityResult.none);
    } catch (_) {}
    _sub?.cancel();
    _sub = Connectivity().onConnectivityChanged.listen((r) {
      final on = !r.contains(ConnectivityResult.none);
      if (on != online) {
        online = on;
        notifyListeners();
      }
      if (on) sync();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (Session.i.isLogged && outbox.isNotEmpty) flush();
    });
  }

  void _setOnline(bool v) {
    if (online != v) {
      online = v;
      notifyListeners();
    }
  }

  /// À appeler au démarrage, au retour au premier plan et au retour du réseau.
  Future<void> sync({bool force = false}) async {
    if (!Session.i.isLogged) return;
    if (!force &&
        outbox.isEmpty &&
        _lastPull != null &&
        DateTime.now().difference(_lastPull!) < const Duration(minutes: 2)) {
      return;
    }
    await flush();
  }

  // ---------------------------------------------------------------- envoi de la file d'attente
  Future<void>? _fl;
  Future<void> flush() {
    if (!Session.i.isLogged) return Future.value();
    return _fl ??= _doFlush().whenComplete(() {
      _fl = null;
      syncing = false;
      notifyListeners();
    });
  }

  Future<void> _doFlush() async {
    syncing = true;
    notifyListeners();
    for (var guard = 0; guard < 5; guard++) {
      final stopped = await _drain();
      if (stopped) return;
      if (outbox.isEmpty) await pull();
      if (outbox.isEmpty) return;
    }
  }

  String _rid(dynamic id) {
    final s = '$id';
    if (_isLocal(s)) {
      final r = idMap[s];
      if (r == null) throw ApiError(404, 'LOCAL', 'Élément local introuvable.');
      return r;
    }
    return s;
  }

  Future<dynamic> _send(J op) {
    final b = op['b'];
    switch (op['t']) {
      case 'men.add':
        return Api.post('/menstruations/', b);
      case 'men.upd':
        return Api.patch('/menstruations/${_rid(op['ref'])}/', b);
      case 'men.del':
        return Api.delete('/menstruations/${_rid(op['ref'])}/');
      case 'flux.add':
        return Api.post('/menstruations/${_rid(op['ref'])}/flux/', b);
      case 'flux.upd':
        return Api.patch('/flux/${_rid(op['ref'])}/', b);
      case 'flux.del':
        return Api.delete('/flux/${_rid(op['ref'])}/');
      case 'enr.add':
        return Api.post('/enregistrements-${op['k']}s/', b);
      case 'enr.del':
        return Api.delete('/enregistrements-${op['k']}s/${_rid(op['ref'])}/');
      case 'obs.add':
        return Api.post('/sopk/observations/', b);
      case 'obs.del':
        return Api.delete('/sopk/observations/${_rid(op['ref'])}/');
      case 'profil.upd':
        return Api.patch('/profil/', b);
    }
    return Future.value(null);
  }

  /// Envoie les opérations dans l'ordre. Renvoie true si on doit s'arrêter (réseau, serveur, session).
  Future<bool> _drain() async {
    while (outbox.isNotEmpty) {
      final op = outbox.first;
      try {
        final res = await _send(op);
        outbox.removeAt(0);
        final tmp = op['tmp'];
        if (tmp != null && res is Map && res['id'] != null) idMap['$tmp'] = '${res['id']}';
        _setOnline(true);
        _save();
      } on ApiError catch (e) {
        if (e.isNetwork || e.status >= 500 || e.status == 429) {
          if (e.isNetwork) _setOnline(false);
          return true;
        }
        if (e.status == 401) return true;
        // Refus du serveur (validation, conflit…) : on abandonne cette saisie et on restaure l'état serveur.
        outbox.removeAt(0);
        final msg = errorMessage(e);
        failed[op['n'] as int] = msg;
        final tmp = op['tmp'];
        if (tmp != null) _purge('$tmp');
        if (!_waiting.contains(op['n'])) onSyncError?.call(msg);
        _save();
      }
    }
    if (outbox.isEmpty) idMap = {};
    return false;
  }

  // ---------------------------------------------------------------- téléchargement
  Future<List<J>> _all(String path, {Map<String, dynamic>? params}) async {
    final out = <J>[];
    for (var page = 1; page <= 12; page++) {
      final d = await Api.get(path, params: {'pageSize': 100, 'page': page, ...?params});
      if (d is Map) {
        out.addAll(_ml(d['results']));
        if (d['next'] == null) break;
      } else if (d is List) {
        out.addAll(_ml(d));
        break;
      } else {
        break;
      }
    }
    return out;
  }

  Future<void> pull() async {
    if (!Session.i.isLogged || outbox.isNotEmpty) return;
    final rev = _rev;
    var net = false;
    Future<T?> t<T>(Future<T> Function() f) async {
      try {
        return await f();
      } on ApiError catch (e) {
        if (e.isNetwork || e.status >= 500) net = true;
        return null;
      }
    }

    final since = addDays(today(), -365);
    final r = await Future.wait<dynamic>([
      t(() => Api.get('/profil/')),
      t(() => _all('/catalogues/symptomes/')),
      t(() => _all('/catalogues/humeurs/')),
      t(() => _all('/menstruations/')),
      t(() => _all('/enregistrements-symptomes/', params: {'dateMin': since})),
      t(() => _all('/enregistrements-humeurs/', params: {'dateMin': since})),
      t(() async {
        try {
          return await Api.get('/sopk/');
        } on ApiError catch (e) {
          if (e.status == 404) return <String, dynamic>{'_none': true};
          rethrow;
        }
      }),
      t(() => Api.get('/statistiques/tableau-de-bord/')),
    ]);
    if (outbox.isNotEmpty || rev != _rev) return; // une saisie a eu lieu pendant le téléchargement

    if (r[0] != null) profil = _m(r[0]);
    if (r[1] != null) symptomes = r[1] as List<J>;
    if (r[2] != null) humeurs = r[2] as List<J>;
    if (r[3] != null) {
      final old = {for (final m in menstruations) '${m['id']}': m['flux']};
      final fresh = r[3] as List<J>;
      for (final m in fresh) {
        if (m['flux'] == null && old['${m['id']}'] != null) m['flux'] = old['${m['id']}'];
      }
      menstruations = fresh;
      _normalizeMen();
      // Détail (avec les flux) des règles les plus récentes, utile hors ligne.
      for (final m in menstruations.take(4)) {
        final d = await t(() => Api.get('/menstruations/${m['id']}/'));
        if (d is Map && rev == _rev && outbox.isEmpty) m['flux'] = d['flux'] ?? [];
      }
    }
    if (r[4] != null) enrS = r[4] as List<J>;
    if (r[5] != null) enrH = r[5] as List<J>;
    if (r[6] != null) {
      final s = _m(r[6]);
      if (s['_none'] == true) {
        sopk = null;
        sopkObs = [];
      } else {
        sopk = s;
        if (s['actif'] == true) {
          final m = await t(() => _all('/catalogues/manifestations-sopk/'));
          final o = await t(() => _all('/sopk/observations/'));
          if (m != null) manifestations = m;
          if (o != null) sopkObs = o;
        }
      }
    }
    if (r[7] != null) {
      dash = _m(r[7]);
      dashStale = false;
    }
    if (net) {
      _setOnline(false);
    } else {
      _setOnline(true);
      lastSync = DateTime.now().toIso8601String();
      _lastPull = DateTime.now();
    }
    _save();
    notifyListeners();
    if (!net) unawaited(_prefetchContent());
  }

  /// Précharge la première page d'articles pour pouvoir les lire hors ligne.
  Future<void> _prefetchContent() async {
    try {
      await cachedGet('/categories/', params: {'pageSize': 100});
      final d = await cachedGet('/contenus/', params: {'page': 1, 'pageSize': 10});
      final res = d is Map ? d['results'] : null;
      if (res is List) {
        for (final a in res.take(10)) {
          await cachedGet('/contenus/${(a as Map)['id']}/');
        }
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------- lectures en cache (articles, conversations…)
  String _key(String path, Map<String, dynamic>? params) {
    final q = <String>[];
    if (params != null) {
      final keys = params.keys.toList()..sort();
      for (final k in keys) {
        final v = params[k];
        if (v != null && v.toString().isNotEmpty) q.add('$k=$v');
      }
    }
    return q.isEmpty ? path : '$path?${q.join('&')}';
  }

  Future<dynamic> cachedGet(String path, {Map<String, dynamic>? params}) async {
    final key = _key(path, params);
    try {
      final d = await Api.get(path, params: params);
      _cache.remove(key);
      _cache[key] = d;
      while (_cache.length > 80) {
        _cache.remove(_cache.keys.first);
      }
      Store.put('r_cache', _cache);
      _setOnline(true);
      return d;
    } on ApiError catch (e) {
      if ((e.isNetwork || e.status >= 500) && _cache.containsKey(key)) {
        if (e.isNetwork) _setOnline(false);
        return _cache[key];
      }
      rethrow;
    }
  }

  /// Retire du cache les entrées dont la clé commence par ce préfixe (après une modification en ligne).
  void dropCache(String prefix) {
    _cache.removeWhere((k, _) => k.startsWith(prefix));
    Store.put('r_cache', _cache);
  }

  // ---------------------------------------------------------------- lectures locales
  J dashboard() => (!dashStale && dash != null)
      ? dash!
      : Predict.dashboard(menstruations, profil, enrS, enrH);

  J? menById(String id) => menstruations.where((m) => '${m['id']}' == id).firstOrNull;

  Future<J?> stats(String kind, String periode) async {
    if (outbox.isEmpty) {
      try {
        final d = await Api.get('/statistiques/$kind/', params: {'periode': periode});
        _setOnline(true);
        return _m(d);
      } on ApiError catch (e) {
        if (!(e.isNetwork || e.status >= 500)) {
          if (kind == 'sopk') return null; // 403 sans suivi actif
          rethrow;
        }
      }
    }
    switch (kind) {
      case 'cycles':
        return Predict.cycles(menstruations, periode);
      case 'symptomes':
        final l = Predict.grouped(enrS, 'symptome', periode);
        return l.isEmpty
            ? {'symptomes': [], 'message': 'Aucun symptôme enregistré sur cette période.'}
            : {'symptomes': l};
      case 'humeurs':
        final l = Predict.grouped(enrH, 'humeur', periode);
        return l.isEmpty
            ? {'humeurs': [], 'message': 'Aucune humeur enregistrée sur cette période.'}
            : {'humeurs': l};
      case 'sopk':
        if (sopk == null || sopk!['actif'] != true) return null;
        final l = Predict.grouped(sopkObs, 'manifestation', periode);
        return l.isEmpty
            ? {'manifestations': [], 'message': 'Aucune observation sur cette période.'}
            : {'manifestations': l};
    }
    return null;
  }

  // ---------------------------------------------------------------- écritures (hors ligne possible)
  String _tmp() => 'local-${++seq}';

  int _enq(String t, {String? ref, String? tmp, dynamic b, String? k}) {
    final n = ++seq;
    outbox.add({'n': n, 't': t, if (ref != null) 'ref': ref, if (tmp != null) 'tmp': tmp, if (b != null) 'b': b, if (k != null) 'k': k});
    return n;
  }

  J? _opByTmp(String tmp) => outbox.where((o) => o['tmp'] == tmp).firstOrNull;

  /// Retire de la file toute opération qui concerne un élément qui n'existe pas encore côté serveur.
  void _purge(String tmp) {
    outbox.removeWhere((o) => o['tmp'] == tmp || o['ref'] == tmp);
  }

  Future<bool> _commit(int n, {bool wait = false}) async {
    _rev++;
    dashStale = true;
    _save();
    notifyListeners();
    if (wait) {
      _waiting.add(n);
      try {
        await flush();
      } finally {
        _waiting.remove(n);
      }
      final msg = failed.remove(n);
      if (msg != null) throw ApiError(400, null, msg);
      return !outbox.any((o) => o['n'] == n);
    }
    unawaited(flush());
    return false;
  }

  void _normalizeMen() {
    menstruations.sort((a, b) => (b['dateDebut'] as String).compareTo(a['dateDebut'] as String));
    for (var i = 0; i < menstruations.length; i++) {
      // Le cycle se termine la veille des règles suivantes.
      menstruations[i]['dateFin'] = i == 0
          ? null
          : addDays(menstruations[i - 1]['dateDebut'] as String, -1);
    }
  }

  void _checkMen(String dateDebut, int duree, {String? exceptId}) {
    if (dateDebut.compareTo(today()) > 0) {
      throw ApiError(400, 'VALIDATION_ERROR', 'La date de début ne peut pas être dans le futur.');
    }
    if (duree < 1 || duree > 15) {
      throw ApiError(400, 'VALIDATION_ERROR', 'La durée des règles doit être comprise entre 1 et 15 jours.');
    }
    if (menstruations.any((m) => m['dateDebut'] == dateDebut && '${m['id']}' != exceptId)) {
      throw ApiError(400, 'VALIDATION_ERROR', 'Des règles sont déjà enregistrées à cette date.');
    }
  }

  /// Renvoie true si la saisie est déjà synchronisée, false si elle attend le retour du réseau.
  Future<bool> addMenstruation(String dateDebut, int duree) async {
    _checkMen(dateDebut, duree);
    final tmp = _tmp();
    menstruations.add({
      'id': tmp,
      'dateDebut': dateDebut,
      'dureeRegles': duree,
      'finRegles': addDays(dateDebut, duree - 1),
      'dateFin': null,
      'flux': <dynamic>[],
    });
    _normalizeMen();
    final n = _enq('men.add', tmp: tmp, b: {'dateDebut': dateDebut, 'dureeRegles': duree});
    return _commit(n, wait: true);
  }

  Future<bool> updateMenstruation(String id, String dateDebut, int duree) async {
    final m = menById(id);
    if (m == null) throw ApiError(404, null, 'Règles introuvables.');
    _checkMen(dateDebut, duree, exceptId: id);
    m['dateDebut'] = dateDebut;
    m['dureeRegles'] = duree;
    m['finRegles'] = addDays(dateDebut, duree - 1);
    _normalizeMen();
    final body = <String, dynamic>{'dateDebut': dateDebut, 'dureeRegles': duree};
    final pending = _opByTmp(id);
    int n;
    if (pending != null) {
      pending['b'] = body;
      n = pending['n'] as int;
    } else {
      n = _enq('men.upd', ref: id, b: body);
    }
    return _commit(n, wait: true);
  }

  Future<bool> removeMenstruation(String id) async {
    if (menstruations.isEmpty || '${menstruations.first['id']}' != id) {
      throw ApiError(400, 'VALIDATION_ERROR', 'Seule la menstruation la plus récente peut être supprimée.');
    }
    menstruations.removeWhere((m) => '${m['id']}' == id);
    _normalizeMen();
    if (_isLocal(id)) {
      _purge(id);
      return _commit(0);
    }
    final n = _enq('men.del', ref: id);
    return _commit(n, wait: true);
  }

  List<J> fluxOf(J m) => ((m['flux'] as List?) ?? []).cast<J>();

  Future<void> setFlux(String menId, String date, String v) async {
    final m = menById(menId);
    if (m == null) return;
    final fl = fluxOf(m);
    final ex = fl.where((f) => f['dateObservation'] == date).firstOrNull;
    int n;
    if (ex != null && ex['abondance'] == v) {
      fl.remove(ex);
      m['flux'] = fl;
      final fid = '${ex['id']}';
      if (_isLocal(fid)) {
        _purge(fid);
        n = 0;
      } else {
        n = _enq('flux.del', ref: fid);
      }
    } else if (ex != null) {
      ex['abondance'] = v;
      final fid = '${ex['id']}';
      final pending = _opByTmp(fid);
      if (pending != null) {
        (pending['b'] as Map)['abondance'] = v;
        n = pending['n'] as int;
      } else {
        n = _enq('flux.upd', ref: fid, b: <String, dynamic>{'abondance': v});
      }
    } else {
      final tmp = _tmp();
      fl.add({'id': tmp, 'dateObservation': date, 'abondance': v});
      m['flux'] = fl;
      n = _enq('flux.add', ref: menId, tmp: tmp, b: <String, dynamic>{'dateObservation': date, 'abondance': v});
    }
    await _commit(n);
  }

  Future<void> removeFlux(String menId, J f) async {
    final m = menById(menId);
    if (m == null) return;
    final fl = fluxOf(m);
    fl.removeWhere((x) => '${x['id']}' == '${f['id']}');
    m['flux'] = fl;
    final fid = '${f['id']}';
    int n = 0;
    if (_isLocal(fid)) {
      _purge(fid);
    } else {
      n = _enq('flux.del', ref: fid);
    }
    await _commit(n);
  }

  /// Un appui = enregistré ; même note = retirée ; autre note = mise à jour (même jour, même élément).
  Future<void> setIntensity(String kind, J item, String date, int note) async {
    final list = kind == 'humeur' ? enrH : enrS;
    final iid = '${item['id']}';
    final ex = list
        .where((e) => '${(e[kind] as Map)['id']}' == iid && e['dateObservation'] == date)
        .firstOrNull;
    final body = {kind: item['id'], 'dateObservation': date, 'intensite': note};
    int n;
    if (ex != null && ex['intensite'] == note) {
      list.remove(ex);
      final eid = '${ex['id']}';
      if (_isLocal(eid)) {
        _purge(eid);
        n = 0;
      } else {
        n = _enq('enr.del', ref: eid, k: kind);
      }
    } else if (ex != null) {
      ex['intensite'] = note;
      final eid = '${ex['id']}';
      final pending = _opByTmp(eid);
      if (pending != null) {
        (pending['b'] as Map)['intensite'] = note;
        n = pending['n'] as int;
      } else {
        n = _enq('enr.add', k: kind, b: body); // le serveur met à jour (même jour, même élément)
      }
    } else {
      final tmp = _tmp();
      list.add({
        'id': tmp,
        kind: {'id': item['id'], 'nom': item['nom']},
        'dateObservation': date,
        'intensite': note,
      });
      n = _enq('enr.add', k: kind, tmp: tmp, b: body);
    }
    await _commit(n);
  }

  Future<void> addObservation(J manif, String date, int intensite, String zones) async {
    final tmp = _tmp();
    sopkObs.insert(0, {
      'id': tmp,
      'manifestation': {'id': manif['id'], 'nom': manif['nom']},
      'dateObservation': date,
      'intensite': intensite,
      if (zones.isNotEmpty) 'zonesConcernees': zones,
    });
    final n = _enq('obs.add', tmp: tmp, b: {
      'manifestation': manif['id'],
      'dateObservation': date,
      'intensite': intensite,
      if (zones.isNotEmpty) 'zonesConcernees': zones,
    });
    await _commit(n);
  }

  Future<void> removeObservation(J o) async {
    final id = '${o['id']}';
    sopkObs.removeWhere((x) => '${x['id']}' == id);
    int n = 0;
    if (_isLocal(id)) {
      _purge(id);
    } else {
      n = _enq('obs.del', ref: id);
    }
    await _commit(n);
  }

  Future<bool> updateProfil(Map<String, dynamic> body) async {
    profil = {...?profil, ...body};
    final pending = outbox.where((o) => o['t'] == 'profil.upd').firstOrNull;
    int n;
    if (pending != null) {
      (pending['b'] as Map).addAll(body);
      n = pending['n'] as int;
    } else {
      n = _enq('profil.upd', b: Map<String, dynamic>.from(body));
    }
    return _commit(n, wait: true);
  }

  // ---------------------------------------------------------------- session
  /// Après une connexion ou une inscription réussie.
  Future<void> onAuth(Map data) async {
    final uid = '${(data['utilisateur'] as Map?)?['id']}';
    if (owner != null && owner != uid) resetData();
    owner = uid;
    Store.put('r_owner', owner);
    Session.i.setSession(data);
    await pull().timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  Future<void> logout() async {
    try {
      await Api.post('/auth/deconnexion/', {'rafraichissement': Session.i.refresh});
    } catch (_) {}
    Session.i.clear();
    resetData();
    owner = null;
    Store.wipe(keep: ['theme', 'luna_onboarded']);
    notifyListeners();
  }

  /// Après suppression du compte ou déconnexion côté serveur.
  void wipeLocal() {
    Session.i.clear();
    resetData();
    owner = null;
    Store.wipe(keep: ['theme', 'luna_onboarded']);
  }
}
