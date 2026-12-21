import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// Destination disponible dans la navigation responsive.
enum EtatNavigation {
  accueil('Accueil', PhosphorIconsRegular.house, PhosphorIconsFill.house),
  budgets(
    'Budgets',
    PhosphorIconsRegular.chartPieSlice,
    PhosphorIconsFill.chartPieSlice,
  ),
  epargne(
    'Épargne',
    PhosphorIconsRegular.piggyBank,
    PhosphorIconsFill.piggyBank,
  ),
  ajouter(
    'Ajouter',
    PhosphorIconsRegular.plusCircle,
    PhosphorIconsFill.plusCircle,
  ),
  profil('Réglages', PhosphorIconsRegular.gearSix, PhosphorIconsFill.gearSix);

  const EtatNavigation(this.libelle, this.icone, this.iconeActive);

  final String libelle;
  final IconData icone;
  final IconData iconeActive;

  /// Onglets de la barre mobile : « Ajouter » reste porté par les actions d'accueil.
  static const List<EtatNavigation> destinationsMobile = [
    accueil,
    budgets,
    epargne,
    profil,
  ];

  /// Convertit l'index d'une `NavigationRail` en destination explicite.
  static EtatNavigation depuisIndex(int index) => switch (index) {
    0 => accueil,
    1 => budgets,
    2 => epargne,
    3 => ajouter,
    4 => profil,
    _ => accueil,
  };

  /// Convertit l'index d'une `NavigationBar` mobile en destination explicite.
  static EtatNavigation depuisIndexMobile(int index) => switch (index) {
    0 => accueil,
    1 => budgets,
    2 => epargne,
    3 => profil,
    _ => accueil,
  };

  /// Index de l'onglet mobile : « Ajouter » n'a pas d'onglet et ramène donc
  /// à l'accueil.
  int get indexMobile => switch (this) {
    accueil => 0,
    budgets => 1,
    epargne => 2,
    ajouter => 0,
    profil => 3,
  };
}
