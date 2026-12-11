import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import 'session.dart';

class ApiError implements Exception {
  final int status; // 0 = réseau injoignable
  final String? code;
  final String message;
  final Map? details;
  ApiError(this.status, this.code, this.message, [this.details]);
  bool get isNetwork => status == 0;
  @override
  String toString() => message;
}

/// Message lisible (même logique que errorMessage() du front Vue).
String errorMessage(Object? e) {
  if (e == null) return '';
  if (e is! ApiError) return 'Une erreur est survenue.';
  var m = e.message;
  if (e.code == 'VALIDATION_ERROR' && e.details != null) {
    final lines = <String>[];
    void walk(dynamic v) {
      if (v is String) {
        lines.add(v);
      } else if (v is Iterable) {
        v.forEach(walk);
      } else if (v is Map) {
        v.values.forEach(walk);
      }
    }

    e.details!.forEach((k, v) {
      if (k != 'fluxHorsPeriode') walk(v);
    });
    if (lines.isNotEmpty) m = lines.join(' ');
  }
  final hors = e.details?['fluxHorsPeriode'];
  if (hors is List && hors.isNotEmpty) {
    m += ' Flux concernés : ${hors.map((x) => x is String ? x : (x as Map)['dateObservation']).join(', ')}.';
  }
  return m;
}

class Api {
  static final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 60); // Render peut mettre du temps à se réveiller
  static Future<bool>? _refreshing;

  static Future<bool> _refresh() {
    return _refreshing ??= () async {
      try {
        final res = await _raw('POST', '/auth/rafraichir/',
            body: {'rafraichissement': Session.i.refresh}, auth: false);
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final d = jsonDecode(utf8.decode(res.bodyBytes));
          Session.i.setAccess(d['acces'] as String);
          return true;
        }
        if (res.statusCode >= 500) {
          throw ApiError(0, 'RESEAU', 'Le serveur est momentanément indisponible.');
        }
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }

  static Future<http.Response> _raw(String method, String path,
      {dynamic body, Map<String, dynamic>? params, bool auth = true}) async {
    var uri = Uri.parse('$kApiBase$path');
    if (params != null) {
      final q = <String, String>{};
      params.forEach((k, v) {
        if (v != null && v.toString().isNotEmpty) q[k] = v.toString();
      });
      if (q.isNotEmpty) uri = uri.replace(queryParameters: q);
    }
    final req = http.Request(method, uri);
    req.headers['Accept'] = 'application/json';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    if (auth && Session.i.access.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer ${Session.i.access}';
    }
    try {
      final streamed = await _client.send(req).timeout(_timeout);
      return await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiError(0, 'RESEAU', 'Le serveur met trop de temps à répondre. Réessayez.');
    } catch (_) {
      throw ApiError(0, 'RESEAU', 'Impossible de joindre le serveur. Vérifiez votre connexion.');
    }
  }

  static Future<dynamic> request(String method, String path,
      {dynamic body, Map<String, dynamic>? params, bool auth = true, bool retry = true}) async {
    final res = await _raw(method, path, body: body, params: params, auth: auth);

    if (res.statusCode == 401 && auth && retry && Session.i.refresh.isNotEmpty) {
      if (await _refresh()) {
        return request(method, path, body: body, params: params, auth: auth, retry: false);
      }
      Session.i.expire();
    }

    final text = utf8.decode(res.bodyBytes, allowMalformed: true);
    dynamic data;
    if (text.isNotEmpty) {
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final b = data is Map ? data : null;
      throw ApiError(
        res.statusCode,
        b?['code'] as String?,
        (b?['message'] as String?) ?? 'Une erreur est survenue.',
        b?['details'] is Map ? b!['details'] as Map : null,
      );
    }
    return data;
  }

  static Future<dynamic> get(String p, {Map<String, dynamic>? params}) =>
      request('GET', p, params: params);
  static Future<dynamic> post(String p, [dynamic body, bool auth = true]) =>
      request('POST', p, body: body ?? <String, dynamic>{}, auth: auth);
  static Future<dynamic> patch(String p, dynamic body) => request('PATCH', p, body: body);
  static Future<dynamic> delete(String p, [dynamic body]) => request('DELETE', p, body: body);
}
