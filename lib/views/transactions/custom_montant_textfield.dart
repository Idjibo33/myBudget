import 'package:flutter/material.dart';
import 'package:suivi_budget/constants.dart';

class CustomMontantTextfield extends StatelessWidget {
  final TextEditingController montantController;
  final String? erreur;
  final bool grandFormat;

  const CustomMontantTextfield({
    super.key,
    required this.montantController,
    this.erreur,
    this.grandFormat = false,
  });

  @override
  Widget build(BuildContext context) {
    if (grandFormat) {
      final ColorScheme couleurs = Theme.of(context).colorScheme;
      return TextField(
        textInputAction: TextInputAction.next,
        keyboardType: TextInputType.number,
        controller: montantController,
        textAlign: TextAlign.center,
        style: Styles.texteMontant.copyWith(color: couleurs.onSurface),
        decoration: InputDecoration(
          hintText: '0',
          hintStyle: Styles.texteMontant.copyWith(
            color: couleurs.onSurfaceVariant.withValues(alpha: 0.45),
          ),
          suffixText: 'F CFA',
          suffixStyle: Styles.texteTitre.copyWith(
            color: couleurs.onSurfaceVariant,
          ),
          errorText: erreur,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Styles.bordure(context)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: couleurs.primary, width: 1.5),
          ),
        ),
      );
    }

    return TextField(
      textInputAction: TextInputAction.next,
      keyboardType: TextInputType.number,
      controller: montantController,
      style: Styles.texteMontantCompact,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.payments_outlined),
        labelText: "Montant",
        hintText: "Ex: 10000",
        errorText: erreur,
      ),
    );
  }
}
