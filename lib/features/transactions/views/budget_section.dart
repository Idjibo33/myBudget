import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';

/// Sélection de l'enveloppe sur laquelle la transaction sera imputée.
class BudgetSection extends StatelessWidget {
  final List<Budget> budgets;
  final int? budgetChoisiId;
  final ValueChanged<Budget> choixVal;
  final bool autoriserSansBudget;
  final VoidCallback? onSansBudget;

  const BudgetSection({
    super.key,
    required this.budgets,
    required this.budgetChoisiId,
    required this.choixVal,
    this.autoriserSansBudget = false,
    this.onSansBudget,
  });

  @override
  Widget build(BuildContext context) {
    if (budgets.isEmpty) {
      return Text(
        autoriserSansBudget
            ? 'Aucun budget actif — la dépense sera enregistrée sans enveloppe.'
            : 'Créez d’abord un budget pour enregistrer une transaction.',
        style: Styles.texteCorps.copyWith(
          color: Styles.texteSecondaire(context),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (autoriserSansBudget)
          ChoiceChip(
            label: const Text('Sans budget'),
            selected: budgetChoisiId == null,
            onSelected: (_) {
              if (budgetChoisiId != null) Haptiques.selection();
              onSansBudget?.call();
            },
          ),
        for (final Budget budget in budgets)
          ChoiceChip(
            label: Text(budget.nom),
            avatar: const Icon(PhosphorIconsRegular.wallet, size: 16),
            selected: budget.id == budgetChoisiId,
            onSelected: (_) {
              if (budget.id != budgetChoisiId) Haptiques.selection();
              choixVal(budget);
            },
            tooltip: FormatMontant.afficherAvecDevise(budget.alloue),
          ),
      ],
    );
  }
}
