import 'package:flutter/material.dart';
import 'package:suivi_budget/models/etats/etat_rappels.dart';
import 'package:suivi_budget/models/etats/frequence_rappel.dart';
import 'package:suivi_budget/models/helpers/planification_rappels.dart';
import 'package:suivi_budget/models/objectif_epargne.dart';
import 'package:suivi_budget/services/database/transaction_dao.dart';
import 'package:suivi_budget/services/rappels_service.dart';

/// Gère les préférences locales de rappels (saisie récurrente et échéances
/// d'épargne) et leur synchronisation avec le système de notifications.
///
/// Les rappels sont désactivés par défaut ; la permission système n'est
/// demandée que lorsque l'utilisateur active explicitement un rappel.
class RappelsProvider extends ChangeNotifier {
  static const String cleParametre = 'preferences_rappels';

  final TransactionDao database;
  final RappelsService service;
  final DateTime Function() horloge;

  PreferencesRappels _preferences = const PreferencesRappels();
  EtatPermissionRappels _etatPermission;
  List<ObjectifEpargne> _derniersObjectifs = const <ObjectifEpargne>[];
  bool _charge = false;

  RappelsProvider({
    required this.database,
    required this.service,
    DateTime Function()? horloge,
  }) : horloge = horloge ?? DateTime.now,
       _etatPermission = service.estSupporte
           ? const PermissionRappelsInconnue()
           : const PermissionRappelsIndisponible();

  PreferencesRappels get preferences => _preferences;
  EtatPermissionRappels get etatPermission => _etatPermission;
  bool get estSupporte => service.estSupporte;
  bool get charge => _charge;

  /// Charge les préférences persistées sans jamais demander de permission.
  Future<void> charger() async {
    final String? brut = await database.lireParametre(cleParametre);
    _preferences = PreferencesRappels.depuisJsonBrut(brut);
    _charge = true;

    if (service.estSupporte) {
      if (_preferences.saisieActive) {
        await _synchroniserSaisie();
      }
      if (_preferences.echeancesEpargneActives &&
          _derniersObjectifs.isNotEmpty) {
        await _synchroniserEcheances();
      }
    }
    notifyListeners();
  }

  /// Active ou désactive le rappel récurrent de saisie.
  Future<bool> basculerRappelSaisie(bool actif) async {
    if (!service.estSupporte) {
      _etatPermission = const PermissionRappelsIndisponible();
      notifyListeners();
      return false;
    }

    if (actif) {
      final bool accordee = await service.demanderPermission();
      if (!accordee) {
        _etatPermission = const PermissionRappelsRefusee();
        notifyListeners();
        return false;
      }
      _etatPermission = const PermissionRappelsAccordee();
    }

    _preferences = _preferences.copyWith(saisieActive: actif);
    await _persister();
    await _synchroniserSaisie();
    notifyListeners();
    return true;
  }

  /// Active ou désactive les rappels automatiques J-7 et J-1 des objectifs
  /// d'épargne.
  Future<bool> basculerRappelsEpargne(bool actif) async {
    if (!service.estSupporte) {
      _etatPermission = const PermissionRappelsIndisponible();
      notifyListeners();
      return false;
    }

    if (actif) {
      final bool accordee = await service.demanderPermission();
      if (!accordee) {
        _etatPermission = const PermissionRappelsRefusee();
        notifyListeners();
        return false;
      }
      _etatPermission = const PermissionRappelsAccordee();
    }

    _preferences = _preferences.copyWith(echeancesEpargneActives: actif);
    await _persister();
    await _synchroniserEcheances();
    notifyListeners();
    return true;
  }

  Future<void> modifierFrequence(FrequenceRappel frequence) async {
    if (_preferences.frequence == frequence) return;
    _preferences = _preferences.copyWith(frequence: frequence);
    await _persister();
    if (_preferences.saisieActive) {
      await _synchroniserSaisie();
    }
    notifyListeners();
  }

  Future<void> modifierHeure(TimeOfDay heure) async {
    if (_preferences.heure == heure.hour &&
        _preferences.minute == heure.minute) {
      return;
    }
    _preferences = _preferences.copyWith(
      heure: heure.hour,
      minute: heure.minute,
    );
    await _persister();
    if (_preferences.saisieActive) {
      await _synchroniserSaisie();
    }
    notifyListeners();
  }

  Future<void> modifierJourSemaine(int jourSemaine) async {
    final int normalise = jourSemaine.clamp(1, 7);
    if (_preferences.jourSemaine == normalise) return;
    _preferences = _preferences.copyWith(jourSemaine: normalise);
    await _persister();
    if (_preferences.saisieActive) {
      await _synchroniserSaisie();
    }
    notifyListeners();
  }

  Future<void> modifierJourMois(int jourMois) async {
    final int normalise = jourMois.clamp(1, 31);
    if (_preferences.jourMois == normalise) return;
    _preferences = _preferences.copyWith(jourMois: normalise);
    await _persister();
    if (_preferences.saisieActive) {
      await _synchroniserSaisie();
    }
    notifyListeners();
  }

  /// Met à jour les rappels J-7 et J-1 lorsque la liste d'objectifs change.
  Future<void> synchroniserObjectifs(List<ObjectifEpargne> objectifs) async {
    if (_memesEcheances(_derniersObjectifs, objectifs)) {
      return;
    }
    _derniersObjectifs = List<ObjectifEpargne>.unmodifiable(objectifs);
    if (!service.estSupporte || !_preferences.echeancesEpargneActives) {
      return;
    }
    await _synchroniserEcheances();
  }

  static bool _memesEcheances(
    List<ObjectifEpargne> a,
    List<ObjectifEpargne> b,
  ) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].nom != b[i].nom ||
          a[i].dateCible != b[i].dateCible ||
          a[i].archive != b[i].archive) {
        return false;
      }
    }
    return true;
  }

  Future<void> _persister() =>
      database.ecrireParametre(cleParametre, _preferences.toJsonString());

  Future<void> _synchroniserSaisie() async {
    if (!_preferences.saisieActive) {
      await service.annulerRappelSaisie();
      return;
    }
    final DateTime prochaine = prochaineOccurrenceSaisie(
      _preferences,
      horloge(),
    );
    await service.planifierRappelSaisie(
      prochaineDate: prochaine,
      frequence: _preferences.frequence,
      titre: 'Pensez à votre budget',
      corps: 'Prenez une minute pour noter vos dépenses et revenus dans MyBudget.',
    );
  }

  Future<void> _synchroniserEcheances() async {
    if (!_preferences.echeancesEpargneActives) {
      await service.annulerRappelsEcheances();
      return;
    }
    final List<RappelEcheancePlanifie> rappels = calculerRappelsEcheances(
      _derniersObjectifs,
      maintenant: horloge(),
    );
    await service.synchroniserRappelsEcheances(rappels);
  }
}
