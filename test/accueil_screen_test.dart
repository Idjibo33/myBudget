import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/providers/modifier_transaction_view_provider.dart';
import 'package:suivi_budget/features/home/views/accueil_screen.dart';
import 'package:suivi_budget/features/budgets/views/budgets_screen.dart';
import 'package:suivi_budget/features/budgets/views/widgets/budget_card.dart';
import 'package:suivi_budget/features/transactions/views/liste_transactions_sheet.dart';
import 'package:suivi_budget/features/transactions/views/transaction_card.dart';

import 'fixtures/fakes.dart';

Future<void> pumpAccueil(
  WidgetTester tester, {
  required FakeTransactionDao dao,
  FakeLocalAuth? auth,
  Size size = const Size(390, 844),
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DatabaseProvider(database: dao)
            ..listenTransactions()
            ..listenDonneesV2(),
        ),
        ChangeNotifierProvider(
          create: (_) => ModifierTransactionViewProvider(),
        ),
      ],
      child: MaterialApp(home: AccueilScreen(localAuth: auth)),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  testWidgets(
    'ouvre le budget sans vérifier quand la biométrie est indisponible',
    (tester) async {
      final FakeTransactionDao dao = FakeTransactionDao();
      addTearDown(dao.close);
      final FakeLocalAuth auth = FakeLocalAuth(estDisponible: false);

      await pumpAccueil(tester, dao: dao, auth: auth);

      expect(find.text('MyBudget'), findsOneWidget);
      expect(find.text('Mes budgets'), findsOneWidget);
      expect(find.text('Transactions récentes'), findsOneWidget);
      expect(find.text('Authentification requise'), findsNothing);
      expect(find.text('Réessayer'), findsNothing);
      expect(auth.disponibiliteCalls, 1);
      expect(auth.authenticationCalls, 0);
    },
  );

  testWidgets('affiche le budget quand l’empreinte est validée', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final FakeLocalAuth auth = FakeLocalAuth(estDisponible: true, result: true);

    await pumpAccueil(tester, dao: dao, auth: auth);

    expect(find.text('MyBudget'), findsOneWidget);
    expect(find.text('Authentification requise'), findsNothing);
    expect(auth.disponibiliteCalls, 1);
    expect(auth.authenticationCalls, 1);
  });

  testWidgets('affiche l’écran verrouillé quand l’empreinte est refusée', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final FakeLocalAuth auth = FakeLocalAuth(
      estDisponible: true,
      result: false,
    );

    await pumpAccueil(tester, dao: dao, auth: auth);

    expect(find.text('Authentification requise'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('MyBudget'), findsNothing);
    expect(auth.authenticationCalls, 1);
  });

  testWidgets('réessayer après un refus rouvre le budget', (tester) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final FakeLocalAuth auth = FakeLocalAuth(
      estDisponible: true,
      result: false,
    );

    await pumpAccueil(tester, dao: dao, auth: auth);
    expect(find.text('Authentification requise'), findsOneWidget);

    auth.result = true;
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('MyBudget'), findsOneWidget);
    expect(find.text('Authentification requise'), findsNothing);
    expect(auth.authenticationCalls, 2);
  });

  testWidgets('contenu borné à 600 px et centré sur grand écran', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
      size: const Size(1440, 900),
    );

    final Finder content = find.byKey(const ValueKey('home_content'));

    expect(tester.getSize(content).width, 600);
    expect(tester.getRect(content).left, (1440 - 600) / 2);
  });

  testWidgets('pleine largeur sur petit écran', (tester) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
      size: const Size(360, 640),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('home_content'))).width,
      360,
    );
  });

  testWidgets('solde compact sans débordement avec texte agrandi à 320 px', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
      size: const Size(320, 700),
      textScale: 1.3,
    );
    await dao.emit([buildTransaction(montant: 999999999, type: 'Revenu')]);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('voir tout ouvre la liste complète dans une feuille', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );
    await dao.emit([buildTransaction(id: 1)]);
    await tester.pump();

    expect(find.byType(ListeTransactionsSheet), findsNothing);
    await tester.ensureVisible(find.text('Voir tout'));
    await tester.tap(find.text('Voir tout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(ListeTransactionsSheet), findsOneWidget);
  });

  testWidgets('le solde se masque avec la bonne icône', (tester) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );

    expect(find.byIcon(PhosphorIconsRegular.eyeSlash), findsOneWidget);
    await tester.tap(find.byIcon(PhosphorIconsRegular.eyeSlash));
    await tester.pump();

    expect(find.text('******'), findsNWidgets(3));
    expect(find.byIcon(PhosphorIconsRegular.eye), findsOneWidget);
  });

  testWidgets('affiche les enveloppes actives avant les transactions', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );
    await dao.emitBudgets([
      Budget(id: 1, nom: 'Maison', alloue: 100000),
      Budget(id: 2, nom: 'Archivée', alloue: 5000, archive: true),
    ]);
    await tester.pump();

    expect(find.byType(BudgetCard), findsOneWidget);
    expect(find.text('Maison'), findsOneWidget);
    expect(find.text('Archivée'), findsNothing);
    expect(find.text('Mes budgets'), findsOneWidget);
    expect(find.text('Transactions récentes'), findsOneWidget);
    expect(find.text('Voir tout'), findsOneWidget);
    expect(find.text('Dépense'), findsOneWidget);
    expect(find.text('Revenu'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Historique'), findsOneWidget);

    expect(
      tester.getRect(find.text('Solde actuel')).top,
      lessThan(tester.getRect(find.text('Mes budgets')).top),
    );
    expect(
      tester.getRect(find.text('Mes budgets')).top,
      lessThan(tester.getRect(find.text('Transactions récentes')).top),
    );
  });

  testWidgets('un tap sur une enveloppe ouvre l’écran Budgets', (tester) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );
    await dao.emitBudgets([Budget(id: 1, nom: 'Maison', alloue: 100000)]);
    await tester.pump();

    expect(find.byType(BudgetsScreen), findsNothing);
    await tester.tap(find.byType(BudgetCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(BudgetsScreen), findsOneWidget);
  });

  testWidgets('sans enveloppe active, le bouton direct crée un budget', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );
    await dao.emitBudgets([]);
    await tester.pump();

    expect(find.byType(BudgetCard), findsNothing);
    expect(find.text('Transport'), findsNothing);
    expect(find.text('Créer un modèle personnel'), findsNothing);

    final creer = find.widgetWithText(OutlinedButton, 'Créer un budget');
    await tester.ensureVisible(creer);
    await tester.tap(creer);
    await tester.pump();
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets(
    'l’accueil borne l’aperçu à 5 transactions sans ListView imbriqué',
    (tester) async {
      final FakeTransactionDao dao = FakeTransactionDao();
      addTearDown(dao.close);

      await pumpAccueil(
        tester,
        dao: dao,
        auth: FakeLocalAuth(estDisponible: false),
      );
      await dao.emit([
        for (int i = 1; i <= 8; i++) buildTransaction(id: i, montant: i * 1000),
      ]);
      await tester.pump();

      expect(find.byType(ListView), findsNothing);
      expect(find.byType(TransactionCard), findsNWidgets(5));
    },
  );

  testWidgets('l’accueil plafonne l’aperçu des enveloppes à 4 cartes', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pumpAccueil(
      tester,
      dao: dao,
      auth: FakeLocalAuth(estDisponible: false),
    );
    await dao.emitBudgets([
      for (int i = 1; i <= 6; i++)
        Budget(id: i, nom: 'Budget $i', alloue: 10000),
    ]);
    await tester.pump();

    expect(find.byType(BudgetCard), findsNWidgets(4));
    expect(find.text('6 budgets actifs'), findsOneWidget);
    expect(find.text('Voir les 6 budgets'), findsOneWidget);
  });
}
