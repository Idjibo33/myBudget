import 'package:suivi_budget/features/transactions/views/confirmer_depense.dart';
import 'package:suivi_budget/features/budgets/views/widgets/creer_budget_dialog.dart';
import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/transactions/models/categorie.dart';
import 'package:suivi_budget/features/transactions/models/selection_budget_formulaire.dart';
import 'package:suivi_budget/features/transactions/models/validation_transaction.dart';
import 'package:suivi_budget/core/helpers/error_snackbar.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/views/budget_section.dart';
import 'package:suivi_budget/features/transactions/views/custom_montant_textfield.dart';
import 'package:suivi_budget/features/transactions/views/date_transaction_card.dart';
import 'package:suivi_budget/features/transactions/views/depenses/categorie_section.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/core/widgets/custom_filled_button_widget.dart';
import 'package:suivi_budget/core/widgets/custom_textfield_widget.dart';

/// Formulaire partagé par la création d'un revenu et d'une dépense.
///
/// La catégorie et l'enveloppe viennent de la base : le type de la transaction
/// est déduit de la catégorie, jamais saisi séparément.
class FormulaireTransactionWidget extends StatefulWidget {
  /// Valeur exacte attendue par la base : `"Revenu"` ou `"Depense"`.
  final String type;

  const FormulaireTransactionWidget({super.key, required this.type});

  @override
  State<FormulaireTransactionWidget> createState() =>
      _FormulaireTransactionWidgetState();
}

class _FormulaireTransactionWidgetState
    extends State<FormulaireTransactionWidget> {
  final TextEditingController montantText = TextEditingController();
  final TextEditingController descriptionText = TextEditingController();
  Categorie? _categorie;
  SelectionBudgetFormulaire _selectionBudget =
      const SelectionBudgetAutomatique();
  DateTime date = DateTime.now();
  String? _erreurMontant;

  bool get estRevenu => widget.type == 'Revenu';

  @override
  void initState() {
    super.initState();
    montantText.addListener(_effacerErreurMontant);
  }

  void _effacerErreurMontant() {
    if (_erreurMontant != null) {
      setState(() => _erreurMontant = null);
    }
  }

  @override
  void dispose() {
    montantText.removeListener(_effacerErreurMontant);
    montantText.dispose();
    descriptionText.dispose();
    super.dispose();
  }

  Future<void> enregistrer(
    DatabaseProvider database, {
    required Categorie categorie,
    required Budget? budget,
  }) async {
    final resultat = validerMontant(montantText.text);
    if (resultat is! MontantValide) {
      final String message = (resultat as MontantInvalide).message;
      setState(() => _erreurMontant = message);
      return;
    }

    if (!estRevenu && !await confirmerDepense(
      context, database, budget: budget, montant: resultat.montant, date: date,
    )) return;
    if (!mounted) return;

    final bool reussi = await database.addTransaction(
      context,
      transaction: Transaction(
        montant: resultat.montant,
        category: categorie.nom,
        categorieId: categorie.id ?? 0,
        budgetId: budget?.id,
        description: descriptionText.text.trim(),
        type: categorie.type,
        date: date.toString(),
      ),
    );
    if (reussi && mounted) {
      montantText.clear();
      descriptionText.clear();
    }
  }

  Widget libelle(String texte) {
    return Text(
      texte,
      style: Styles.texteCorps.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: Styles.texteSecondaire(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double largeur = constraints.maxWidth < 720
            ? constraints.maxWidth
            : 720.0;
        return Center(
          child: SizedBox(
            width: largeur,
            child: Consumer<DatabaseProvider>(
              builder: (context, database, child) {
                final List<Categorie> categories = estRevenu
                    ? database.categoriesRevenu
                    : database.categoriesDepense;
                final Categorie? categorie =
                    _categorie != null &&
                        categories.any((item) => item.id == _categorie!.id)
                    ? _categorie
                    : categories.firstOrNull;
                final Budget? budget = _selectionBudget.resoudre(
                  database.budgets,
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    libelle('MONTANT'),
                    const Gap(8),
                    CustomMontantTextfield(
                      montantController: montantText,
                      erreur: _erreurMontant,
                      grandFormat: true,
                    ),
                    const Gap(12),
                    libelle('MONTANTS FRÉQUENTS'),
                    const Gap(8),
                    Center(
                      child: MontantsSuggeresWidget(controleur: montantText),
                    ),
                    const Gap(24),
                    libelle('CATÉGORIE'),
                    const Gap(8),
                    CategorieSection(
                      categories: categories,
                      categorieChoisieId: categorie?.id,
                      choixVal: (choix) => setState(() => _categorie = choix),
                    ),
                    const Gap(24),
                    if (!estRevenu) ...[
                      libelle('BUDGET'),
                      const Gap(8),
                      BudgetSection(
                        budgets: database.budgets,
                        budgetChoisiId: budget?.id,
                        autoriserSansBudget: true,
                        onSansBudget: () => setState(
                          () =>
                              _selectionBudget = const SelectionBudgetAucun(),
                        ),
                        choixVal: (choix) => setState(
                          () => _selectionBudget = SelectionBudgetChoisi(choix),
                        ),
                      ),
                      const Gap(24),
                      if (database.budgets.isEmpty)
                        TextButton(
                          onPressed: () => CreerBudgetDialog.afficher(context),
                          child: const Text('Créer un budget'),
                        ),
                    ],
                    libelle('DESCRIPTION'),
                    const Gap(8),
                    CustomTextfieldWidget(
                      icone: PhosphorIconsRegular.textT,
                      label: "Ajouter une description",
                      typeInput: TextInputType.text,
                      controlleurChamp: descriptionText,
                    ),
                    const Gap(24),
                    libelle('DATE'),
                    const Gap(8),
                    DateTransactionCard(
                      date: date,
                      changementDate: (dateChoisie) =>
                          setState(() => date = dateChoisie),
                    ),
                    const Gap(28),
                    CustomFilledButtonWidget(
                      texte: "Enregistrer transaction",
                      action: () async {
                        if (categorie == null) {
                          showErrorSnackbar(
                            context,
                            'Une catégorie est nécessaire',
                          );
                          return;
                        }
                        await enregistrer(
                          database,
                          categorie: categorie,
                          budget: estRevenu ? null : budget,
                        );
                      },
                      chargement: database.chargement,
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
