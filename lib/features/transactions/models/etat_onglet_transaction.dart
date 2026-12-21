import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// Onglet du formulaire d'ajout : revenu ou dépense.
///
/// Remplace un `TabController` implicite par un état explicite : le changement
/// d'apparence peut reconstruire l'écran sans toucher à un contrôleur
/// d'animation (ce qui provoquait une assertion `setState()` pendant le build).
enum EtatOngletTransaction { revenu, depense, epargne }

/// Sens d'un mouvement d'épargne sur un objectif.
enum SensEpargne {
  alimenter('Alimenter', 'EpargneAjout'),
  retirer('Retirer', 'EpargneRetrait');

  const SensEpargne(this.libelle, this.codeType);

  final String libelle;
  final String codeType;
}

extension EtatOngletTransactionX on EtatOngletTransaction {
  String get libelle => switch (this) {
    EtatOngletTransaction.revenu => 'Revenu',
    EtatOngletTransaction.depense => 'Dépense',
    EtatOngletTransaction.epargne => 'Épargne',
  };

  IconData get icone => switch (this) {
    EtatOngletTransaction.revenu => PhosphorIconsRegular.plusCircle,
    EtatOngletTransaction.depense => PhosphorIconsRegular.minusCircle,
    EtatOngletTransaction.epargne => PhosphorIconsRegular.piggyBank,
  };
}
