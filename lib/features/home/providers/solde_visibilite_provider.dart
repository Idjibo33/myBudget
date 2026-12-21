import 'package:flutter/foundation.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/core/database/transaction_dao.dart';

/// Gère la préférence persistée d'affichage du solde au démarrage ainsi que
/// la visibilité temporaire de la session courante.
///
/// Le bouton œil sur l'accueil appelle [basculerPourSession] : il ne modifie
/// jamais la préférence enregistrée. La préférence au démarrage se définit au
/// premier lancement puis dans les Réglages via [definirPreferenceDemarrage].
class SoldeVisibiliteProvider extends ChangeNotifier {
  static const String cleParametre = 'visibilite_solde_demarrage';

  final TransactionDao database;

  EtatPreferenceSolde _etatPreference = const PreferenceSoldeChargement();
  EtatVisibiliteSolde _visibiliteSession = EtatVisibiliteSolde.visible;
  bool _inviteAffichee = false;

  SoldeVisibiliteProvider({required this.database});

  EtatPreferenceSolde get etatPreference => _etatPreference;
  EtatVisibiliteSolde get preferenceDemarrage =>
      _etatPreference.defautDemarrage;
  EtatVisibiliteSolde get visibiliteSession => _visibiliteSession;
  bool get estMasque => _visibiliteSession.estMasque;

  /// Vrai une seule fois par session lorsque la préférence n'a pas encore été
  /// configurée par l'utilisateur.
  bool get doitAfficherInvite =>
      _etatPreference.estAConfigurer && !_inviteAffichee;

  Future<void> charger() async {
    final String? brut = await database.lireParametre(cleParametre);
    final EtatVisibiliteSolde? sauvegarde = EtatVisibiliteSolde.depuisCode(
      brut,
    );
    if (sauvegarde != null) {
      _etatPreference = PreferenceSoldeConfiguree(sauvegarde);
      _visibiliteSession = sauvegarde;
    } else {
      _etatPreference = const PreferenceSoldeAConfigurer();
      _visibiliteSession = EtatVisibiliteSolde.visible;
    }
    notifyListeners();
  }

  /// Empêche la réouverture de la feuille d'accueil pendant la session.
  void marquerInviteAffichee() {
    if (_inviteAffichee) return;
    _inviteAffichee = true;
  }

  /// Enregistre le choix par défaut au démarrage et l'applique immédiatement
  /// à la session courante.
  Future<void> definirPreferenceDemarrage(EtatVisibiliteSolde choix) async {
    _inviteAffichee = true;
    _etatPreference = PreferenceSoldeConfiguree(choix);
    _visibiliteSession = choix;
    notifyListeners();
    try {
      await database.ecrireParametre(cleParametre, choix.code);
    } catch (erreur) {
      debugPrint('Impossible de sauvegarder la visibilité du solde : $erreur');
    }
  }

  /// Bascule l'affichage du solde pour la session courante uniquement.
  void basculerPourSession() {
    _visibiliteSession = _visibiliteSession.basculer();
    notifyListeners();
  }
}
