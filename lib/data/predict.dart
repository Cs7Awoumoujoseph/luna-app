import '../core/dates.dart';

typedef J = Map<String, dynamic>;

double? _mean(Iterable<num> v) => v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;

/// Calculs faits sur le téléphone à partir des données locales : ils prennent le relais
/// quand le serveur est injoignable (ou quand des saisies attendent d'être synchronisées).
class Predict {
  static List<J> asc(List<J> men) {
    final l = List<J>.from(men);
    l.sort((a, b) => (a['dateDebut'] as String).compareTo(b['dateDebut'] as String));
    return l;
  }

  static List<int> cycleLengths(List<J> menAsc) {
    final out = <int>[];
    for (var i = 1; i < menAsc.length; i++) {
      final d = diffDays(menAsc[i - 1]['dateDebut'] as String, menAsc[i]['dateDebut'] as String);
      if (d >= 10 && d <= 120) out.add(d);
    }
    return out;
  }

  static J dashboard(List<J> menstruations, J? profil, List<J> enrS, List<J> enrH) {
    final men = asc(menstruations);
    final lens = cycleLengths(men);
    final lastLens = lens.length > 6 ? lens.sublist(lens.length - 6) : lens;
    final lastMen = men.length > 6 ? men.sublist(men.length - 6) : men;
    double? avgC = _mean(lastLens);
    double? avgR = _mean(lastMen.map((m) => (m['dureeRegles'] as num)));
    String source = 'de vos cycles enregistrés';
    if (avgC == null && profil?['dureeCycleHabituelle'] != null) {
      avgC = (profil!['dureeCycleHabituelle'] as num).toDouble();
      source = 'de votre durée de cycle habituelle';
    }
    avgR ??= (profil?['dureeReglesHabituelle'] as num?)?.toDouble();

    J pred;
    if (men.isEmpty) {
      pred = {
        'predictionPossible': false,
        'message': 'Enregistrez le début de vos dernières règles pour obtenir une première estimation.',
      };
    } else if (avgC == null) {
      pred = {
        'predictionPossible': true,
        'type': 'PARTIELLE',
        'dureeReglesEstimee': (avgR ?? 5).round(),
        'messageExplicatif':
            'Enregistrez au moins deux cycles pour estimer la date de vos prochaines règles.',
      };
    } else {
      final start = addDays(men.last['dateDebut'] as String, avgC.round());
      final end = addDays(start, (avgR ?? 5).round() - 1);
      final late = diffDays(start, today());
      pred = {
        'predictionPossible': true,
        'type': 'COMPLETE',
        'dateDebutEstimee': start,
        'finReglesEstimee': end,
        'enRetardDeJours': late > 0 ? late : 0,
        'messageExplicatif':
            'Estimation calculée sur votre téléphone à partir $source (cycle moyen : ${num1(avgC)} jours). Elle peut varier.',
      };
    }

    J? derniere;
    if (men.isNotEmpty) {
      final m = men.last;
      derniere = {
        'dateDebut': m['dateDebut'],
        'finRegles': m['finRegles'],
        'dureeRegles': m['dureeRegles'],
      };
    }
    J? moyennes;
    if (avgC != null && avgR != null) {
      moyennes = {'dureeCycle': num1(avgC), 'dureeRegles': num1(avgR)};
    }
    List<J> recent(List<J> l) {
      final c = List<J>.from(l);
      c.sort((a, b) => (b['dateObservation'] as String).compareTo(a['dateObservation'] as String));
      return c.take(6).toList();
    }

    return {
      'prediction': pred,
      'derniereMenstruation': derniere,
      'moyennes': moyennes,
      'dernieresHumeurs': recent(enrH),
      'derniersSymptomes': recent(enrS),
    };
  }

  static String? _cutoff(String periode) {
    switch (periode) {
      case '1M':
        return addDays(today(), -30);
      case '3M':
        return addDays(today(), -90);
      case '6M':
        return addDays(today(), -180);
      default:
        return null;
    }
  }

  static J cycles(List<J> menstruations, String periode) {
    final men = asc(menstruations);
    final cut = _cutoff(periode);
    final list = <J>[];
    final regles = <num>[];
    for (var i = 0; i < men.length - 1; i++) {
      final d = diffDays(men[i]['dateDebut'] as String, men[i + 1]['dateDebut'] as String);
      final debut = men[i]['dateDebut'] as String;
      if (cut != null && debut.compareTo(cut) < 0) continue;
      list.add({'menstruationId': men[i]['id'], 'dateDebut': debut, 'dureeCycle': d});
      regles.add(men[i]['dureeRegles'] as num);
    }
    if (list.isEmpty) {
      return {'cycles': [], 'message': 'Pas assez de cycles terminés sur cette période.'};
    }
    return {
      'cycles': list,
      'moyennes': {
        'dureeCycle': num1(_mean(list.map((c) => c['dureeCycle'] as num))),
        'dureeRegles': num1(_mean(regles)),
      },
    };
  }

  /// Regroupe des enregistrements (symptômes, humeurs, manifestations) par élément du catalogue.
  static List<J> grouped(List<J> enr, String key, String periode) {
    final cut = _cutoff(periode);
    final groups = <String, List<J>>{};
    final items = <String, J>{};
    for (final e in enr) {
      final date = e['dateObservation'] as String;
      if (cut != null && date.compareTo(cut) < 0) continue;
      final it = e[key];
      if (it is! Map) continue;
      final id = '${it['id']}';
      items[id] = Map<String, dynamic>.from(it);
      groups.putIfAbsent(id, () => []).add(e);
    }
    final out = <J>[];
    groups.forEach((id, l) {
      l.sort((a, b) => (a['dateObservation'] as String).compareTo(b['dateObservation'] as String));
      final avg = _mean(l.map((e) => (e['intensite'] as num))) ?? 0;
      out.add({
        key: items[id],
        'frequence': l.length,
        'intensiteMoyenne': num1(avg),
        'evolution': l
            .map((e) => {'dateObservation': e['dateObservation'], 'intensite': e['intensite']})
            .toList(),
      });
    });
    out.sort((a, b) => (b['frequence'] as int).compareTo(a['frequence'] as int));
    return out;
  }
}
