import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// Onglets de la page Budgets & analyses sur mobile.
///
/// Un seul onglet est affiché à la fois pour éviter une page trop longue.
enum OngletAnalyse {
  enveloppes('Enveloppes', PhosphorIconsRegular.wallet),
  repartition('Répartition', PhosphorIconsRegular.chartPieSlice),
  transactions('Transactions', PhosphorIconsRegular.receipt),
  categories('Catégories', PhosphorIconsRegular.tag);

  const OngletAnalyse(this.libelle, this.icone);

  final String libelle;
  final IconData icone;

  /// Transition nommée depuis l'index d'un [TabBar] : toujours un état valide.
  static OngletAnalyse depuisIndex(int index) => index < 0
      ? OngletAnalyse.enveloppes
      : index >= values.length
      ? OngletAnalyse.categories
      : values[index];
}
