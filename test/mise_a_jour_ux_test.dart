import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/home/models/etat_visibilite_solde.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/home/providers/solde_visibilite_provider.dart';
import 'package:suivi_budget/features/home/views/accueil_screen.dart';
import 'package:suivi_budget/features/home/views/widgets/choix_visibilite_solde_sheet.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/budgets/views/widgets/creer_budget_dialog.dart';
import 'package:suivi_budget/features/savings/views/widgets/creer_objectif_sheet.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';
import 'package:suivi_budget/core/widgets/custom_logo_widget.dart';
import 'package:suivi_budget/core/widgets/ecran_chargement_logo.dart';
import 'package:suivi_budget/core/navigation/responsive_shell.dart';

import 'fixtures/fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  group('SoldeVisibiliteProvider', () {
    test('demande le choix au premier lancement puis persiste la préférence', () async {
      final FakeTransactionDao dao = FakeTransactionDao();
      addTearDown(dao.close);
      final SoldeVisibiliteProvider provider = SoldeVisibiliteProvider(
        database: dao,
      );

      await provider.charger();
      expect(provider.doitAfficherInvite, isTrue);
      expect(provider.estMasque, isFalse);

      await provider.definirPreferenceDemarrage(EtatVisibiliteSolde.masque);
      expect(provider.doitAfficherInvite, isFalse);
      expect(provider.estMasque, isTrue);
      expect(
        dao.parametres[SoldeVisibiliteProvider.cleParametre],
        EtatVisibiliteSolde.masque.code,
      );

      // Le basculement sur l'accueil est temporaire et ne modifie pas la préférence.
      provider.basculerPourSession();
      expect(provider.estMasque, isFalse);
      expect(provider.preferenceDemarrage, EtatVisibiliteSolde.masque);

      // Une nouvelle session relit bien la préférence persistée.
      final SoldeVisibiliteProvider sessionSuivante = SoldeVisibiliteProvider(
        database: dao,
      );
      await sessionSuivante.charger();
      expect(sessionSuivante.doitAfficherInvite, isFalse);
      expect(sessionSuivante.estMasque, isTrue);
    });
  });

  testWidgets('ProfilScreen permet de modifier la visibilité du solde au démarrage', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final SoldeVisibiliteProvider visibilite = SoldeVisibiliteProvider(
      database: dao,
    );
    await visibilite.charger();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<SoldeVisibiliteProvider>.value(
            value: visibilite,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.clair,
          home: const Scaffold(body: ProfilScreen(version: '1.0.0')),
        ),
      ),
    );

    expect(find.text('Solde à l’ouverture'), findsOneWidget);
    await tester.tap(find.text('Masqué'));
    await tester.pump();

    expect(visibilite.preferenceDemarrage, EtatVisibiliteSolde.masque);
    expect(dao.parametres[SoldeVisibiliteProvider.cleParametre], 'masque');
  });

  testWidgets('ResponsiveShell demande confirmation avant de quitter depuis l’accueil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao)
      ..listenTransactions()
      ..listenDonneesV2();
    bool quitte = false;

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<DatabaseProvider>.value(value: db),
        ],
        child: MaterialApp(
          theme: AppTheme.clair,
          home: ResponsiveShell(
            localAuth: FakeLocalAuth(estDisponible: false),
            onQuitter: () async => quitte = true,
          ),
        ),
      ),
    );
    await tester.pump();
    await dao.emit([]);
    await tester.pumpAndSettle();

    final dynamic widgetsAppState = tester.state(find.byType(WidgetsApp));
    await widgetsAppState.didPopRoute();
    await tester.pumpAndSettle();

    expect(find.textContaining('Quitter'), findsWidgets);
    await tester.tap(find.text('Rester'));
    await tester.pumpAndSettle();
    expect(quitte, isFalse);

    await widgetsAppState.didPopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Quitter'));
    await tester.pumpAndSettle();
    expect(quitte, isTrue);
  });

  testWidgets('EcranChargementLogo affiche le logo animé sans CircularProgressIndicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.clair, home: const EcranChargementLogo()),
    );

    expect(find.byType(CustomLogoWidget), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(CustomLogoWidget),
        matching: find.byType(ScaleTransition),
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('CreerBudgetDialog propose des choice chips dédiés au budget', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao);

    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseProvider>.value(
        value: db,
        child: MaterialApp(
          theme: AppTheme.clair,
          home: const Scaffold(
            body: SingleChildScrollView(child: CreerBudgetDialog()),
          ),
        ),
      ),
    );

    final String cinquanteMille = FormatMontant.afficher(50000);
    expect(find.widgetWithText(ChoiceChip, cinquanteMille), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, cinquanteMille));
    await tester.pump();

    final TextField champ = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Plafond de dépenses'),
    );
    expect(FormatMontant.lire(champ.controller!.text), 50000);
  });

  testWidgets('CreerObjectifSheet propose des choice chips dédiés à l’épargne', (
    tester,
  ) async {
    final FakeTransactionDao dao = FakeTransactionDao();
    addTearDown(dao.close);
    final DatabaseProvider db = DatabaseProvider(database: dao);

    await tester.pumpWidget(
      ChangeNotifierProvider<DatabaseProvider>.value(
        value: db,
        child: MaterialApp(
          theme: AppTheme.clair,
          home: const Scaffold(
            body: SingleChildScrollView(child: CreerObjectifSheet()),
          ),
        ),
      ),
    );

    final String deuxCentCinquanteMille = FormatMontant.afficher(250000);
    expect(
      find.widgetWithText(ChoiceChip, deuxCentCinquanteMille),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, deuxCentCinquanteMille));
    await tester.pump();

    final TextField champ = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Montant cible'),
    );
    expect(FormatMontant.lire(champ.controller!.text), 250000);
  });

  testWidgets(
    'AccueilScreen ouvre la feuille de choix au premier lancement et applique le masquage',
    (tester) async {
      final FakeTransactionDao dao = FakeTransactionDao();
      addTearDown(dao.close);
      final DatabaseProvider db = DatabaseProvider(database: dao)
        ..listenTransactions()
        ..listenDonneesV2();
      final SoldeVisibiliteProvider visibilite = SoldeVisibiliteProvider(
        database: dao,
      );
      await visibilite.charger();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider<DatabaseProvider>.value(value: db),
            ChangeNotifierProvider<SoldeVisibiliteProvider>.value(
              value: visibilite,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.clair,
            home: AccueilScreen(
              localAuth: FakeLocalAuth(estDisponible: false),
            ),
          ),
        ),
      );
      await dao.emit([]);
      await tester.pumpAndSettle();

      expect(find.byType(ChoixVisibiliteSoldeSheet), findsOneWidget);
      await tester.tap(find.text('Toujours masquer le solde'));
      await tester.pump();
      await tester.tap(find.text('Enregistrer mon choix'));
      await tester.pumpAndSettle();

      expect(find.byType(ChoixVisibiliteSoldeSheet), findsNothing);
      expect(find.text('******'), findsNWidgets(3));
      expect(dao.parametres[SoldeVisibiliteProvider.cleParametre], 'masque');
    },
  );
}
