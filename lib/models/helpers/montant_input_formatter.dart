import 'package:flutter/services.dart';
import 'package:suivi_budget/models/helpers/format_montant.dart';

/// Formate un montant entier en direct pendant la saisie (regroupement français
/// par milliers, chiffres uniquement) tout en préservant la position du curseur.
class MontantInputFormatter extends TextInputFormatter {
  /// Nombre maximal de chiffres acceptés (999 999 999 999 F CFA), garanti sûr
  /// sur toutes les plateformes y compris le Web (entiers JS 53 bits).
  static const int maxChiffres = 12;

  const MontantInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String brut = newValue.text;
    if (brut.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final int finSelection = newValue.selection.end.clamp(0, brut.length);
    final int chiffresAvantCurseurBrut = _compterChiffres(
      brut.substring(0, finSelection),
    );

    final String chiffres = brut.replaceAll(RegExp(r'[^0-9]'), '');
    if (chiffres.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final String sansZerosInitiaux = chiffres.replaceFirst(RegExp(r'^0+'), '');
    final String chiffresNormalises = sansZerosInitiaux.isEmpty
        ? '0'
        : sansZerosInitiaux;
    final int zerosRetires = chiffres.length - chiffresNormalises.length;

    final String tronque = chiffresNormalises.length > maxChiffres
        ? chiffresNormalises.substring(0, maxChiffres)
        : chiffresNormalises;

    final int? montant = int.tryParse(tronque);
    if (montant == null) {
      return oldValue;
    }

    final String formate = FormatMontant.pourSaisie(montant);
    final int chiffresAvantCurseur = (chiffresAvantCurseurBrut - zerosRetires)
        .clamp(0, tronque.length);
    final int curseur = _offsetApresChiffres(formate, chiffresAvantCurseur);

    return TextEditingValue(
      text: formate,
      selection: TextSelection.collapsed(offset: curseur),
    );
  }

  static int _compterChiffres(String texte) {
    int compteur = 0;
    for (int i = 0; i < texte.length; i++) {
      final int code = texte.codeUnitAt(i);
      if (code >= 0x30 && code <= 0x39) {
        compteur++;
      }
    }
    return compteur;
  }

  static int _offsetApresChiffres(String texte, int nbChiffres) {
    if (nbChiffres <= 0) return 0;
    int vus = 0;
    for (int i = 0; i < texte.length; i++) {
      final int code = texte.codeUnitAt(i);
      if (code >= 0x30 && code <= 0x39) {
        vus++;
        if (vus == nbChiffres) {
          return i + 1;
        }
      }
    }
    return texte.length;
  }
}
