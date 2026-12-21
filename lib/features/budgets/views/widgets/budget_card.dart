import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/budgets/models/etat_jauge_budget.dart';
import 'package:suivi_budget/features/budgets/models/periode_budget.dart';
import 'package:suivi_budget/core/helpers/animations_budget.dart';
import 'package:suivi_budget/features/budgets/helpers/calcul_budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/features/budgets/views/widgets/jauge_budget.dart';

/// Carte d'une enveloppe. Le choix de la période est explicite et affiché.
class BudgetCard extends StatelessWidget {
  final Budget budget;
  final TotauxBudget totaux;
  final bool selectionnee;
  final bool pleineLargeur;
  final VoidCallback onTap;
  final VoidCallback? onArchive;
  final VoidCallback? onDesarchiver;

  const BudgetCard({
    super.key,
    required this.budget,
    required this.totaux,
    required this.selectionnee,
    required this.onTap,
    this.pleineLargeur = false,
    this.onArchive,
    this.onDesarchiver,
  });

  String libellePeriode(PeriodeBudget? periode) => switch (periode) {
    null => 'Période à préciser',
    PeriodeMensuelle() => 'Mensuel',
    PeriodeLibre(:final debut, :final fin) => _libellePeriodeLibre(debut, fin),
  };

  String _libellePeriodeLibre(DateTime debut, DateTime fin) {
    final String plage =
        '${DateFormat('dd/MM', 'fr_FR').format(debut)} – '
        '${DateFormat('dd/MM', 'fr_FR').format(fin)}';
    final DateTime aujourdHui = DateTime.now();
    final DateTime finJour = DateTime(fin.year, fin.month, fin.day);
    final DateTime jourCourant = DateTime(
      aujourdHui.year,
      aujourdHui.month,
      aujourdHui.day,
    );
    final int joursRestants = finJour.difference(jourCourant).inDays;
    if (joursRestants > 1) {
      return '$plage · $joursRestants j restants';
    }
    if (joursRestants == 1) {
      return '$plage · 1 j restant';
    }
    if (joursRestants == 0) {
      return '$plage · Dernier jour';
    }
    return plage;
  }

  @override
  Widget build(BuildContext context) {
    final EtatJaugeBudget etat = EtatJaugeBudget.depuisTotaux(totaux);
    final ColorScheme couleurs = Theme.of(context).colorScheme;
    final int pourcentage = totaux.alloue <= 0
        ? 0
        : ((totaux.depense / totaux.alloue) * 100).round();

    return SizedBox(
      width: pleineLargeur ? double.infinity : 240,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: AnimationsBudget.dureeEffective(
            context,
            AnimationsBudget.dureeEtat,
          ),
          curve: AnimationsBudget.courbeArrivee,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: couleurs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selectionnee ? couleurs.primary : Styles.bordure(context),
              width: selectionnee ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: couleurs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      IconesBudget.depuisCode(budget.icone),
                      size: 18,
                      color: couleurs.primary,
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          budget.nom,
                          style: Styles.texteTitre.copyWith(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          libellePeriode(budget.periodeValide),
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
                  if (onArchive != null)
                    IconButton(
                      tooltip: 'Archiver',
                      icon: const Icon(PhosphorIconsRegular.archive, size: 18),
                      color: Styles.texteSecondaire(context),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: onArchive,
                    )
                  else if (onDesarchiver != null)
                    IconButton(
                      tooltip: 'Désarchiver',
                      icon: const Icon(
                        PhosphorIconsRegular.arrowCounterClockwise,
                        size: 18,
                      ),
                      color: Styles.texteSecondaire(context),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: onDesarchiver,
                    )
                  else if (pleineLargeur)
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
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: FormatMontant.afficher(totaux.depense),
                            style: totaux.depense > 0
                                ? TextStyle(
                                    color: Styles.couleurMontantDepense(context),
                                  )
                                : null,
                          ),
                          TextSpan(
                            text: ' / ${FormatMontant.afficherAvecDevise(totaux.alloue)}',
                          ),
                        ],
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Styles.texteSecondaire(context),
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
                      color: etat == EtatJaugeBudget.depasse
                          ? couleurs.onSurface
                          : couleurs.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const Gap(8),
              JaugeBudget(totaux: totaux),
              const Gap(10),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    FormatMontant.afficherAvecDevise(totaux.disponible.abs()),
                    style: Styles.texteMontantCompact.copyWith(fontSize: 16),
                  ),
                  Text(
                    etat == EtatJaugeBudget.depasse
                        ? 'Au-delà du plafond'
                        : 'Reste à dépenser',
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
