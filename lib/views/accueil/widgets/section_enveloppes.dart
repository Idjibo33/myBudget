import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/budget.dart';
import 'package:suivi_budget/providers/database_provider.dart';
import 'package:suivi_budget/views/budgets/budgets_screen.dart';
import 'package:suivi_budget/views/budgets/widgets/budget_card.dart';
import 'package:suivi_budget/views/budgets/widgets/creer_budget_dialog.dart';

/// Contenu principal de l'accueil : les enveloppes encore actives.
///
/// Le tap sur une carte ouvre le détail via l'écran Budgets existant ; en
/// l'absence d'enveloppe, la carte vide et son CTA créent un budget. Les deux
/// chemins réutilisent les widgets de l'écran Budgets, sans état propre ici.
class SectionEnveloppes extends StatelessWidget {
  static const int maxApercu = 4;

  const SectionEnveloppes({super.key});

  /// Le détail est porté par l'écran Budgets : une seule navigation à entretenir.
  void ouvrirBudgets(BuildContext context, {int? id}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BudgetsScreen(budgetInitialId: id),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, database, child) {
        final List<Budget> budgets = database.budgets;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Mes budgets', style: Styles.texteTitre),
                  ),
                ),
                TextButton(
                  onPressed: () => ouvrirBudgets(context),
                  child: const Text('Gérer'),
                ),
              ],
            ),
            const Gap(8),
            if (budgets.isEmpty) ...[
              Text(
                'Suivez vos dépenses par enveloppe en créant votre premier budget.',
                style: Styles.texteCorps.copyWith(
                  color: Styles.texteSecondaire(context),
                ),
              ),
              const Gap(12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => CreerBudgetDialog.afficher(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Créer un budget'),
                ),
              ),
            ] else ...[
              Text(
                budgets.length == 1
                    ? '1 budget actif'
                    : '${budgets.length} budgets actifs',
                style: Styles.texteCorps.copyWith(
                  fontWeight: FontWeight.w400,
                  color: Styles.texteSecondaire(context),
                ),
              ),
              const Gap(10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final budget in budgets.take(maxApercu)) ...[
                        BudgetCard(
                          budget: budget,
                          totaux: database.totauxDuBudget(budget),
                          selectionnee: false,
                          onTap: () => ouvrirBudgets(context, id: budget.id),
                        ),
                        const Gap(10),
                      ],
                      _CarteNouveauBudget(
                        onTap: () => CreerBudgetDialog.afficher(context),
                      ),
                    ],
                  ),
                ),
              ),
              if (budgets.length > maxApercu) ...[
                const Gap(8),
                TextButton(
                  onPressed: () => ouvrirBudgets(context),
                  child: Text('Voir les ${budgets.length} budgets'),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _CarteNouveauBudget extends StatelessWidget {
  final VoidCallback onTap;

  const _CarteNouveauBudget({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return SizedBox(
      width: 124,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Styles.surfaceSecondaire(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Styles.bordure(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, size: 24, color: couleurs.primary),
              const Gap(6),
              Text(
                'Nouveau',
                style: Styles.texteTitre.copyWith(
                  fontSize: 13,
                  color: couleurs.primary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
