import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/montant_input_formatter.dart';
import 'package:suivi_budget/core/database/database_provider.dart';

Future<bool> proposerHaussePlafond(
  BuildContext context,
  DatabaseProvider database,
  Budget budget,
  DateTime date,
) async {
  final actuel = database.totauxDuBudget(budget, maintenant: date).alloue;
  String saisie = '';
  final montant = await afficherFeuilleModale<int>(
    context,
    builder: (sheetContext) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Augmenter le plafond · ${budget.nom}', style: Styles.texteEnTete),
        const Gap(16),
        TextFormField(
          keyboardType: TextInputType.number,
          inputFormatters: const [MontantInputFormatter()],
          style: Styles.texteMontantCompact,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nouveau plafond',
            suffixText: 'F CFA',
            helperText: 'Plus de ${FormatMontant.afficherAvecDevise(actuel)}',
          ),
          onChanged: (texte) => saisie = texte,
        ),
        const Gap(20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Annuler'),
              ),
            ),
            const Gap(10),
            Expanded(
              child: FilledButton(
                onPressed: () {
                  final nouveau = FormatMontant.lire(saisie);
                  if (nouveau != null && nouveau > actuel) {
                    Navigator.pop(sheetContext, nouveau);
                  }
                },
                child: const Text('Augmenter'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (montant == null || !context.mounted) return false;
  return database.augmenterPlafond(context, budget, montant, date);
}
