import 'package:flutter/foundation.dart';
import 'store.dart';

class Session extends ChangeNotifier {
  static final Session i = Session._();
  Session._();

  String access = '';
  String refresh = '';
  Map<String, dynamic>? user;
  bool onboarded = false;
  String themeMode = 'auto'; // auto | light | dark
  bool expired = false;

  void load() {
    access = (Store.get('mc_access') as String?) ?? '';
    refresh = (Store.get('mc_refresh') as String?) ?? '';
    final u = Store.get('mc_user');
    user = u is Map ? Map<String, dynamic>.from(u) : null;
    onboarded = Store.get('luna_onboarded') == true;
    themeMode = (Store.get('theme') as String?) ?? 'auto';
  }

  void _persist() {
    Store.put('mc_access', access);
    Store.put('mc_refresh', refresh);
    Store.put('mc_user', user);
  }

  bool get isLogged => refresh.isNotEmpty && user != null;
  bool get isAdmin => user?['role'] == 'SUPER_ADMIN';

  /// Réponse de /auth/connexion/ ou /auth/inscription/
  void setSession(Map d) {
    final j = d['jetons'] as Map?;
    access = (j?['acces'] as String?) ?? '';
    refresh = (j?['rafraichissement'] as String?) ?? '';
    final u = d['utilisateur'];
    user = u is Map ? Map<String, dynamic>.from(u) : null;
    expired = false;
    _persist();
    notifyListeners();
  }

  void setAccess(String a) {
    access = a;
    _persist();
  }

  /// Déconnexion volontaire.
  void clear() {
    access = '';
    refresh = '';
    user = null;
    expired = false;
    _persist();
    notifyListeners();
  }

  /// Session expirée : on garde l'identité pour ne pas perdre les saisies en attente.
  void expire() {
    access = '';
    refresh = '';
    expired = true;
    _persist();
    notifyListeners();
  }

  void setOnboarded() {
    onboarded = true;
    Store.put('luna_onboarded', true);
    notifyListeners();
  }

  void setTheme(String m) {
    themeMode = m;
    Store.put('theme', m);
    notifyListeners();
  }
}
