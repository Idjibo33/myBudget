import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/core/helpers/feuille_modale.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/budgets/views/widgets/creer_budget_dialog.dart';

import 'fixtures/fakes.dart';

/// DAO de test : seul l'ajout de budget ou l'écriture du paramètre échoue.
class DaoDialoguesEnEchec extends FakeTransactionDao {
  final bool echecBudget;
  final bool echecParametre;

  DaoDialoguesEnEchec({this.echecBudget = false, this.echecParametre = false});

  @override
  Future<void> addBudget(Budget budget) async {
    if (echecBudget) {
      throw Exception('échec budget');
    }
    await super.addBudget(budget);
  }

  @override
  Future<void> ecrireParametre(String cle, String valeur) async {
    if (echecParametre) {
      throw Exception('échec parametre');
    }
    await super.ecrireParametre(cle, valeur);
  }
}

Future<BuildContext> pomperDialogue(
  WidgetTester tester,
  DatabaseProvider provider,
  Widget dialogue,
) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  late BuildContext contexte;
  await tester.pumpWidget(
    ChangeNotifierProvider<DatabaseProvider>.value(
      value: provider,
      child: MaterialApp(
        home: Builder(
          builder: (context) {
            contexte = context;
            return const Scaffold(body: SizedBox.shrink());
          },
        ),
      ),
    ),
  );
  unawaited(afficherFeuilleModale<void>(contexte, builder: (_) => dialogue));
  await tester.pumpAndSettle();
  return contexte;
}

void main() {
  testWidgets('création de budget en échec : dialogue et saisie conservés', (
    tester,
  ) async {
    final dao = DaoDialoguesEnEchec(echecBudget: true);
    addTearDown(dao.close);
    final provider = DatabaseProvider(database: dao);
    await pomperDialogue(tester, provider, const CreerBudgetDialog());

    await tester.enterText(
      find.widgetWithText(TextField, 'Nom du budget'),
      'Voyage',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Plafond de dépenses'),
      '50000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Créer'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Nouveau budget'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, 'Nom du budget'))
          .controller!
          .text,
      'Voyage',
    );
    expect(
      tester
          .widget<TextField>(
            find.widgetWithText(TextField, 'Plafond de dépenses'),
          )
          .controller!
          .text,
      FormatMontant.pourSaisie(50000),
    );
    expect(dao.addedBudgets, isEmpty);
    expect(find.textContaining('Budget créé'), findsNothing);
    expect(find.textContaining('échec budget'), findsOneWidget);
  });

  testWidgets('création de budget réussie : le dialogue se ferme', (
    tester,
  ) async {
    final dao = DaoDialoguesEnEchec();
    addTearDown(dao.close);
    final provider = DatabaseProvider(database: dao);
    await pomperDialogue(tester, provider, const CreerBudgetDialog());

    await tester.enterText(
      find.widgetWithText(TextField, 'Nom du budget'),
      'Voyage',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Plafond de dépenses'),
      '50000',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Créer'));
    await tester.pumpAndSettle();

    expect(dao.addedBudgets, hasLength(1));
    expect(find.text('Nouveau budget'), findsNothing);
  });
}
