import 'package:flutter/material.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';

/// Sélecteur d'icônes partagé entre Budgets et Objectifs d'épargne.
///
/// Chaque tuile respecte la cible tactile minimale de 44×44 dp et conserve
/// la palette stricte noir / blanc / teal.
class SelecteurIcone extends StatelessWidget {
  final String selection;
  final ValueChanged<String> onSelected;

  const SelecteurIcone({
    super.key,
    required this.selection,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme couleurs = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ChoixIcone item in IconesBudget.catalogue)
          _TuileIcone(
            item: item,
            selectionnee: item.code == selection,
            couleurs: couleurs,
            onTap: () {
              if (item.code != selection) Haptiques.selection();
              onSelected(item.code);
            },
          ),
      ],
    );
  }
}

class _TuileIcone extends StatelessWidget {
  final ChoixIcone item;
  final bool selectionnee;
  final ColorScheme couleurs;
  final VoidCallback onTap;

  const _TuileIcone({
    required this.item,
    required this.selectionnee,
    required this.couleurs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selectionnee,
      label: item.libelle,
      child: Tooltip(
        message: item.libelle,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selectionnee
                  ? couleurs.primaryContainer
                  : Styles.surfaceSecondaire(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selectionnee
                    ? couleurs.primary
                    : Styles.bordure(context),
                width: selectionnee ? 1.6 : 1,
              ),
            ),
            child: Icon(
              item.icone,
              size: 20,
              color: selectionnee ? couleurs.primary : couleurs.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
