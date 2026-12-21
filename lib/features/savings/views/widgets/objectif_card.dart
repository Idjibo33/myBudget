import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/helpers/animations_budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';

/// Carte d'un objectif d'épargne (pleine largeur, progression et jours restants).
class ObjectifCard extends StatelessWidget {
  final ObjectifEpargne objectif;
  final int epargne;
  final VoidCallback onTap;

  const ObjectifCard({
    super.key,
    required this.objectif,
    required this.epargne,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;
    final double progression = objectif.cible <= 0
        ? 0
        : (epargne / objectif.cible).clamp(0.0, 1.0);
    final int pourcentage = objectif.cible <= 0
        ? 0
        : ((epargne / objectif.cible) * 100).round();
    final int restant = (objectif.cible - epargne).clamp(0, objectif.cible);
    final bool atteint = epargne >= objectif.cible && objectif.cible > 0;
    final String? sousTitre = objectif.libelleEcheance() ?? objectif.note;

    return SizedBox(
      width: double.infinity,
      child: InkWell(
        onTap: () {
          Haptiques.leger();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: couleurs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Styles.bordure(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: couleurs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      IconesBudget.depuisCode(
                        objectif.icone,
                        defaut: PhosphorIconsRegular.piggyBank,
                      ),
                      size: 19,
                      color: couleurs.primary,
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          objectif.nom,
                          style: Styles.texteTitre.copyWith(fontSize: 15),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (sousTitre != null && sousTitre.isNotEmpty)
                          Text(
                            sousTitre,
                            style: Styles.texteCorps.copyWith(
                              fontSize: 11,
                              color: Styles.texteSecondaire(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 20,
                    color: Styles.texteSecondaire(context),
                  ),
                ],
              ),
              const Gap(12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${FormatMontant.afficher(epargne)} / '
                      '${FormatMontant.afficherAvecDevise(objectif.cible)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Styles.texteSecondaire(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Gap(8),
                  Text(
                    '$pourcentage %',
                    style: Styles.texteCorps.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: couleurs.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const Gap(8),
              Semantics(
                label: 'Progression $pourcentage %',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: progression),
                    duration: AnimationsBudget.dureeEffective(
                      context,
                      AnimationsBudget.dureeMesure,
                    ),
                    curve: AnimationsBudget.courbeArrivee,
                    builder: (_, valeur, _) => LinearProgressIndicator(
                      value: valeur,
                      minHeight: 10,
                      backgroundColor: couleurs.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        couleurs.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const Gap(10),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    atteint
                        ? 'Objectif atteint'
                        : FormatMontant.afficherAvecDevise(restant),
                    style: Styles.texteMontantCompact.copyWith(
                      fontSize: 15,
                      color: atteint ? couleurs.primary : couleurs.onSurface,
                    ),
                  ),
                  if (!atteint)
                    Text(
                      'restants',
                      style: Styles.texteCorps.copyWith(
                        fontSize: 11,
                        color: Styles.texteSecondaire(context),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
