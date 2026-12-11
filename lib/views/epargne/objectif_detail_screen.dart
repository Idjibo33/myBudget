import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/etats/etat_onglet_transaction.dart';
import 'package:suivi_budget/models/etats/validation_transaction.dart';
import 'package:suivi_budget/models/helpers/error_snackbar.dart';
import 'package:suivi_budget/models/helpers/feuille_modale.dart';
import 'package:suivi_budget/models/helpers/format_montant.dart';
import 'package:suivi_budget/models/helpers/haptiques.dart';
import 'package:suivi_budget/models/helpers/icones_budget.dart';
import 'package:suivi_budget/models/objectif_epargne.dart';
import 'package:suivi_budget/models/transaction.dart';
import 'package:suivi_budget/providers/database_provider.dart';
import 'package:suivi_budget/views/epargne/widgets/creer_objectif_sheet.dart';
import 'package:suivi_budget/views/transactions/custom_montant_textfield.dart';
import 'package:suivi_budget/views/transactions/montants_suggeres_widget.dart';
import 'package:suivi_budget/views/widgets/max_width_container.dart';
import 'package:suivi_budget/views/widgets/transaction_card.dart';

/// Fiche détaillée d'un objectif d'épargne (progression, Alimenter / Retirer,
/// édition, archivage et historique des mouvements associés).
class ObjectifDetailScreen extends StatelessWidget {
  final int objectifId;

  const ObjectifDetailScreen({super.key, required this.objectifId});

