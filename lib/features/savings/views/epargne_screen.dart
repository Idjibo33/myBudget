import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/etat_filtre_budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/savings/views/objectif_detail_screen.dart';
import 'package:suivi_budget/features/savings/views/widgets/creer_objectif_sheet.dart';
import 'package:suivi_budget/features/savings/views/widgets/objectif_card.dart';
import 'package:suivi_budget/core/widgets/max_width_container.dart';

/// 4e onglet dédié : suivi indépendant des objectifs d'épargne.
class EpargneScreen extends StatefulWidget {
  const EpargneScreen({super.key});

  @override
  State<EpargneScreen> createState() => _EpargneScreenState();
}

class _EpargneScreenState extends State<EpargneScreen> {
  EtatFiltreBudget _filtre = EtatFiltreBudget.enCours;

  void _ouvrirDetail(BuildContext context, ObjectifEpargne objectif) {
    final int? id = objectif.id;
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ObjectifDetailScreen(objectifId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Consumer<DatabaseProvider>(
      builder: (context, database, _) {
        final List<ObjectifEpargne> objectifs = database.objectifsSelon(
          (o) => switch (_filtre) {
            EtatFiltreBudget.archives => o.archive,
            EtatFiltreBudget.enCours => !o.archive,
          },
        );
        final int totalEpargne = database.totalEpargne();
        final int totalEpargneActifs = database.totalEpargneActifs();
        final int totalCibles = database.totalCiblesEpargne();
        final double progressionGlobale = totalCibles <= 0
            ? 0
            : (totalEpargneActifs / totalCibles).clamp(0.0, 1.0);
        final int pourcentageGlobal = totalCibles <= 0
            ? 0
            : ((totalEpargneActifs / totalCibles) * 100).round();
        final int resteGlobal = (totalCibles - totalEpargneActifs).clamp(
          0,
          totalCibles,
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Épargne')),
          floatingActionButton: FloatingActionButton(
            heroTag: 'fab_epargne',
            tooltip: 'Nouvel objectif',
            onPressed: () {
              Haptiques.leger();
              CreerObjectifSheet.afficher(context);
            },
            child: const Icon(PhosphorIconsRegular.plus),
          ),
          body: SafeArea(
            child: MaxWidthContainer(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Styles.surfaceSecondaire(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Styles.bordure(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'TOTAL ÉPARGNÉ',
                            style: Styles.texteCorps.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: Styles.texteSecondaire(context),
                            ),
                          ),
                          const Gap(4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              FormatMontant.afficherAvecDevise(totalEpargne),
                              style: Styles.texteMontant.copyWith(
                                color: couleurs.onSurface,
                              ),
                            ),
                          ),
                          if (totalCibles > 0) ...[
                            const Gap(12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Progression globale',
                                  style: Styles.texteCorps.copyWith(
                                    fontSize: 12,
                                    color: Styles.texteSecondaire(context),
                                  ),
                                ),
                                Text(
                                  '$pourcentageGlobal %',
                                  style: Styles.texteCorps.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: couleurs.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Gap(6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progressionGlobale,
                                minHeight: 10,
                                backgroundColor: couleurs.surface,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  couleurs.primary,
                                ),
                              ),
                            ),
                            const Gap(8),
                            Text(
                              resteGlobal == 0
                                  ? 'Tous vos objectifs actifs sont atteints.'
                                  : 'Encore ${FormatMontant.afficherAvecDevise(resteGlobal)} pour atteindre vos objectifs.',
                              style: Styles.texteCorps.copyWith(
                                fontSize: 12,
                                color: Styles.texteSecondaire(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Gap(20),
                    SegmentedButton<EtatFiltreBudget>(
                      segments: [
                        for (final value in EtatFiltreBudget.values)
                          ButtonSegment(
                            value: value,
                            label: Text(value.libelle),
                          ),
                      ],
                      selected: {_filtre},
                      onSelectionChanged: (selection) {
                        if (selection.first != _filtre) Haptiques.selection();
                        setState(() => _filtre = selection.first);
                      },
                    ),
                    const Gap(14),
                    if (objectifs.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Styles.surfaceSecondaire(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Styles.bordure(context)),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              PhosphorIconsRegular.piggyBank,
                              size: 36,
                              color: Styles.texteSecondaire(context),
                            ),
                            const Gap(10),
                            Text(
                              switch (_filtre) {
                                EtatFiltreBudget.archives =>
                                  'Aucun objectif archivé.',
                                EtatFiltreBudget.enCours =>
                                  'Créez votre premier objectif d’épargne pour mettre de côté à votre rythme.',
                              },
                              textAlign: TextAlign.center,
                              style: Styles.texteCorps.copyWith(
                                color: Styles.texteSecondaire(context),
                              ),
                            ),
                            if (_filtre case EtatFiltreBudget.enCours) ...[
                              const Gap(14),
                              FilledButton.icon(
                                onPressed: () =>
                                    CreerObjectifSheet.afficher(context),
                                icon: const Icon(PhosphorIconsRegular.plus),
                                label: const Text('Créer un objectif'),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final ObjectifEpargne objectif in objectifs) ...[
                            ObjectifCard(
                              objectif: objectif,
                              epargne: database.epargneDeLObjectif(objectif),
                              onTap: () => _ouvrirDetail(context, objectif),
                            ),
                            const Gap(10),
                          ],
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
