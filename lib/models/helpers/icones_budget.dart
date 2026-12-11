import 'package:flutter/material.dart';

/// Entrée du catalogue d'icônes partagé entre Budgets et Objectifs d'épargne.
typedef ChoixIcone = ({String code, IconData icone, String libelle});

/// Catalogue curaté de 16 icônes Material `*_rounded` pour personnaliser
/// les budgets et les objectifs d'épargne.
abstract final class IconesBudget {
  static const List<ChoixIcone> catalogue = [
    (code: 'i-wallet', icone: Icons.account_balance_wallet_rounded, libelle: 'Portefeuille'),
    (code: 'i-savings', icone: Icons.savings_rounded, libelle: 'Épargne'),
    (code: 'i-cart', icone: Icons.shopping_cart_rounded, libelle: 'Courses'),
    (code: 'i-bus', icone: Icons.directions_bus_rounded, libelle: 'Transport'),
    (code: 'i-car', icone: Icons.directions_car_rounded, libelle: 'Voiture'),
    (code: 'i-home', icone: Icons.home_rounded, libelle: 'Logement'),
    (code: 'i-heart', icone: Icons.favorite_rounded, libelle: 'Santé'),
    (code: 'i-flight', icone: Icons.flight_rounded, libelle: 'Voyage'),
    (code: 'i-book', icone: Icons.school_rounded, libelle: 'Études'),
    (code: 'i-game', icone: Icons.sports_esports_rounded, libelle: 'Loisirs'),
    (code: 'i-laptop', icone: Icons.laptop_mac_rounded, libelle: 'Tech'),
    (code: 'i-bag', icone: Icons.shopping_bag_rounded, libelle: 'Shopping'),
    (code: 'i-gift', icone: Icons.card_giftcard_rounded, libelle: 'Cadeau'),
    (code: 'i-bolt', icone: Icons.bolt_rounded, libelle: 'Factures'),
    (code: 'i-restaurant', icone: Icons.restaurant_rounded, libelle: 'Resto'),
    (code: 'i-star', icone: Icons.star_rounded, libelle: 'Projet'),
  ];

  static final Map<String, IconData> _parCode = {
    for (final ChoixIcone item in catalogue) item.code: item.icone,
    'i-repeat': Icons.autorenew_rounded,
  };

  /// Résout un code stocké en base vers son [IconData], avec repli sûr.
  static IconData depuisCode(
    String? code, {
    IconData defaut = Icons.account_balance_wallet_rounded,
  }) => _parCode[code] ?? defaut;
}
