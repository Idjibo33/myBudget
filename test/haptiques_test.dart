import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/transactions/models/categorie.dart';
import 'package:suivi_budget/core/theme/etat_theme.dart';
import 'package:suivi_budget/core/helpers/haptiques.dart';
import 'package:suivi_budget/core/helpers/icones_budget.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';
import 'package:suivi_budget/features/transactions/views/budget_section.dart';
import 'package:suivi_budget/features/transactions/views/depenses/categorie_section.dart';
import 'package:suivi_budget/features/transactions/views/montants_suggeres_widget.dart';
import 'package:suivi_budget/features/transactions/views/ajouter_transaction_widget.dart';
import 'package:suivi_budget/features/transactions/views/liste_transactions_sheet.dart';
import 'package:suivi_budget/core/widgets/selecteur_icone.dart';
import 'package:suivi_budget/features/home/views/widgets/solde_widget.dart';

import 'fixtures/fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
  });

  final List<String?> appelsHaptiques = <String?>[];

  void installerEspionHaptique(WidgetTester tester) {
    appelsHaptiques.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall appel) async {
        if (appel.method == 'HapticFeedback.vibrate') {
          appelsHaptiques.add(appel.arguments as String?);
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
  }

  group('Haptiques — API centralisée', () {
    testWidgets('mappe chaque intention sur le bon type système', (
      tester,
    ) async {
      installerEspionHaptique(tester);

      Haptiques.selection();
      Haptiques.leger();
      Haptiques.confirmation();
      Haptiques.alerte();
      await tester.pump();

      expect(appelsHaptiques, <String>[
        'HapticFeedbackType.selectionClick',
        'HapticFeedbackType.lightImpact',
        'HapticFeedbackType.mediumImpact',
        'HapticFeedbackType.heavyImpact',
      ]);
    });
  });

  group('Haptiques — interactions UI', () {
    testWidgets('SoldeWidget déclenche un impact léger au masquage du solde', (
      tester,
    ) async {
      installerEspionHaptique(tester);
      final dao = FakeTransactionDao();
      addTearDown(dao.close);
      final db = DatabaseProvider(database: dao);

      await tester.pumpWidget(
        ChangeNotifierProvider<DatabaseProvider>.value(
          value: db,
          child: const MaterialApp(home: Scaffold(body: SoldeWidget())),
        ),
      );

      await tester.tap(find.byTooltip('Masquer le solde'));
      await tester.pump();

      expect(appelsHaptiques, contains('HapticFeedbackType.lightImpact'));
    });

    testWidgets(
      'MontantsSuggeresWidget déclenche une sélection sur une puce de montant',
      (tester) async {
        installerEspionHaptique(tester);
        final controleur = TextEditingController();
        addTearDown(controleur.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: MontantsSuggeresWidget(controleur: controleur)),
          ),
        );

        await tester.tap(find.byType(ChoiceChip).first);
        await tester.pump();

        expect(appelsHaptiques, contains('HapticFeedbackType.selectionClick'));
      },
    );

    testWidgets(
      'AjouterTransaction déclenche une sélection lors du changement d’onglet',
      (tester) async {
        installerEspionHaptique(tester);
        final dao = FakeTransactionDao();
        addTearDown(dao.close);
        final db = DatabaseProvider(database: dao);

        await tester.pumpWidget(
          ChangeNotifierProvider<DatabaseProvider>.value(
            value: db,
            child: const MaterialApp(home: AjouterTransaction()),
          ),
        );

        await tester.tap(find.text('Dépense'));
        await tester.pump();

        expect(appelsHaptiques, contains('HapticFeedbackType.selectionClick'));
      },
    );

    testWidgets('SelecteurIcone déclenche une sélection au choix d’une icône', (
      tester,
    ) async {
      installerEspionHaptique(tester);
      String selection = IconesBudget.catalogue.first.code;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SelecteurIcone(
              selection: selection,
              onSelected: (code) => selection = code,
            ),
          ),
        ),
      );

      // L'icône déjà sélectionnée ne doit pas vibrer.
      await tester.tap(find.byType(InkWell).first);
      await tester.pump();
      expect(appelsHaptiques, isEmpty);

      // Une nouvelle icône déclenche la sélection.
      await tester.tap(find.byType(InkWell).at(1));
      await tester.pump();
      expect(appelsHaptiques, <String>['HapticFeedbackType.selectionClick']);
    });

    testWidgets('ProfilScreen déclenche une sélection au changement de thème', (
      tester,
    ) async {
      installerEspionHaptique(tester);
      final theme = ThemeProvider();
      addTearDown(theme.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeProvider>.value(
          value: theme,
          child: const MaterialApp(home: Scaffold(body: ProfilScreen())),
        ),
      );

      await tester.tap(find.text(ModeTheme.sombre.libelle));
      await tester.pump();

      expect(appelsHaptiques, contains('HapticFeedbackType.selectionClick'));
    });

    testWidgets(
      'CategorieSection déclenche une sélection uniquement sur un changement',
      (tester) async {
        installerEspionHaptique(tester);
        final categories = <Categorie>[
          Categorie(id: 1, nom: 'Courses'),
          Categorie(id: 2, nom: 'Transport'),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CategorieSection(
                categories: categories,
                categorieChoisieId: 1,
                choixVal: (_) {},
              ),
            ),
          ),
        );

        await tester.tap(find.text('Courses'));
        await tester.pump();
        expect(appelsHaptiques, isEmpty);

        await tester.tap(find.text('Transport'));
        await tester.pump();
        expect(appelsHaptiques, <String>['HapticFeedbackType.selectionClick']);
      },
    );

    testWidgets(
      'BudgetSection déclenche une sélection au choix d’une enveloppe',
      (tester) async {
        installerEspionHaptique(tester);
        final budgets = <Budget>[
          Budget(id: 1, nom: 'Courses', alloue: 50000),
          Budget(id: 2, nom: 'Loisirs', alloue: 20000),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BudgetSection(
                budgets: budgets,
                budgetChoisiId: 1,
                autoriserSansBudget: true,
                onSansBudget: () {},
                choixVal: (_) {},
              ),
            ),
          ),
        );

        await tester.tap(find.text('Loisirs'));
        await tester.pump();
        await tester.tap(find.text('Sans budget'));
        await tester.pump();

        expect(appelsHaptiques, <String>[
          'HapticFeedbackType.selectionClick',
          'HapticFeedbackType.selectionClick',
        ]);
      },
    );

    testWidgets(
      'ListeTransactionsSheet déclenche une sélection au changement de filtre',
      (tester) async {
        installerEspionHaptique(tester);
        final dao = FakeTransactionDao();
        addTearDown(dao.close);
        final db = DatabaseProvider(database: dao);

        await tester.pumpWidget(
          ChangeNotifierProvider<DatabaseProvider>.value(
            value: db,
            child: const MaterialApp(
              home: Scaffold(body: ListeTransactionsSheet()),
            ),
          ),
        );

        await tester.tap(find.text('Dépenses'));
        await tester.pump();

        expect(appelsHaptiques, contains('HapticFeedbackType.selectionClick'));
      },
    );
  });
}
