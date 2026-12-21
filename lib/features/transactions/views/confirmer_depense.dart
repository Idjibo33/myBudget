import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/budgets/views/widgets/augmenter_plafond.dart';

Future<bool> confirmerDepense(
  BuildContext context,
  DatabaseProvider database, {
  required Budget? budget,
  required int montant,
  required DateTime date,
  Transaction? ancienne,
}) async {
  final soldeAvantDepense =
      database.soldeTotal() +
      switch (ancienne) {
        null => 0,
        final transaction when transaction.estDepense => transaction.montant,
        final transaction => -transaction.montant,
      };
  bool plafondDepasse() =>
      budget != null &&
      montant >
          database
              .totauxDuBudget(
                budget,
                maintenant: date,
                transactionIgnoree: ancienne?.id,
              )
              .disponible;
  if (budget != null && plafondDepasse() && !budget.depassementAutorise) {
    final augmente = await proposerHaussePlafond(
      context,
      database,
      budget,
      date,
    );
    if (!context.mounted || !augmente || plafondDepasse()) return false;
  }
  final depassePlafond = plafondDepasse();
  final depasseSolde =
      montant > soldeAvantDepense &&
      (ancienne == null || ancienne.estRevenu || montant > ancienne.montant);
  if (depasseSolde || depassePlafond) {
    final continuer = await afficherFeuilleModale<bool>(
      context,
      builder: (feuille) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Vérifier la dépense', style: Styles.texteEnTete),
          const Gap(12),
          Text(
            [
              if (depasseSolde)
                'Cette dépense rendra votre solde global négatif.',
              if (depassePlafond) 'Cette dépense dépasse le plafond du budget.',
            ].join('\n'),
            style: Styles.texteCorps.copyWith(
              color: Styles.texteSecondaire(feuille),
            ),
          ),
          const Gap(20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(feuille, false),
                  child: const Text('Annuler'),
                ),
              ),
              const Gap(10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(feuille, true),
                  child: const Text('Enregistrer quand même'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (!context.mounted || continuer != true) return false;
  }

  return true;
}
