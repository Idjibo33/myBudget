import 'package:flutter/foundation.dart';
import 'package:suivi_budget/features/settings/models/etat_mise_a_jour.dart';
import 'package:suivi_budget/features/settings/services/mise_a_jour_service.dart';

/// Pilote l'état de la vérification manuelle de mise à jour dans le profil.
class MiseAJourProvider extends ChangeNotifier {
  final MiseAJourService _service;
  EtatMiseAJour _etat = const MiseAJourInconnue();

  MiseAJourProvider({MiseAJourService? service})
    : _service = service ?? MiseAJourService();

  EtatMiseAJour get etat => _etat;

  /// Lance une vérification unique vers GitHub Releases.
  Future<void> verifier() async {
    if (_etat.enCours) return;
    _etat = const MiseAJourVerificationEnCours();
    notifyListeners();

    _etat = await _service.verifier();
    notifyListeners();
  }

  void reinitialiser() {
    if (_etat is MiseAJourInconnue) return;
    _etat = const MiseAJourInconnue();
    notifyListeners();
  }
}
