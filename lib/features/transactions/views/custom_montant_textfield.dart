import 'package:flutter/material.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/helpers/montant_input_formatter.dart';

class CustomMontantTextfield extends StatelessWidget {
  final TextEditingController montantController;
  final String? erreur;
  final bool grandFormat;
  final bool autofocus;

  const CustomMontantTextfield({
    super.key,
    required this.montantController,
    this.erreur,
    this.grandFormat = false,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    if (grandFormat) {
      final ColorScheme couleurs = Theme.of(context).colorScheme;
      return TextField(
        autofocus: autofocus,
        textInputAction: TextInputAction.next,
        keyboardType: TextInputType.number,
        inputFormatters: const [MontantInputFormatter()],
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
      autofocus: autofocus,
      textInputAction: TextInputAction.next,
      keyboardType: TextInputType.number,
      inputFormatters: const [MontantInputFormatter()],
      controller: montantController,
      style: Styles.texteMontantCompact,
      decoration: InputDecoration(
        prefixIcon: const Icon(PhosphorIconsRegular.money),
        labelText: "Montant",
        hintText: "Ex: 10 000",
        errorText: erreur,
      ),
    );
  }
}
