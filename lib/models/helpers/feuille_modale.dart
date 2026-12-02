import 'package:flutter/material.dart';

/// Présente un contenu dans une feuille modale uniforme (poignée de glissement,
/// gestion automatique du clavier, `SafeArea` et largeur bornée sur grand écran).
Future<T?> afficherFeuilleModale<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
        ),
        child: SingleChildScrollView(child: builder(sheetContext)),
      ),
    ),
  );
}
