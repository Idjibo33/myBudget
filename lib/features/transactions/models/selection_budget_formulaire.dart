import 'package:suivi_budget/features/budgets/models/budget.dart';

/// Choix d'enveloppe dans le formulaire de création d'une transaction.
sealed class SelectionBudgetFormulaire {
  const SelectionBudgetFormulaire();

  /// Résout l'enveloppe effective parmi les budgets actifs disponibles.
  Budget? resoudre(List<Budget> budgetsActifs) => switch (this) {
    SelectionBudgetAutomatique() => budgetsActifs.firstOrNull,
    SelectionBudgetChoisi(:final budget) =>
      budgetsActifs.any((item) => item.id == budget.id)
          ? budget
          : budgetsActifs.firstOrNull,
    SelectionBudgetAucun() => null,
  };
}

/// Par défaut, sélectionne la première enveloppe active si elle existe.
final class SelectionBudgetAutomatique extends SelectionBudgetFormulaire {
  const SelectionBudgetAutomatique();
}

/// L'utilisateur a sélectionné explicitement une enveloppe.
final class SelectionBudgetChoisi extends SelectionBudgetFormulaire {
  final Budget budget;
  const SelectionBudgetChoisi(this.budget);
}

/// L'utilisateur a choisi d'enregistrer la dépense sans enveloppe.
final class SelectionBudgetAucun extends SelectionBudgetFormulaire {
  const SelectionBudgetAucun();
}
