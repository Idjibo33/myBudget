import 'dart:convert';

import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';

/// Préférences locales des rappels (stockées dans `parametres_table`).
///
/// Tous les rappels sont désactivés par défaut afin de ne jamais demander
/// de permission système au démarrage.
class PreferencesRappels {
  static const int heureParDefaut = 20;
  static const int minuteParDefaut = 0;
  static const int jourSemaineParDefaut = DateTime.sunday;
  static const int jourMoisParDefaut = 1;

  final bool saisieActive;
  final FrequenceRappel frequence;
  final int heure;
  final int minute;

  /// Jour de la semaine ISO (`DateTime.monday` = 1 .. `DateTime.sunday` = 7).
  final int jourSemaine;

  /// Jour du mois (1..31), ramené au dernier jour du mois si besoin.
  final int jourMois;

  /// Active les rappels automatiques J-7 et J-1 avant l'échéance des objectifs
  /// d'épargne ayant une date cible.
  final bool echeancesEpargneActives;

  const PreferencesRappels({
    this.saisieActive = false,
    this.frequence = FrequenceRappel.quotidien,
    this.heure = heureParDefaut,
    this.minute = minuteParDefaut,
    this.jourSemaine = jourSemaineParDefaut,
    this.jourMois = jourMoisParDefaut,
    this.echeancesEpargneActives = false,
  });

  bool get estAuMoinsUnRappelActif => saisieActive || echeancesEpargneActives;

  String get heureFormatee =>
      '${heure.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Résumé lisible affiché sous le réglage de rappel de saisie.
  String resumeSaisie() => switch (frequence) {
    FrequenceRappel.quotidien => 'Tous les jours à $heureFormatee',
    FrequenceRappel.hebdomadaire =>
      'Chaque ${nomJourSemaine(jourSemaine).toLowerCase()} à $heureFormatee',
    FrequenceRappel.mensuel =>
      'Le ${jourMois == 1 ? '1er' : '$jourMois'} du mois à $heureFormatee',
  };

  static String nomJourSemaine(int jour) => switch (jour) {
    DateTime.monday => 'Lundi',
    DateTime.tuesday => 'Mardi',
    DateTime.wednesday => 'Mercredi',
    DateTime.thursday => 'Jeudi',
    DateTime.friday => 'Vendredi',
    DateTime.saturday => 'Samedi',
    DateTime.sunday => 'Dimanche',
    _ => 'Dimanche',
  };

  PreferencesRappels copyWith({
    bool? saisieActive,
    FrequenceRappel? frequence,
    int? heure,
    int? minute,
    int? jourSemaine,
    int? jourMois,
    bool? echeancesEpargneActives,
  }) {
    return PreferencesRappels(
      saisieActive: saisieActive ?? this.saisieActive,
      frequence: frequence ?? this.frequence,
      heure: (heure ?? this.heure).clamp(0, 23),
      minute: (minute ?? this.minute).clamp(0, 59),
      jourSemaine: (jourSemaine ?? this.jourSemaine).clamp(1, 7),
      jourMois: (jourMois ?? this.jourMois).clamp(1, 31),
      echeancesEpargneActives:
          echeancesEpargneActives ?? this.echeancesEpargneActives,
    );
  }

  Map<String, Object?> toJson() => {
    'saisieActive': saisieActive,
    'frequence': frequence.code,
    'heure': heure,
    'minute': minute,
    'jourSemaine': jourSemaine,
    'jourMois': jourMois,
    'echeancesEpargneActives': echeancesEpargneActives,
  };

  String toJsonString() => jsonEncode(toJson());

  factory PreferencesRappels.fromJson(Map<String, dynamic> json) {
    final int heure = _lireEntier(json['heure'], heureParDefaut).clamp(0, 23);
    final int minute = _lireEntier(
      json['minute'],
      minuteParDefaut,
    ).clamp(0, 59);
    final int jourSemaine = _lireEntier(
      json['jourSemaine'],
      jourSemaineParDefaut,
    ).clamp(1, 7);
    final int jourMois = _lireEntier(
      json['jourMois'],
      jourMoisParDefaut,
    ).clamp(1, 31);

    return PreferencesRappels(
      saisieActive: json['saisieActive'] == true,
      frequence: FrequenceRappel.depuisCode(json['frequence'] as String?),
      heure: heure,
      minute: minute,
      jourSemaine: jourSemaine,
      jourMois: jourMois,
      echeancesEpargneActives: json['echeancesEpargneActives'] == true,
    );
  }

  static PreferencesRappels depuisJsonBrut(String? brut) {
    if (brut == null || brut.trim().isEmpty) {
      return const PreferencesRappels();
    }
    try {
      final Object? decode = jsonDecode(brut);
      if (decode is Map<String, dynamic>) {
        return PreferencesRappels.fromJson(decode);
      }
    } catch (_) {
      // Préférence corrompue : on retombe proprement sur les valeurs par défaut.
    }
    return const PreferencesRappels();
  }

  static int _lireEntier(Object? valeur, int defaut) {
    if (valeur is int) return valeur;
    if (valeur is num) return valeur.toInt();
    return defaut;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreferencesRappels &&
          saisieActive == other.saisieActive &&
          frequence == other.frequence &&
          heure == other.heure &&
          minute == other.minute &&
          jourSemaine == other.jourSemaine &&
          jourMois == other.jourMois &&
          echeancesEpargneActives == other.echeancesEpargneActives;

  @override
  int get hashCode => Object.hash(
    saisieActive,
    frequence,
    heure,
    minute,
    jourSemaine,
    jourMois,
    echeancesEpargneActives,
  );
}

/// État explicite de la permission de notifications locales.
sealed class EtatPermissionRappels {
  const EtatPermissionRappels();
}

/// Permission non encore demandée (état initial).
final class PermissionRappelsInconnue extends EtatPermissionRappels {
  const PermissionRappelsInconnue();
}

/// Permission accordée par le système.
final class PermissionRappelsAccordee extends EtatPermissionRappels {
  const PermissionRappelsAccordee();
}

enum TypeRappel { saisie, epargne }

/// Permission refusée lors d'une tentative d'activation.
final class PermissionRappelsRefusee extends EtatPermissionRappels {
  const PermissionRappelsRefusee([this.activationsEnAttente = const {}]);

  final Set<TypeRappel> activationsEnAttente;

  PermissionRappelsRefusee demanderActivation(TypeRappel type) =>
      PermissionRappelsRefusee({...activationsEnAttente, type});
}

/// Plateforme ne prenant pas en charge les notifications locales planifiées
/// (ex. navigateur web).
final class PermissionRappelsIndisponible extends EtatPermissionRappels {
  const PermissionRappelsIndisponible();
}
