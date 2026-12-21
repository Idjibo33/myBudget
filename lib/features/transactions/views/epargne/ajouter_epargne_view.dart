import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/transactions/models/etat_onglet_transaction.dart';
import 'package:suivi_budget/features/transactions/models/validation_transaction.dart';
import 'package:suivi_budget/core/helpers/error_snackbar.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/savings/views/widgets/creer_objectif_sheet.dart';
import 'package:suivi_budget/features/transactions/views/custom_montant_textfield.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/core/widgets/custom_filled_button_widget.dart';
import 'package:suivi_budget/core/widgets/custom_textfield_widget.dart';
import 'package:suivi_budget/core/widgets/max_width_container.dart';

/// Formulaire d'ajout d'un mouvement d'épargne (`Alimenter` ou `Retirer`)
/// rattaché à un objectif d'épargne.
class AjouterEpargneView extends StatefulWidget {
  const AjouterEpargneView({super.key});

  @override
  State<AjouterEpargneView> createState() => _AjouterEpargneViewState();
}

class _AjouterEpargneViewState extends State<AjouterEpargneView> {
  final TextEditingController _montant = TextEditingController();
  final TextEditingController _description = TextEditingController();
  SensEpargne _sens = SensEpargne.alimenter;
  int? _objectifId;
  String? _erreurMontant;

  @override
  void dispose() {
    _montant.dispose();
    _description.dispose();
    super.dispose();
  }

  ObjectifEpargne? _objectifSelectionne(List<ObjectifEpargne> objectifs) {
    if (objectifs.isEmpty) return null;
    if (_objectifId != null) {
      for (final ObjectifEpargne o in objectifs) {
        if (o.id == _objectifId) return o;
      }
    }
    return objectifs.first;
  }

  Future<void> _enregistrer(
    DatabaseProvider database,
    List<ObjectifEpargne> objectifs,
  ) async {
    final resultat = validerMontant(_montant.text);
    if (resultat is! MontantValide) {
      setState(() => _erreurMontant = 'Saisissez un montant valide');
      return;
    }
    setState(() => _erreurMontant = null);

    final ObjectifEpargne? objectif = _objectifSelectionne(objectifs);
    if (objectif == null) {
      showErrorSnackbar(context, 'Créez d’abord un objectif d’épargne');
      return;
    }

    if (_sens == SensEpargne.retirer &&
        resultat.montant > database.epargneDeLObjectif(objectif)) {
      showErrorSnackbar(
        context,
        'Montant supérieur à l’épargne disponible sur cet objectif',
      );
      return;
    }

    final bool ok = await database.enregistrerMouvementEpargne(
      context,
      objectif: objectif,
      montant: resultat.montant,
      sens: _sens,
      description: _description.text,
    );
    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Consumer<DatabaseProvider>(
      builder: (context, database, _) {
        final List<ObjectifEpargne> objectifs = database.objectifs;
        final ObjectifEpargne? selectionne = _objectifSelectionne(objectifs);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: MaxWidthContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<SensEpargne>(
                  segments: [
                    for (final SensEpargne s in SensEpargne.values)
                      ButtonSegment<SensEpargne>(
                        value: s,
                        label: Text(s.libelle),
                      ),
                  ],
                  selected: {_sens},
                  onSelectionChanged: (sel) {
                    if (sel.first != _sens) Haptiques.selection();
                    setState(() => _sens = sel.first);
                  },
                ),
                const Gap(16),
                Text(
                  'MONTANT',
                  style: Styles.texteCorps.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: Styles.texteSecondaire(context),
                  ),
                ),
                const Gap(6),
                CustomMontantTextfield(
                  montantController: _montant,
                  erreur: _erreurMontant,
                  grandFormat: true,
                ),
                const Gap(12),
                MontantsSuggeresWidget(controleur: _montant),
                const Gap(18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'OBJECTIF D’ÉPARGNE',
                      style: Styles.texteCorps.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: Styles.texteSecondaire(context),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => CreerObjectifSheet.afficher(context),
                      icon: const Icon(PhosphorIconsRegular.plus, size: 16),
                      label: const Text('Nouveau'),
                    ),
                  ],
                ),
                const Gap(6),
                if (objectifs.isEmpty)
                  OutlinedButton.icon(
                    onPressed: () => CreerObjectifSheet.afficher(context),
                    icon: const Icon(PhosphorIconsRegular.piggyBank),
                    label: const Text('Créer un objectif d’épargne'),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ObjectifEpargne o in objectifs)
                        ChoiceChip(
                          avatar: Icon(
                            IconesBudget.depuisCode(
                              o.icone,
                              defaut: PhosphorIconsRegular.piggyBank,
                            ),
                            size: 16,
                            color: selectionne?.id == o.id
                                ? couleurs.primary
                                : couleurs.onSurfaceVariant,
                          ),
                          label: Text(o.nom),
                          selected: selectionne?.id == o.id,
                          showCheckmark: false,
                          onSelected: (_) {
                            if (o.id != selectionne?.id) Haptiques.selection();
                            setState(() => _objectifId = o.id);
                          },
                        ),
                    ],
                  ),
                const Gap(16),
                Text(
                  'DESCRIPTION',
                  style: Styles.texteCorps.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: Styles.texteSecondaire(context),
                  ),
                ),
                const Gap(6),
                CustomTextfieldWidget(
                  label: 'Ajouter une note (facultatif)',
                  typeInput: TextInputType.text,
                  controlleurChamp: _description,
                  icone: PhosphorIconsRegular.textT,
                ),
                const Gap(24),
                CustomFilledButtonWidget(
                  texte: switch (_sens) {
                    SensEpargne.alimenter => 'Alimenter l’objectif',
                    SensEpargne.retirer => 'Retirer de l’objectif',
                  },
                  chargement: database.chargement,
                  action: () => _enregistrer(database, objectifs),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
