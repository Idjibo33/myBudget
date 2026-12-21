import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/montant_input_formatter.dart';
import 'package:suivi_budget/features/transactions/views/custom_montant_textfield.dart';

void main() {
  test('regroupe les milliers selon la locale française', () {
    final String formatte = FormatMontant.afficher(12500);

    expect(formatte, isNot(contains('12,500')));
    expect(FormatMontant.nettoyer(formatte), '12500');
    expect(FormatMontant.lire(formatte), 12500);
  });

  test('le signe et la devise sont optionnels', () {
    expect(
      FormatMontant.afficherAvecSigne(1000, estRevenu: true, devise: false),
      '+${FormatMontant.afficher(1000)}',
    );
    expect(
      FormatMontant.afficherAvecSigne(500, estRevenu: false, devise: false),
      '-${FormatMontant.afficher(500)}',
    );
    expect(
      FormatMontant.afficherAvecSigne(1000, estRevenu: true),
      '+${FormatMontant.afficher(1000)} F CFA',
    );
    expect(FormatMontant.afficherAvecDevise(2000), contains('F CFA'));
  });

  test('la saisie ignore les espaces de regroupement', () {
    expect(FormatMontant.lire('1\u202F000'), 1000);
    expect(FormatMontant.lire('1\u00A0000'), 1000);
    expect(FormatMontant.lire(' 10 000 '), 10000);
    expect(FormatMontant.lire('-3'), -3);
    expect(FormatMontant.lire('abc'), isNull);
  });

  test('les montants suggérés sont positifs et uniques', () {
    expect(FormatMontant.suggestions, isNotEmpty);
    expect(FormatMontant.suggestions.every((montant) => montant > 0), isTrue);
    expect(
      FormatMontant.suggestions.toSet().length,
      FormatMontant.suggestions.length,
    );
  });

  group('MontantInputFormatter', () {
    const formatter = MontantInputFormatter();

    TextEditingValue appliquer(String texte, {int? curseur}) =>
        formatter.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: texte,
            selection: TextSelection.collapsed(offset: curseur ?? texte.length),
          ),
        );

    test('formate les milliers en direct et retire les caractères non numériques', () {
      final res = appliquer('125000 F CFA');
      expect(res.text, FormatMontant.pourSaisie(125000));
      expect(res.selection.baseOffset, res.text.length);
    });

    test('supprime les zéros non significatifs tout en gardant 0 seul', () {
      expect(appliquer('0').text, '0');
      expect(appliquer('00').text, '0');
      expect(appliquer('00500').text, '500');
      expect(appliquer('').text, '');
      expect(appliquer('abc').text, '');
    });

    test('plafonne la saisie au nombre maximal de chiffres', () {
      final res = appliquer('123456789012345');
      expect(FormatMontant.nettoyer(res.text).length, MontantInputFormatter.maxChiffres);
    });

    test('préserve la position du curseur lors d’une édition au milieu', () {
      // L'utilisateur insère "9" après "1" dans "12500" -> "192500" (curseur après 2 chiffres)
      final res = appliquer('192500', curseur: 2);
      expect(res.text, FormatMontant.pourSaisie(192500));
      expect(res.selection.baseOffset, 2);
    });

    testWidgets('CustomMontantTextfield formate la saisie en direct', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CustomMontantTextfield(
              montantController: controller,
              grandFormat: true,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), '25000');
      expect(controller.text, FormatMontant.pourSaisie(25000));
      expect(FormatMontant.lire(controller.text), 25000);
    });
  });
}
