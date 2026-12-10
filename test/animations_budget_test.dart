import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/constants.dart';
import 'package:suivi_budget/models/budget.dart';
import 'package:suivi_budget/models/helpers/animations_budget.dart';
import 'package:suivi_budget/models/helpers/calcul_budget.dart';
import 'package:suivi_budget/models/helpers/format_montant.dart';
import 'package:suivi_budget/models/objectif_epargne.dart';
import 'package:suivi_budget/providers/database_provider.dart';
import 'package:suivi_budget/providers/modifier_transaction_view_provider.dart';
import 'package:suivi_budget/providers/theme_provider.dart';
import 'package:suivi_budget/views/accueil/accueil_screen.dart';
import 'package:suivi_budget/views/budgets/widgets/budget_card.dart';
import 'package:suivi_budget/views/budgets/widgets/jauge_budget.dart';
import 'package:suivi_budget/views/epargne/widgets/objectif_card.dart';
import 'package:suivi_budget/views/widgets/montant_anime.dart';
import 'package:suivi_budget/views/widgets/responsive_shell.dart';
import 'package:suivi_budget/views/widgets/solde_widget.dart';

import 'fixtures/fakes.dart';

void main() {
  group('AnimationsBudget', () {
    test('les durées restent sobres et adaptées au contexte financier', () {
      expect(
        AnimationsBudget.dureeMicro.inMilliseconds,
        inInclusiveRange(100, 150),
      );
      expect(
        AnimationsBudget.dureeEtat.inMilliseconds,
        inInclusiveRange(150, 260),
      );
      expect(
        AnimationsBudget.dureeMesure.inMilliseconds,
        inInclusiveRange(300, 450),
      );
    });

    testWidgets('respecte la préférence système de mouvement réduit', (
      tester,
    ) async {
      Duration? dureeNormale;
      bool? reduitNormal;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Builder(
            builder: (context) {
              dureeNormale = AnimationsBudget.dureeEffective(
                context,
                AnimationsBudget.dureeMesure,
              );
              reduitNormal = AnimationsBudget.animationsReduites(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(dureeNormale, AnimationsBudget.dureeMesure);
      expect(reduitNormal, isFalse);

      Duration? dureeReduite;
      bool? reduitActif;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              dureeReduite = AnimationsBudget.dureeEffective(
                context,
                AnimationsBudget.dureeMesure,
              );
              reduitActif = AnimationsBudget.animationsReduites(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(dureeReduite, Duration.zero);
      expect(reduitActif, isTrue);
    });
  });

  group('MontantAnime', () {
    testWidgets('affiche immédiatement le montant initial sans compteur à zéro', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MontantAnime(
              montant: 50000,
              formateur: FormatMontant.afficherAvecDevise,
              style: Styles.texteMontant,
            ),
          ),
        ),
      );

      expect(find.text(FormatMontant.afficherAvecDevise(50000)), findsOneWidget);
    });

    testWidgets('interpole fluidement lors d’une variation de montant', (
      tester,
    ) async {
      final ValueNotifier<int> montant = ValueNotifier<int>(10000);
      addTearDown(montant.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<int>(
              valueListenable: montant,
              builder: (_, valeur, _) => MontantAnime(
                montant: valeur,
                formateur: FormatMontant.afficherAvecDevise,
                style: Styles.texteMontant,
              ),
            ),
          ),
        ),
      );

      expect(find.text(FormatMontant.afficherAvecDevise(10000)), findsOneWidget);

      montant.value = 50000;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final String texteIntermediaire = tester.widget<Text>(find.byType(Text)).data!;
      expect(texteIntermediaire, isNot(FormatMontant.afficherAvecDevise(10000)));
      expect(texteIntermediaire, isNot(FormatMontant.afficherAvecDevise(50000)));

      await tester.pumpAndSettle();
      expect(find.text(FormatMontant.afficherAvecDevise(50000)), findsOneWidget);
    });

    testWidgets('bascule instantanément quand le mouvement réduit est actif', (
      tester,
    ) async {
      final ValueNotifier<int> montant = ValueNotifier<int>(10000);
      addTearDown(montant.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<int>(
                valueListenable: montant,
                builder: (_, valeur, _) => MontantAnime(
                  montant: valeur,
                  formateur: FormatMontant.afficherAvecDevise,
                  style: Styles.texteMontant,
                ),
              ),
            ),
          ),
        ),
      );

      montant.value = 80000;
      await tester.pump();
      expect(find.text(FormatMontant.afficherAvecDevise(80000)), findsOneWidget);
    });

    testWidgets(
      'gère une interruption en cours d’animation et les montants négatifs',
      (tester) async {
        final ValueNotifier<int> montant = ValueNotifier<int>(-25000);
        addTearDown(montant.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<int>(
                valueListenable: montant,
                builder: (_, valeur, _) => MontantAnime(
                  montant: valeur,
                  formateur: FormatMontant.afficherAvecDevise,
                  style: Styles.texteMontant,
                ),
              ),
            ),
          ),
        );

        expect(
          find.text(FormatMontant.afficherAvecDevise(-25000)),
          findsOneWidget,
        );

        montant.value = 75000;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        // Interruption avant la fin : nouvelle cible
        montant.value = 10000;
        await tester.pump();
        await tester.pumpAndSettle();
        expect(
          find.text(FormatMontant.afficherAvecDevise(10000)),
          findsOneWidget,
        );
      },
    );
  });

  group('SoldeWidget animé', () {
    testWidgets(
      'anime la variation du solde après chargement initial sans casser le premier affichage',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);
        final String aujourdHui = DateTime.now().toIso8601String();

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => DatabaseProvider(database: dao)..listenTransactions(),
            child: const MaterialApp(home: Scaffold(body: SoldeWidget())),
          ),
        );

        await dao.emit([
          buildTransaction(id: 1, montant: 100000, type: 'Revenu', date: aujourdHui),
        ]);
        await tester.pump();
        // Premier affichage : instantané
        expect(find.text(FormatMontant.afficherAvecDevise(100000)), findsOneWidget);

        // Nouvelle opération : transition fluide du solde
        await dao.emit([
          buildTransaction(id: 1, montant: 100000, type: 'Revenu', date: aujourdHui),
          buildTransaction(id: 2, montant: 40000, type: 'Depense', date: aujourdHui),
        ]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        expect(find.text(FormatMontant.afficherAvecDevise(100000)), findsNothing);
        expect(find.text(FormatMontant.afficherAvecDevise(60000)), findsNothing);

        await tester.pumpAndSettle();
        expect(find.text(FormatMontant.afficherAvecDevise(60000)), findsOneWidget);
      },
    );
  });

  group('Jauges financières animées', () {
    testWidgets(
      'JaugeBudget anime sa progression lors d’une variation et respecte le mouvement réduit',
      (tester) async {
        final ValueNotifier<TotauxBudget> totaux = ValueNotifier<TotauxBudget>(
          const TotauxBudget(alloue: 100000, depense: 20000, apporte: 0),
        );
        addTearDown(totaux.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<TotauxBudget>(
                valueListenable: totaux,
                builder: (_, valeur, _) => JaugeBudget(totaux: valeur),
              ),
            ),
          ),
        );

        expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);

        totaux.value = const TotauxBudget(alloue: 100000, depense: 80000, apporte: 0);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.binding.hasScheduledFrame, isTrue);

        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel('Jauge À surveiller, 80 %'),
          findsOneWidget,
        );

        // En mode mouvement réduit : durée nulle, aucune frame animée en attente.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: ValueListenableBuilder<TotauxBudget>(
                  valueListenable: totaux,
                  builder: (_, valeur, _) => JaugeBudget(totaux: valeur),
                ),
              ),
            ),
          ),
        );
        totaux.value = const TotauxBudget(alloue: 100000, depense: 100000, apporte: 0);
        await tester.pump();
        final TweenAnimationBuilder<double> builderReduit = tester.widget(
          find.byType(TweenAnimationBuilder<double>),
        );
        expect(builderReduit.duration, Duration.zero);
      },
    );

    testWidgets(
      'ObjectifCard interpole la barre d’épargne et bascule instantanément en mouvement réduit',
      (tester) async {
        final ObjectifEpargne objectif = ObjectifEpargne(
          id: 1,
          nom: 'Fonds d’urgence',
          cible: 100000,
        );
        final ValueNotifier<int> epargne = ValueNotifier<int>(20000);
        addTearDown(epargne.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ValueListenableBuilder<int>(
                valueListenable: epargne,
                builder: (_, valeur, _) => ObjectifCard(
                  objectif: objectif,
                  epargne: valeur,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );

        LinearProgressIndicator indicateur() =>
            tester.widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            );

        expect(indicateur().value, closeTo(0.2, 0.001));

        epargne.value = 70000;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(indicateur().value, greaterThan(0.2));
        expect(indicateur().value, lessThan(0.7));

        await tester.pumpAndSettle();
        expect(indicateur().value, closeTo(0.7, 0.001));

        // Mouvement réduit : saut instantané à 90 %
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: Scaffold(
                body: ValueListenableBuilder<int>(
                  valueListenable: epargne,
                  builder: (_, valeur, _) => ObjectifCard(
                    objectif: objectif,
                    epargne: valeur,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );

        epargne.value = 90000;
        await tester.pump();
        expect(indicateur().value, closeTo(0.9, 0.001));
      },
    );
  });

  group('Transitions sobres et retour tactile', () {
    testWidgets('BudgetCard anime sa bordure de sélection', (tester) async {
      final Budget budget = Budget(id: 1, nom: 'Maison', alloue: 100000);
      const TotauxBudget totaux = TotauxBudget(
        alloue: 100000,
        depense: 30000,
        apporte: 0,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.clair,
          home: Scaffold(
            body: BudgetCard(
              budget: budget,
              totaux: totaux,
              selectionnee: true,
              onTap: () {},
            ),
          ),
        ),
      );

      final AnimatedContainer conteneur = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      expect(conteneur.duration, AnimationsBudget.dureeEtat);
    });

    testWidgets(
      'AccueilScreen applique un retour d’enfoncement sobre sur les actions rapides',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    DatabaseProvider(database: dao)..listenTransactions(),
              ),
              ChangeNotifierProvider(
                create: (_) => ModifierTransactionViewProvider(),
              ),
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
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
        await tester.pump();
        await tester.pump();

        final Finder actionDepense = find.text('Dépense');
        expect(actionDepense, findsOneWidget);

        final Finder scaleDepense = find.ancestor(
          of: actionDepense,
          matching: find.byType(AnimatedScale),
        );
        expect(scaleDepense, findsOneWidget);
        expect(tester.widget<AnimatedScale>(scaleDepense).scale, 1.0);

        final TestGesture geste = await tester.startGesture(
          tester.getCenter(actionDepense),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.widget<AnimatedScale>(scaleDepense).scale, lessThan(1.0));

        await geste.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.widget<AnimatedScale>(scaleDepense).scale, 1.0);
      },
    );

    testWidgets(
      'ResponsiveShell anime sobrement le changement d’onglet tout en gardant les onglets inactifs offstage',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    DatabaseProvider(database: dao)..listenTransactions(),
              ),
              ChangeNotifierProvider(
                create: (_) => ModifierTransactionViewProvider(),
              ),
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ],
            child: MaterialApp(
              theme: AppTheme.clair,
              home: ResponsiveShell(
                localAuth: FakeLocalAuth(estDisponible: false),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Épargne'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final Finder transition = find.byKey(
          const ValueKey('transition_onglet_mobile'),
        );
        expect(transition, findsOneWidget);
        final Opacity opacite = tester.widget<Opacity>(
          find.descendant(of: transition, matching: find.byType(Opacity)).first,
        );
        expect(opacite.opacity, greaterThan(0.85));
        expect(opacite.opacity, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 300));
        final Opacity opaciteFinale = tester.widget<Opacity>(
          find.descendant(of: transition, matching: find.byType(Opacity)).first,
        );
        expect(opaciteFinale.opacity, 1.0);
      },
    );
  });
}
