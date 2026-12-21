import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/core/theme/constants.dart';
import 'package:suivi_budget/features/budgets/models/budget.dart';
import 'package:suivi_budget/features/home/models/etat_animation_solde.dart';
import 'package:suivi_budget/features/transactions/models/etat_liste_transactions.dart';
import 'package:suivi_budget/core/navigation/etat_navigation.dart';
import 'package:suivi_budget/core/helpers/animations_budget.dart';
import 'package:suivi_budget/features/budgets/helpers/calcul_budget.dart';
import 'package:suivi_budget/core/helpers/format_montant.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/core/database/database_provider.dart';
import 'package:suivi_budget/features/transactions/providers/modifier_transaction_view_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/home/views/accueil_screen.dart';
import 'package:suivi_budget/features/budgets/views/widgets/budget_card.dart';
import 'package:suivi_budget/features/budgets/views/widgets/jauge_budget.dart';
import 'package:suivi_budget/features/savings/views/widgets/objectif_card.dart';
import 'package:suivi_budget/core/widgets/montant_anime.dart';
import 'package:suivi_budget/core/navigation/responsive_shell.dart';
import 'package:suivi_budget/features/home/views/widgets/solde_widget.dart';
import 'package:suivi_budget/core/widgets/transition_douce.dart';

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

  group('EtatAnimationSolde', () {
    test(
      'reste inerte au premier chargement ou après une erreur initiale, anime ensuite et se réinitialise sur rechargement',
      () {
        EtatAnimationSolde etat = EtatAnimationSolde.enAttenteInitiale;
        expect(etat.doitAnimer, isFalse);

        etat = etat.apresEtatListe(const EtatListeChargement());
        expect(etat, EtatAnimationSolde.enAttenteInitiale);
        expect(etat.doitAnimer, isFalse);

        // Une erreur avant le premier jeu de données ne déverrouille pas l'animation.
        etat = etat.apresEtatListe(const EtatListeErreur(messageErreurListe));
        expect(etat, EtatAnimationSolde.enAttenteInitiale);
        expect(etat.doitAnimer, isFalse);

        // Premier chargement réel : affichage instantané, passage à premierAffichage.
        etat = etat.apresEtatListe(
          EtatListePret(transactions: [buildTransaction(id: 1, montant: 5000)]),
        );
        expect(etat, EtatAnimationSolde.premierAffichage);
        expect(etat.doitAnimer, isFalse);

        // Mise à jour suivante : passage à variationsAnimees.
        etat = etat.apresEtatListe(
          EtatListePret(
            transactions: [buildTransaction(id: 1, montant: 12000)],
          ),
        );
        expect(etat, EtatAnimationSolde.variationsAnimees);
        expect(etat.doitAnimer, isTrue);

        // Une erreur en cours de vie suspend l'animation mais conserve la
        // capacité à animer la prochaine variation réelle.
        etat = etat.apresEtatListe(const EtatListeErreur(messageErreurListe));
        expect(etat, EtatAnimationSolde.premierAffichage);
        expect(etat.doitAnimer, isFalse);

        etat = etat.apresEtatListe(
          EtatListePret(
            transactions: [buildTransaction(id: 1, montant: 15000)],
          ),
        );
        expect(etat, EtatAnimationSolde.variationsAnimees);
        expect(etat.doitAnimer, isTrue);

        // Rechargement ultérieur : réinitialise le cycle.
        etat = etat.apresEtatListe(const EtatListeChargement());
        expect(etat, EtatAnimationSolde.enAttenteInitiale);
        expect(etat.doitAnimer, isFalse);
      },
    );
  });

  group('TransitionDouce', () {
    testWidgets(
      'déclenche la transition uniquement sur changement de valeur et respecte le mouvement réduit',
      (tester) async {
        final ValueNotifier<int> valeur = ValueNotifier<int>(0);
        final ValueNotifier<int> compteurRebuild = ValueNotifier<int>(0);
        final ValueNotifier<bool> reduit = ValueNotifier<bool>(false);
        addTearDown(valeur.dispose);
        addTearDown(compteurRebuild.dispose);
        addTearDown(reduit.dispose);

        await tester.pumpWidget(
          ValueListenableBuilder<bool>(
            valueListenable: reduit,
            builder: (_, modeReduit, _) => MediaQuery(
              data: MediaQueryData(disableAnimations: modeReduit),
              child: MaterialApp(
                home: Scaffold(
                  body: ValueListenableBuilder<int>(
                    valueListenable: valeur,
                    builder: (_, v, _) => ValueListenableBuilder<int>(
                      valueListenable: compteurRebuild,
                      builder: (_, c, _) => TransitionDouce<int>(
                        valeur: v,
                        opaciteInitiale: 0.5,
                        decalageY: 6.0,
                        child: Text('Contenu $v-$c'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        Opacity opaciteCourante() => tester.widget<Opacity>(
          find.descendant(
            of: find.byType(TransitionDouce<int>),
            matching: find.byType(Opacity),
          ),
        );

        // État initial stable : opacité 1.0
        expect(opaciteCourante().opacity, 1.0);

        // Rebuild sans changement de `valeur` : aucune transition déclenchée.
        compteurRebuild.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(opaciteCourante().opacity, 1.0);

        // Changement de `valeur` : transition douce en cours.
        valeur.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(opaciteCourante().opacity, greaterThan(0.5));
        expect(opaciteCourante().opacity, lessThan(1.0));

        await tester.pumpAndSettle();
        expect(opaciteCourante().opacity, 1.0);

        // En mouvement réduit : aucune animation intermédiaire.
        reduit.value = true;
        await tester.pump();
        valeur.value = 2;
        await tester.pump();
        expect(opaciteCourante().opacity, 1.0);
      },
    );

    testWidgets(
      'borne l’opacité avec une courbe à dépassement et interrompt le contrôleur si le mouvement réduit s’active en vol',
      (tester) async {
        final ValueNotifier<int> valeur = ValueNotifier<int>(0);
        final ValueNotifier<bool> reduit = ValueNotifier<bool>(false);
        addTearDown(valeur.dispose);
        addTearDown(reduit.dispose);

        await tester.pumpWidget(
          ValueListenableBuilder<bool>(
            valueListenable: reduit,
            builder: (_, modeReduit, _) => MediaQuery(
              data: MediaQueryData(disableAnimations: modeReduit),
              child: MaterialApp(
                home: Scaffold(
                  body: ValueListenableBuilder<int>(
                    valueListenable: valeur,
                    builder: (_, v, _) => TransitionDouce<int>(
                      valeur: v,
                      courbe: Curves.easeOutBack,
                      opaciteInitiale: 0.5,
                      decalageY: 6.0,
                      child: Text('Contenu $v'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        Opacity opaciteCourante() => tester.widget<Opacity>(
          find.descendant(
            of: find.byType(TransitionDouce<int>),
            matching: find.byType(Opacity),
          ),
        );

        // Courbe avec dépassement > 1.0 : ne lève pas d'assertion Opacity.
        valeur.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(opaciteCourante().opacity, inInclusiveRange(0.0, 1.0));
        await tester.pumpAndSettle();
        expect(opaciteCourante().opacity, 1.0);

        // Activation du mouvement réduit en plein vol : fige le contrôleur
        // immédiatement et ne revient pas en arrière si on désactive ensuite.
        valeur.value = 2;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(opaciteCourante().opacity, lessThan(1.0));

        reduit.value = true;
        await tester.pump();
        expect(opaciteCourante().opacity, 1.0);
        // La frame déjà planifiée au début du tick s'écoule sans en replanifier.
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, isFalse);

        reduit.value = false;
        await tester.pump();
        expect(opaciteCourante().opacity, 1.0);
      },
    );

    testWidgets(
      'poursuit la transition si MediaQuery change sans activer le mouvement réduit',
      (tester) async {
        final ValueNotifier<int> valeur = ValueNotifier<int>(0);
        final ValueNotifier<double> echelleTexte = ValueNotifier<double>(1.0);
        addTearDown(valeur.dispose);
        addTearDown(echelleTexte.dispose);

        await tester.pumpWidget(
          ValueListenableBuilder<double>(
            valueListenable: echelleTexte,
            builder: (_, facteur, _) => MediaQuery(
              data: MediaQueryData(
                disableAnimations: false,
                textScaler: TextScaler.linear(facteur),
              ),
              child: MaterialApp(
                home: Scaffold(
                  body: ValueListenableBuilder<int>(
                    valueListenable: valeur,
                    builder: (_, v, _) => TransitionDouce<int>(
                      valeur: v,
                      opaciteInitiale: 0.0,
                      decalageY: 6.0,
                      child: Text('Contenu $v'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        Opacity opaciteCourante() => tester.widget<Opacity>(
          find.descendant(
            of: find.byType(TransitionDouce<int>),
            matching: find.byType(Opacity),
          ),
        );

        valeur.value = 1;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        expect(opaciteCourante().opacity, lessThan(1.0));

        // Changement de MediaQuery (textScaler) avec disableAnimations=false :
        // la transition en cours ne doit pas être interrompue prématurément.
        echelleTexte.value = 1.15;
        await tester.pump();
        expect(opaciteCourante().opacity, lessThan(1.0));

        await tester.pumpAndSettle();
        expect(opaciteCourante().opacity, 1.0);
      },
    );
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

    testWidgets(
      'expose immédiatement le montant cible aux lecteurs d’écran pendant l’animation',
      (tester) async {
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

        montant.value = 50000;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        // Le texte visuel est en cours d'interpolation, mais la sémantique
        // annonce directement la valeur financière exacte.
        expect(find.text(FormatMontant.afficherAvecDevise(50000)), findsNothing);
        expect(
          find.bySemanticsLabel(FormatMontant.afficherAvecDevise(50000)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'fige immédiatement sur la cible si le mouvement réduit ou animer=false est activé en vol',
      (tester) async {
        final ValueNotifier<int> montant = ValueNotifier<int>(10000);
        final ValueNotifier<bool> reduit = ValueNotifier<bool>(false);
        final ValueNotifier<bool> animer = ValueNotifier<bool>(true);
        addTearDown(montant.dispose);
        addTearDown(reduit.dispose);
        addTearDown(animer.dispose);

        await tester.pumpWidget(
          ValueListenableBuilder<bool>(
            valueListenable: reduit,
            builder: (_, modeReduit, _) => MediaQuery(
              data: MediaQueryData(disableAnimations: modeReduit),
              child: MaterialApp(
                home: Scaffold(
                  body: ValueListenableBuilder<int>(
                    valueListenable: montant,
                    builder: (_, valeur, _) => ValueListenableBuilder<bool>(
                      valueListenable: animer,
                      builder: (_, estAnime, _) => MontantAnime(
                        montant: valeur,
                        animer: estAnime,
                        formateur: FormatMontant.afficherAvecDevise,
                        style: Styles.texteMontant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        montant.value = 50000;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(FormatMontant.afficherAvecDevise(50000)), findsNothing);

        // Activation du mouvement réduit en plein vol : fige le contrôleur
        // immédiatement et ne revient pas sur une valeur intermédiaire ensuite.
        reduit.value = true;
        await tester.pump();
        expect(
          find.text(FormatMontant.afficherAvecDevise(50000)),
          findsOneWidget,
        );
        await tester.pump();
        expect(tester.binding.hasScheduledFrame, isFalse);

        // Second scénario : réactiver les animations reste sur la cible,
        // puis désactivation de `animer` en vol
        reduit.value = false;
        await tester.pump();
        expect(
          find.text(FormatMontant.afficherAvecDevise(50000)),
          findsOneWidget,
        );
        montant.value = 90000;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(FormatMontant.afficherAvecDevise(90000)), findsNothing);

        animer.value = false;
        await tester.pump();
        expect(
          find.text(FormatMontant.afficherAvecDevise(90000)),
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

    testWidgets(
      'masque immédiatement le solde dès la première frame et respecte le mouvement réduit',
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
          buildTransaction(id: 1, montant: 80000, type: 'Revenu', date: aujourdHui),
        ]);
        await tester.pump();
        expect(find.text(FormatMontant.afficherAvecDevise(80000)), findsOneWidget);

        // Basculement vers masqué : confidentialité immédiate dès la 1re frame.
        await tester.tap(find.byTooltip('Masquer le solde'));
        await tester.pump();
        expect(find.text(FormatMontant.afficherAvecDevise(80000)), findsNothing);
        expect(find.text('******'), findsWidgets);

        await tester.pump(const Duration(milliseconds: 80));
        final Opacity opaciteEnCours = tester.widget<Opacity>(
          find.ancestor(
            of: find.text('******').first,
            matching: find.byType(Opacity),
          ),
        );
        expect(opaciteEnCours.opacity, greaterThan(0.0));
        expect(opaciteEnCours.opacity, lessThan(1.0));

        await tester.pumpAndSettle();
        final Opacity opaciteFinale = tester.widget<Opacity>(
          find.ancestor(
            of: find.text('******').first,
            matching: find.byType(Opacity),
          ),
        );
        expect(opaciteFinale.opacity, 1.0);
      },
    );

    testWidgets(
      'n’anime pas artificiellement depuis zéro si le premier flux échoue puis récupère',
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

        await dao.emitError(StateError('lecture interrompue'));
        await tester.pump();

        await dao.emit([
          buildTransaction(id: 1, montant: 75000, type: 'Revenu', date: aujourdHui),
        ]);
        await tester.pump();
        expect(find.text(FormatMontant.afficherAvecDevise(75000)), findsOneWidget);
      },
    );

    testWidgets(
      'un changement de Theme ou de MediaQuery ne fait pas avancer prématurément l’état d’animation du solde',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);
        final ValueNotifier<ThemeData> theme = ValueNotifier<ThemeData>(
          AppTheme.clair,
        );
        final ValueNotifier<double> facteurTexte = ValueNotifier<double>(1.0);
        addTearDown(theme.dispose);
        addTearDown(facteurTexte.dispose);
        final String aujourdHui = DateTime.now().toIso8601String();

        await tester.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => DatabaseProvider(database: dao)
              ..listenTransactions()
              ..listenDonneesV2(),
            child: ValueListenableBuilder<ThemeData>(
              valueListenable: theme,
              builder: (_, themeCourant, _) => ValueListenableBuilder<double>(
                valueListenable: facteurTexte,
                builder: (_, facteur, _) => MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(facteur)),
                  child: MaterialApp(
                    theme: themeCourant,
                    home: const Scaffold(body: SoldeWidget()),
                  ),
                ),
              ),
            ),
          ),
        );

        // Premier chargement réel : état `premierAffichage` -> `doitAnimer == false`.
        await dao.emit([
          buildTransaction(id: 1, montant: 90000, type: 'Revenu', date: aujourdHui),
        ]);
        await tester.pump();

        List<MontantAnime> montants() =>
            tester.widgetList<MontantAnime>(find.byType(MontantAnime)).toList();

        expect(montants(), isNotEmpty);
        expect(montants().every((m) => !m.animer), isTrue);

        // Changement de Theme, de MediaQuery et notification DatabaseProvider
        // hors transactions (budgets) : `database.etatListe` n'a pas changé ->
        // ne doit pas avancer.
        theme.value = AppTheme.sombre;
        await tester.pump();
        expect(montants().every((m) => !m.animer), isTrue);

        facteurTexte.value = 1.25;
        await tester.pump();
        expect(montants().every((m) => !m.animer), isTrue);

        await dao.emitBudgets([Budget(id: 1, nom: 'Maison', alloue: 50000)]);
        await tester.pump();
        expect(montants().every((m) => !m.animer), isTrue);

        // Changement réel de données : passe à `variationsAnimees` -> `animer == true`.
        await dao.emit([
          buildTransaction(id: 1, montant: 90000, type: 'Revenu', date: aujourdHui),
          buildTransaction(id: 2, montant: 30000, type: 'Depense', date: aujourdHui),
        ]);
        await tester.pump();
        expect(montants().every((m) => m.animer), isTrue);

        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text(FormatMontant.afficherAvecDevise(90000)), findsNothing);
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

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.clair,
            home: Scaffold(
              body: BudgetCard(
                budget: budget,
                totaux: totaux,
                selectionnee: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      final AnimatedContainer conteneurReduit = tester
          .widget<AnimatedContainer>(find.byType(AnimatedContainer));
      expect(conteneurReduit.duration, Duration.zero);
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
      'AccueilScreen désactive le retour d’échelle des actions rapides en mouvement réduit',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MultiProvider(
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
          ),
        );
        await dao.emit([]);
        await tester.pump();
        await tester.pump();

        final Finder actionDepense = find.text('Dépense');
        final Finder scaleDepense = find.ancestor(
          of: actionDepense,
          matching: find.byType(AnimatedScale),
        );
        final TestGesture geste = await tester.startGesture(
          tester.getCenter(actionDepense),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.widget<AnimatedScale>(scaleDepense).scale, 1.0);
        await geste.cancel();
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

        // Vérifie que l'IndexedStack conserve les autres écrans hors écran.
        final IndexedStack stack = tester.widget<IndexedStack>(
          find.descendant(of: transition, matching: find.byType(IndexedStack)),
        );
        expect(stack.index, 2);
        expect(
          find.byKey(const ValueKey('accueil_shell'), skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('accueil_shell'), skipOffstage: true),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ResponsiveShell anime le changement d’onglet sur tablette (rail) et reste instantané en mouvement réduit',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        addTearDown(dao.close);
        tester.view.physicalSize = const Size(900, 800);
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
            of: find.byType(NavigationRail),
            matching: find.byIcon(EtatNavigation.budgets.icone),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));

        final Finder transitionRail = find.byKey(
          const ValueKey('transition_onglet_rail'),
        );
        expect(transitionRail, findsOneWidget);
        final Opacity opacite = tester.widget<Opacity>(
          find.descendant(of: transitionRail, matching: find.byType(Opacity)).first,
        );
        expect(opacite.opacity, greaterThan(0.85));
        expect(opacite.opacity, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester
              .widget<Opacity>(
                find
                    .descendant(
                      of: transitionRail,
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          1.0,
        );

        // En mode mouvement réduit, la transition d'onglet est instantanée.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(900, 800),
              disableAnimations: true,
            ),
            child: MultiProvider(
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
          ),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(EtatNavigation.epargne.icone),
          ),
        );
        await tester.pump();
        expect(
          tester
              .widget<Opacity>(
                find
                    .descendant(
                      of: transitionRail,
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          1.0,
        );
      },
    );
  });
}
