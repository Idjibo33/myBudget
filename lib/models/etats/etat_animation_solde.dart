import 'package:suivi_budget/models/etats/etat_liste_transactions.dart';

/// État du cycle d'animation des montants du solde.
///
/// Empêche un décompte artificiel depuis zéro au chargement initial (ou après
/// une erreur avant le premier jeu de données) tout en animant sobrement les
/// variations financières ultérieures.
enum EtatAnimationSolde {
  enAttenteInitiale,
  pretAAnimer;

  /// Calcule l'état suivant et indique si la mise à jour courante doit être
  /// animée, en fonction de l'[EtatListeTransactions] exposé par le provider.
  (EtatAnimationSolde, bool) apresEtatListe(EtatListeTransactions etatListe) =>
      switch (etatListe) {
        EtatListeChargement() => (EtatAnimationSolde.enAttenteInitiale, false),
        EtatListeErreur() => (this, false),
        EtatListeVide() || EtatListePret() => switch (this) {
          EtatAnimationSolde.enAttenteInitiale => (
            EtatAnimationSolde.pretAAnimer,
            false,
          ),
          EtatAnimationSolde.pretAAnimer => (
            EtatAnimationSolde.pretAAnimer,
            true,
          ),
        },
      };
}
