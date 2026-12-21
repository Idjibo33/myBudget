import 'package:suivi_budget/features/settings/models/etat_rappels.dart';
import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';

/// Identifiant réservé pour le rappel récurrent de saisie.
const int idNotificationRappelSaisie = 1000;

/// Préfixe d'identifiants réservé aux rappels d'échéance d'objectifs d'épargne.
const int idBaseNotificationEpargne = 2000;

/// Jours d'anticipation planifiés avant l'échéance d'un objectif d'épargne.
const List<int> delaisRappelEpargneJours = <int>[7, 1];

/// Rappel d'échéance calculé pour un objectif d'épargne donné.
class RappelEcheancePlanifie {
  final int id;
  final int objectifId;
  final String nomObjectif;
  final int joursAvant;
  final DateTime dateEnvoi;
  final String titre;
  final String corps;

  const RappelEcheancePlanifie({
    required this.id,
    required this.objectifId,
    required this.nomObjectif,
    required this.joursAvant,
    required this.dateEnvoi,
    required this.titre,
    required this.corps,
  });
}

/// Calcule la prochaine occurrence locale strictement postérieure à [maintenant]
/// pour le rappel récurrent de saisie.
DateTime prochaineOccurrenceSaisie(
  PreferencesRappels prefs,
  DateTime maintenant,
) {
  return switch (prefs.frequence) {
    FrequenceRappel.quotidien => _prochaineQuotidienne(
        maintenant,
        prefs.heure,
        prefs.minute,
      ),
    FrequenceRappel.hebdomadaire => _prochaineHebdomadaire(
        maintenant,
        prefs.jourSemaine,
        prefs.heure,
        prefs.minute,
      ),
    FrequenceRappel.mensuel => _prochaineMensuelle(
        maintenant,
        prefs.jourMois,
        prefs.heure,
        prefs.minute,
      ),
  };
}

DateTime _prochaineQuotidienne(DateTime maintenant, int heure, int minute) {
  final DateTime candidat = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day,
    heure,
    minute,
  );
  if (candidat.isAfter(maintenant)) {
    return candidat;
  }
  return DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day + 1,
    heure,
    minute,
  );
}

DateTime _prochaineHebdomadaire(
  DateTime maintenant,
  int jourSemaine,
  int heure,
  int minute,
) {
  int deltaJours = (jourSemaine - maintenant.weekday) % 7;
  DateTime candidat = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day + deltaJours,
    heure,
    minute,
  );
  if (!candidat.isAfter(maintenant)) {
    candidat = DateTime(
      candidat.year,
      candidat.month,
      candidat.day + 7,
      heure,
      minute,
    );
  }
  return candidat;
}

DateTime _prochaineMensuelle(
  DateTime maintenant,
  int jourMois,
  int heure,
  int minute,
) {
  final DateTime candidatMoisCourant = _dateDansMois(
    maintenant.year,
    maintenant.month,
    jourMois,
    heure,
    minute,
  );
  if (candidatMoisCourant.isAfter(maintenant)) {
    return candidatMoisCourant;
  }
  final int anneeSuivante =
      maintenant.month == 12 ? maintenant.year + 1 : maintenant.year;
  final int moisSuivant = maintenant.month == 12 ? 1 : maintenant.month + 1;
  return _dateDansMois(anneeSuivante, moisSuivant, jourMois, heure, minute);
}

DateTime _dateDansMois(
  int annee,
  int mois,
  int jourSouhaite,
  int heure,
  int minute,
) {
  final int dernierJour = DateTime(annee, mois + 1, 0).day;
  final int jourEffectif = jourSouhaite.clamp(1, dernierJour);
  return DateTime(annee, mois, jourEffectif, heure, minute);
}

/// Calcule les rappels J-7 et J-1 à venir pour tous les objectifs d'épargne
/// actifs possédant un identifiant et une date cible valide.
List<RappelEcheancePlanifie> calculerRappelsEcheances(
  List<ObjectifEpargne> objectifs, {
  required DateTime maintenant,
  int heure = 9,
  int minute = 0,
}) {
  final List<RappelEcheancePlanifie> resultat = <RappelEcheancePlanifie>[];

  for (final ObjectifEpargne objectif in objectifs) {
    final int? objectifId = objectif.id;
    final DateTime? dateCible = objectif.dateCibleValide;
    if (objectif.archive || objectifId == null || dateCible == null) {
      continue;
    }

    for (int index = 0; index < delaisRappelEpargneJours.length; index++) {
      final int joursAvant = delaisRappelEpargneJours[index];
      final DateTime dateEnvoi = DateTime(
        dateCible.year,
        dateCible.month,
        dateCible.day - joursAvant,
        heure,
        minute,
      );
      if (!dateEnvoi.isAfter(maintenant)) {
        continue;
      }

      final int notificationId =
          idBaseNotificationEpargne +
          (objectifId * delaisRappelEpargneJours.length) +
          index;
      final String delaiLibelle =
          joursAvant == 1 ? 'demain' : 'dans $joursAvant jours';

      resultat.add(
        RappelEcheancePlanifie(
          id: notificationId,
          objectifId: objectifId,
          nomObjectif: objectif.nom,
          joursAvant: joursAvant,
          dateEnvoi: dateEnvoi,
          titre: 'Échéance d’épargne proche',
          corps: 'Votre objectif « ${objectif.nom} » arrive à échéance $delaiLibelle.',
        ),
      );
    }
  }

  resultat.sort((a, b) => a.dateEnvoi.compareTo(b.dateEnvoi));
  return resultat;
}
