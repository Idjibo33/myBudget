import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/features/transactions/models/transaction.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/savings/views/epargne_screen.dart';
import 'package:suivi_budget/features/savings/views/objectif_detail_screen.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/core/widgets/selecteur_icone.dart';
import 'package:suivi_budget/features/home/views/widgets/solde_widget.dart';

import 'fixtures/fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  test('IconesBudget résout les codes connus et applique un repli sûr', () {
    expect(IconesBudget.depuisCode('i-flight'), PhosphorIconsRegular.airplaneTilt);
    expect(IconesBudget.depuisCode('i-car'), PhosphorIconsRegular.car);
    expect(
      IconesBudget.depuisCode('inconnu'),
      PhosphorIconsRegular.wallet,
    );
  });

  test('les mouvements d’épargne ne faussent ni les revenus ni les dépenses', () async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao)
      ..listenTransactions()
      ..listenDonneesV2();

    final ObjectifEpargne vacances = ObjectifEpargne(
      id: 1,
      nom: 'Vacances',
      cible: 100000,
    );
    await dao.emitObjectifs([vacances]);
    final String aujourdHui = DateTime.now().toIso8601String();
    await dao.emit([
      Transaction(
        id: 1,
        montant: 200000,
        category: 'Salaire',
        type: 'Revenu',
        description: '',
        date: aujourdHui,
      ),
      Transaction(
        id: 2,
        montant: 50000,
        category: 'Courses',
        type: 'Depense',
        description: '',
        date: aujourdHui,
      ),
      Transaction(
        id: 3,
        montant: 40000,
        category: 'Vacances',
        type: 'EpargneAjout',
        description: 'Versement',
        date: aujourdHui,
        objectifId: 1,
      ),
      Transaction(
        id: 4,
        montant: 10000,
        category: 'Vacances',
        type: 'EpargneRetrait',
        description: 'Retrait',
        date: aujourdHui,
        objectifId: 1,
      ),
    ]);

    expect(db.revenusDuMois, 200000);
    expect(db.depensesDuMois, 50000);
    expect(db.soldeTotal(), 150000);
    expect(db.epargneDeLObjectif(vacances), 30000);
    expect(db.totalEpargne(), 30000);
    expect(db.soldeDisponible(), 120000);
  });

  testWidgets('EpargneScreen affiche les objectifs actifs et la progression', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao)
      ..listenTransactions()
      ..listenDonneesV2();

    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseProvider>.value(
        value: db,
        child: MaterialApp(theme: AppTheme.clair, home: const EpargneScreen()),
      ),
    );

    await dao.emitObjectifs([
      ObjectifEpargne(id: 1, nom: 'Vacances', cible: 100000, icone: 'i-flight'),
    ]);
    await dao.emit([
      Transaction(
        id: 1,
        montant: 40000,
        category: 'Vacances',
        type: 'EpargneAjout',
        description: '',
        date: DateTime.now().toIso8601String(),
        objectifId: 1,
      ),
    ]);
    await tester.pump();
    await tester.pump();

    expect(find.text('Vacances'), findsOneWidget);
    expect(find.text('40 %'), findsWidgets);
    expect(find.byIcon(PhosphorIconsRegular.airplaneTilt), findsOneWidget);
    expect(
      tester.getCenter(find.text(FormatMontant.afficherAvecDevise(40000))).dx,
      closeTo(tester.getCenter(find.byType(Scaffold)).dx, 0.5),
    );
  });

  testWidgets('SoldeWidget mentionne le total épargné lorsqu’il est positif', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao)
      ..listenTransactions()
      ..listenDonneesV2();

    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseProvider>.value(
        value: db,
        child: MaterialApp(
          theme: AppTheme.clair,
          home: const Scaffold(body: SoldeWidget()),
        ),
      ),
    );

    await dao.emit([
      Transaction(
        id: 1,
        montant: 25000,
        category: 'Projet',
        type: 'EpargneAjout',
        description: '',
        date: DateTime.now().toIso8601String(),
        objectifId: 1,
      ),
    ]);
    await tester.pump();

    expect(find.textContaining('épargnés'), findsOneWidget);
  });

  testWidgets('SelecteurIcone notifie le code sélectionné', (tester) async {
    String selection = 'i-wallet';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.clair,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SelecteurIcone(
              selection: selection,
              onSelected: (code) => setState(() => selection = code),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(PhosphorIconsRegular.airplaneTilt));
    await tester.pump();

    expect(selection, 'i-flight');
  });

  testWidgets(
    'la feuille Alimenter de ObjectifDetailScreen propose les chips rapides',
    (tester) async {
      final FakeTransactionDao dao = FakeTransactionDao();
      addTearDown(dao.close);
      final DatabaseProvider db = DatabaseProvider(database: dao)
        ..listenTransactions()
        ..listenDonneesV2();

      await tester.pumpWidget(
        ChangeNotifierProvider<DatabaseProvider>.value(
          value: db,
          child: MaterialApp(
            theme: AppTheme.clair,
            home: const ObjectifDetailScreen(objectifId: 1),
          ),
        ),
      );

      await dao.emitObjectifs([
        ObjectifEpargne(id: 1, nom: 'Vacances', cible: 100000),
      ]);
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Alimenter'));
      await tester.pumpAndSettle();

      expect(find.byType(MontantsSuggeresWidget), findsOneWidget);
      await tester.tap(find.text(FormatMontant.afficher(10000)));
      await tester.pump();

      final TextField champ = tester.widget<TextField>(
        find.byType(TextField).first,
      );
      expect(champ.controller?.text, FormatMontant.pourSaisie(10000));
    },
  );
}
