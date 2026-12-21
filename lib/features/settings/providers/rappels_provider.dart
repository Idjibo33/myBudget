import 'package:flutter/material.dart';
import 'package:suivi_budget/features/settings/models/etat_rappels.dart';
import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';
import 'package:suivi_budget/features/settings/helpers/planification_rappels.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/core/database/transaction_dao.dart';
import 'package:suivi_budget/features/settings/services/rappels_service.dart';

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
  DateTime? _prochainRappelSaisie;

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
  bool get peutOuvrirReglages => service.peutOuvrirReglages;
  Future<bool> ouvrirReglages() => service.ouvrirReglages();

  DateTime? get prochainRappelSaisie =>
      _etatPermission is PermissionRappelsRefusee
      ? null
      : _prochainRappelSaisie;

  bool rappelBloque(TypeRappel type) => switch (_etatPermission) {
    PermissionRappelsRefusee(:final activationsEnAttente) =>
      activationsEnAttente.contains(type) ||
          (type == TypeRappel.saisie
              ? _preferences.saisieActive
              : _preferences.echeancesEpargneActives),
    _ => false,
  };

  Future<void> actualiserPermission() async {
    final etatAvant = _etatPermission;
    if (etatAvant is PermissionRappelsInconnue &&
        !_preferences.estAuMoinsUnRappelActif) {
      return;
    }
    if (!service.estSupporte) return;

    final bool? accordee = await service.lirePermission();
    if (accordee == null || !identical(etatAvant, _etatPermission)) return;

    if (!accordee) {
      _etatPermission = etatAvant is PermissionRappelsRefusee
          ? etatAvant
          : const PermissionRappelsRefusee();
      notifyListeners();
      return;
    }
    if (etatAvant is! PermissionRappelsRefusee) {
      if (_prochainRappelSaisie?.isBefore(horloge()) ?? false) {
        await _synchroniserSaisie();
        notifyListeners();
      }
      return;
    }

    final reprises = etatAvant.activationsEnAttente;
    _etatPermission = const PermissionRappelsAccordee();
    if (reprises.isNotEmpty) {
      _preferences = _preferences.copyWith(
        saisieActive:
            _preferences.saisieActive || reprises.contains(TypeRappel.saisie),
        echeancesEpargneActives:
            _preferences.echeancesEpargneActives ||
            reprises.contains(TypeRappel.epargne),
      );
      await _persister();
    }
    if (_preferences.saisieActive) await _synchroniserSaisie();
    if (_preferences.echeancesEpargneActives && _derniersObjectifs.isNotEmpty) {
      await _synchroniserEcheances();
    }
    notifyListeners();
  }

  Future<bool> _autoriser(TypeRappel type) async {
    final bool accordee = await service.demanderPermission();
    if (!accordee) {
      final etat = _etatPermission;
      final refus = etat is PermissionRappelsRefusee
          ? etat
          : const PermissionRappelsRefusee();
      _etatPermission = refus.demanderActivation(type);
      notifyListeners();
      return false;
    }
    if (_etatPermission is PermissionRappelsRefusee) {
      await actualiserPermission();
    }
    _etatPermission = const PermissionRappelsAccordee();
    return true;
  }

  /// Charge les préférences persistées sans jamais demander de permission.
  Future<void> charger() async {
    final String? brut = await database.lireParametre(cleParametre);
    _preferences = PreferencesRappels.depuisJsonBrut(brut);
    _charge = true;

    if (service.estSupporte) {
      if (_preferences.estAuMoinsUnRappelActif) {
        final permission = await service.lirePermission();
        _etatPermission = switch (permission) {
          true => const PermissionRappelsAccordee(),
          false => const PermissionRappelsRefusee(),
          null => const PermissionRappelsInconnue(),
        };
      }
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

    if (actif && !await _autoriser(TypeRappel.saisie)) return false;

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

    if (actif && !await _autoriser(TypeRappel.epargne)) return false;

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
      _prochainRappelSaisie = null;
      await service.annulerRappelSaisie();
      return;
    }
    if (_etatPermission is PermissionRappelsRefusee) return;
    final DateTime prochaine = prochaineOccurrenceSaisie(
      _preferences,
      horloge(),
    );
    final bool planifie = await service.planifierRappelSaisie(
      prochaineDate: prochaine,
      frequence: _preferences.frequence,
      titre: 'Pensez à votre budget',
      corps:
          'Prenez une minute pour noter vos dépenses et revenus dans MyBudget.',
    );
    _prochainRappelSaisie = planifie ? prochaine : null;
  }

  Future<void> _synchroniserEcheances() async {
    if (!_preferences.echeancesEpargneActives) {
      await service.annulerRappelsEcheances();
      return;
    }
    if (_etatPermission is PermissionRappelsRefusee) return;
    final List<RappelEcheancePlanifie> rappels = calculerRappelsEcheances(
      _derniersObjectifs,
      maintenant: horloge(),
    );
    await service.synchroniserRappelsEcheances(rappels);
  }
}