  Future<void> _ouvrirMouvement(
    BuildContext context, {
    required ObjectifEpargne objectif,
    required SensEpargne sens,
    required int epargneActuelle,
  }) {
    Haptiques.leger();
    return afficherFeuilleModale<bool>(
      context,
      builder: (_) => _MouvementEpargneSheet(
        objectif: objectif,
        sens: sens,
        epargneActuelle: epargneActuelle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, database, _) {
        final List<ObjectifEpargne> trouves = database.objectifsSelon(
          (o) => o.id == objectifId,
        );
        if (trouves.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Objectif')),
            body: const Center(child: Text('Objectif introuvable.')),
          );
        }

        final ObjectifEpargne objectif = trouves.first;
        final int epargne = database.epargneDeLObjectif(objectif);
        final double progression = objectif.cible <= 0
            ? 0
            : (epargne / objectif.cible).clamp(0.0, 1.0);
        final int pourcentage = objectif.cible <= 0
            ? 0
            : ((epargne / objectif.cible) * 100).round();
        final List<Transaction> mouvements = database.transactionsListe
            .where((t) => t.objectifId == objectif.id)
            .toList();
        final ColorScheme couleurs = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Détail de l’objectif'),
            actions: [
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Haptiques.leger();
                  CreerObjectifSheet.afficher(context, initial: objectif);
                },
              ),
              IconButton(
                tooltip: objectif.archive ? 'Réactiver' : 'Archiver',
                icon: Icon(
                  objectif.archive
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                onPressed: () async {
                  if (objectif.archive) {
                    await database.desarchiverObjectif(
                      context,
                      objectif: objectif,
                    );
                  } else {
                    await database.archiverObjectif(
                      context,
                      objectif: objectif,
                    );
                  }
                },
              ),
            ],
          ),
          body: SafeArea(
            child: MaxWidthContainer(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: couleurs.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            IconesBudget.depuisCode(
                              objectif.icone,
                              defaut: Icons.savings_rounded,
                            ),
                            size: 24,
                            color: couleurs.primary,
                          ),
                        ),
                        const Gap(14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(objectif.nom, style: Styles.texteEnTete),
                              if (objectif.note != null &&
                                  objectif.note!.isNotEmpty)
                                Text(
                                  objectif.note!,
                                  style: Styles.texteCorps.copyWith(
                                    color: Styles.texteSecondaire(context),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Gap(20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Styles.surfaceSecondaire(context),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Styles.bordure(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                FormatMontant.afficherAvecDevise(epargne),
                                style: Styles.texteEnTete.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                FormatMontant.afficherAvecDevise(
                                  objectif.cible,
                                ),
                                style: Styles.texteCorps.copyWith(
                                  color: Styles.texteSecondaire(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Gap(10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progression,
                              minHeight: 10,
                              backgroundColor: couleurs.surface,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                couleurs.primary,
                              ),
                            ),
                          ),
                          const Gap(10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  objectif.dateCibleValide == null
                                      ? 'Sans échéance'
                                      : '${DateFormat('dd/MM/yyyy', 'fr_FR').format(objectif.dateCibleValide!)} · ${objectif.libelleEcheance()}',
                                  style: Styles.texteCorps.copyWith(
                                    fontSize: 12,
                                    color: Styles.texteSecondaire(context),
                                  ),
                                ),
                              ),
                              const Gap(8),
                              Text(
                                '$pourcentage %',
                                style: Styles.texteTitre.copyWith(
                                  fontSize: 13,
                                  color: couleurs.primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!objectif.archive) ...[
                      const Gap(16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _ouvrirMouvement(
                                context,
                                objectif: objectif,
                                sens: SensEpargne.alimenter,
                                epargneActuelle: epargne,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Alimenter'),
                            ),
                          ),
                          const Gap(10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: epargne <= 0
                                  ? null
                                  : () => _ouvrirMouvement(
                                      context,
                                      objectif: objectif,
                                      sens: SensEpargne.retirer,
                                      epargneActuelle: epargne,
                                    ),
                              icon: const Icon(Icons.remove_rounded),
                              label: const Text('Retirer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Gap(24),
                    Text('Mouvements', style: Styles.texteTitre),
                    const Gap(8),
                    if (mouvements.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          'Aucun versement enregistré pour cet objectif.',
                          style: Styles.texteCorps.copyWith(
                            color: Styles.texteSecondaire(context),
                          ),
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final Transaction t in mouvements)
                            TransactionCard(transaction: t),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MouvementEpargneSheet extends StatefulWidget {
  final ObjectifEpargne objectif;
  final SensEpargne sens;
  final int epargneActuelle;

  const _MouvementEpargneSheet({
    required this.objectif,
    required this.sens,
    required this.epargneActuelle,
  });

  @override
  State<_MouvementEpargneSheet> createState() => _MouvementEpargneSheetState();
}

class _MouvementEpargneSheetState extends State<_MouvementEpargneSheet> {
  final TextEditingController _montant = TextEditingController();
  final TextEditingController _description = TextEditingController();

  @override
  void dispose() {
    _montant.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final resultat = validerMontant(_montant.text);
    if (resultat is! MontantValide) {
      showErrorSnackbar(context, 'Saisissez un montant valide');
      return;
    }
    if (widget.sens == SensEpargne.retirer &&
        resultat.montant > widget.epargneActuelle) {
      showErrorSnackbar(
        context,
        'Montant supérieur à l’épargne disponible sur cet objectif',
      );
      return;
    }
    final bool ok = await context
        .read<DatabaseProvider>()
        .enregistrerMouvementEpargne(
          context,
          objectif: widget.objectif,
          montant: resultat.montant,
          sens: widget.sens,
          description: _description.text,
        );
    if (ok && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String titre = switch (widget.sens) {
      SensEpargne.alimenter => 'Alimenter « ${widget.objectif.nom} »',
      SensEpargne.retirer => 'Retirer de « ${widget.objectif.nom} »',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titre, style: Styles.texteEnTete),
        const Gap(16),
        CustomMontantTextfield(
          montantController: _montant,
          grandFormat: true,
          autofocus: true,
        ),
        const Gap(12),
        MontantsSuggeresWidget(controleur: _montant),
        const Gap(12),
        TextField(
          controller: _description,
          decoration: const InputDecoration(
            labelText: 'Note (facultatif)',
          ),
        ),
        const Gap(20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
            ),
            const Gap(10),
            Expanded(
              child: FilledButton(
                onPressed: context.watch<DatabaseProvider>().chargement
                    ? null
                    : _valider,
                child: Text(widget.sens.libelle),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
