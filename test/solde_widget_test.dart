import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suivi_budget/core/helpers/icones_app.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/home/views/widgets/solde_widget.dart';

import 'fixtures/fakes.dart';

Future<void> pomperSolde(WidgetTester tester, FakeTransactionDao dao) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => DatabaseProvider(database: dao)..listenTransactions(),
      child: const MaterialApp(home: Scaffold(body: SoldeWidget())),
    ),
  );
  final now = DateTime.now();
  final mois = DateTime(now.year, now.month).toIso8601String();
  await dao.emit([
    buildTransaction(
      montant: 123456,
      type: 'Revenu',
      date: DateTime(now.year, now.month - 1).toIso8601String(),
    ),
    buildTransaction(montant: 1000, date: mois),
    buildTransaction(montant: 7890, type: 'Depense', date: mois),
  ]);
  await tester.pump();
}

void main() {
  testWidgets('distingue le solde global des opérations du mois', (
    tester,
  ) async {
    final dao = FakeTransactionDao();
    addTearDown(dao.close);
    await pomperSolde(tester, dao);
    expect(find.text('Solde actuel'), findsOneWidget);
    expect(find.text('Revenus du mois'), findsOneWidget);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    const moisFr = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    final now = DateTime.now();
    expect(find.text('${moisFr[now.month - 1]} ${now.year}'), findsOneWidget);
    expect(find.text(FormatMontant.afficherAvecDevise(116566)), findsOneWidget);
    expect(find.text('+1 000 F CFA'), findsOneWidget);
    expect(find.text('-7 890 F CFA'), findsOneWidget);
  });

  testWidgets('masquer le solde remplace les trois montants affichés', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);

    await pomperSolde(tester, dao);
    expect(find.text('******'), findsNothing);

    await tester.tap(find.byTooltip('Masquer le solde'));
    await tester.pump();

    expect(find.text('******'), findsNWidgets(3));
    expect(find.text(FormatMontant.afficherAvecDevise(116566)), findsNothing);
    expect(find.text('+1\u202f000 F CFA'), findsNothing);
    expect(find.text('-7\u202f890 F CFA'), findsNothing);
    expect(find.byIcon(PhosphorIconsRegular.eye), findsOneWidget);

    await tester.tap(find.byTooltip('Afficher le solde'));
    await tester.pump();

    expect(find.text('******'), findsNothing);
    expect(find.text(FormatMontant.afficherAvecDevise(116566)), findsOneWidget);
    expect(find.text('+1\u202f000 F CFA'), findsOneWidget);
    expect(find.text('-7\u202f890 F CFA'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsRegular.eyeSlash), findsOneWidget);
  });
}
