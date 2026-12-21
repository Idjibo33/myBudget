import 'package:flutter/widgets.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';

/// Entrée du catalogue d'icônes partagé entre Budgets et Objectifs d'épargne.
typedef ChoixIcone = ({String code, IconData icone, String libelle});

/// Catalogue curaté d'icônes Phosphor adaptées au budget personnel et à
/// l'épargne (tous les codes historiques restent rétrocompatibles en base).
abstract final class IconesBudget {
  static const List<ChoixIcone> catalogue = [
    (code: 'i-wallet', icone: PhosphorIconsRegular.wallet, libelle: 'Portefeuille'),
    (code: 'i-savings', icone: PhosphorIconsRegular.piggyBank, libelle: 'Épargne'),
    (code: 'i-coins', icone: PhosphorIconsRegular.coins, libelle: 'Espèces'),
    (code: 'i-bank', icone: PhosphorIconsRegular.bank, libelle: 'Banque'),
    (code: 'i-cart', icone: PhosphorIconsRegular.shoppingCart, libelle: 'Courses'),
    (code: 'i-restaurant', icone: PhosphorIconsRegular.forkKnife, libelle: 'Resto'),
    (code: 'i-bus', icone: PhosphorIconsRegular.bus, libelle: 'Transport'),
    (code: 'i-car', icone: PhosphorIconsRegular.car, libelle: 'Voiture'),
    (code: 'i-home', icone: PhosphorIconsRegular.house, libelle: 'Logement'),
    (code: 'i-bolt', icone: PhosphorIconsRegular.lightning, libelle: 'Factures'),
    (code: 'i-phone', icone: PhosphorIconsRegular.deviceMobile, libelle: 'Télécom'),
    (code: 'i-heart', icone: PhosphorIconsRegular.heartbeat, libelle: 'Santé'),
    (code: 'i-flight', icone: PhosphorIconsRegular.airplaneTilt, libelle: 'Voyage'),
    (code: 'i-book', icone: PhosphorIconsRegular.graduationCap, libelle: 'Études'),
    (code: 'i-game', icone: PhosphorIconsRegular.gameController, libelle: 'Loisirs'),
    (code: 'i-laptop', icone: PhosphorIconsRegular.laptop, libelle: 'Tech'),
    (code: 'i-bag', icone: PhosphorIconsRegular.shoppingBag, libelle: 'Shopping'),
    (code: 'i-shirt', icone: PhosphorIconsRegular.tShirt, libelle: 'Vêtements'),
    (code: 'i-gift', icone: PhosphorIconsRegular.gift, libelle: 'Cadeau'),
    (code: 'i-star', icone: PhosphorIconsRegular.star, libelle: 'Projet'),
  ];

  static final Map<String, IconData> _parCode = {
    for (final ChoixIcone item in catalogue) item.code: item.icone,
    'i-repeat': PhosphorIconsRegular.arrowsClockwise,
  };

  /// Résout un code stocké en base vers son [IconData], avec repli sûr.
  static IconData depuisCode(
    String? code, {
    IconData defaut = PhosphorIconsRegular.wallet,
  }) => _parCode[code] ?? defaut;
}
