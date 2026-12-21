import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';

/// État du cycle d'animation des montants du solde.
///
/// Empêche un décompte artificiel depuis zéro au chargement initial (ou après
/// une erreur avant le premier jeu de données) tout en animant sobrement les
/// variations financières ultérieures.
enum EtatAnimationSolde {
  enAttenteInitiale,
  premierAffichage,
  variationsAnimees;

  /// Indique si les montants du solde doivent être animés dans cet état.
  bool get doitAnimer => switch (this) {
    EtatAnimationSolde.enAttenteInitiale => false,
    EtatAnimationSolde.premierAffichage => false,
    EtatAnimationSolde.variationsAnimees => true,
  };

  /// Calcule l'état suivant en fonction de l'[EtatListeTransactions] exposé
  /// par le provider.
  EtatAnimationSolde apresEtatListe(EtatListeTransactions etatListe) =>
      switch (etatListe) {
        EtatListeChargement() => EtatAnimationSolde.enAttenteInitiale,
        EtatListeErreur() => switch (this) {
          EtatAnimationSolde.enAttenteInitiale =>
            EtatAnimationSolde.enAttenteInitiale,
          EtatAnimationSolde.premierAffichage ||
          EtatAnimationSolde.variationsAnimees =>
            EtatAnimationSolde.premierAffichage,
        },
        EtatListeVide() || EtatListePret() => switch (this) {
          EtatAnimationSolde.enAttenteInitiale =>
            EtatAnimationSolde.premierAffichage,
          EtatAnimationSolde.premierAffichage ||
          EtatAnimationSolde.variationsAnimees =>
            EtatAnimationSolde.variationsAnimees,
        },
      };
}
