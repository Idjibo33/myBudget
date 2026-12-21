import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:suivi_budget/features/settings/models/etat_rappels.dart';
import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';
import 'package:suivi_budget/features/settings/helpers/planification_rappels.dart';
import 'package:suivi_budget/features/savings/models/objectif_epargne.dart';
import 'package:suivi_budget/features/settings/providers/rappels_provider.dart';
import 'package:suivi_budget/core/theme/theme_provider.dart';
import 'package:suivi_budget/features/settings/services/rappels_service.dart';
import 'package:suivi_budget/features/settings/views/profil_screen.dart';

import 'fixtures/fakes.dart';

class _FakeRappelsService implements RappelsService {
  @override
  final bool estSupporte;

  bool permissionAccordee;
  bool reglagesOuverts = false;
  @override
  bool get peutOuvrirReglages => true;

  @override
  Future<bool> ouvrirReglages() async {
    reglagesOuverts = true;
    return true;
  }

  @override
  Future<bool?> lirePermission() async => permissionAccordee;
  int appelsInitialiser = 0;
  int appelsDemanderPermission = 0;
  int appelsAnnulerSaisie = 0;
  int appelsAnnulerEpargne = 0;

  DateTime? derniereDateSaisie;
  FrequenceRappel? derniereFrequenceSaisie;
  List<RappelEcheancePlanifie> derniersRappelsEpargne = const [];

  _FakeRappelsService({
    this.estSupporte = true,
    this.permissionAccordee = true,
  });

  @override
  Future<bool> initialiser() async {
    appelsInitialiser++;
    return estSupporte;
  }

  @override
  Future<bool> demanderPermission() async {
    appelsDemanderPermission++;
    return estSupporte && permissionAccordee;
  }

  @override
  Future<bool> planifierRappelSaisie({
    required DateTime prochaineDate,
    required FrequenceRappel frequence,
    required String titre,
    required String corps,
  }) async {
    derniereDateSaisie = prochaineDate;
    derniereFrequenceSaisie = frequence;
    return true;
  }

  @override
  Future<void> annulerRappelSaisie() async {
    appelsAnnulerSaisie++;
    derniereDateSaisie = null;
  }

  @override
  Future<void> synchroniserRappelsEcheances(
    List<RappelEcheancePlanifie> rappels,
  ) async {
    derniersRappelsEpargne = List<RappelEcheancePlanifie>.of(rappels);
  }

  @override
  Future<void> annulerRappelsEcheances() async {
    appelsAnnulerEpargne++;
    derniersRappelsEpargne = const [];
  }
}

void main() {
  group('PreferencesRappels & FrequenceRappel', () {
    test('désactivé par défaut et sérialisation JSON réversible', () {
      const PreferencesRappels defaut = PreferencesRappels();
      expect(defaut.saisieActive, isFalse);
      expect(defaut.echeancesEpargneActives, isFalse);
      expect(defaut.estAuMoinsUnRappelActif, isFalse);
      expect(defaut.frequence, FrequenceRappel.quotidien);
      expect(defaut.heureFormatee, '20:00');

      const PreferencesRappels personnalise = PreferencesRappels(
        saisieActive: true,
        frequence: FrequenceRappel.mensuel,
        heure: 9,
        minute: 5,
        jourSemaine: DateTime.wednesday,
        jourMois: 15,
        echeancesEpargneActives: true,
      );
      final PreferencesRappels restaure = PreferencesRappels.depuisJsonBrut(
        personnalise.toJsonString(),
      );
      expect(restaure, personnalise);
      expect(restaure.resumeSaisie(), 'Le 15 du mois à 09:05');
    });

    test('résumé lisible pour chaque fréquence et JSON corrompu toléré', () {
      expect(
        const PreferencesRappels(
          frequence: FrequenceRappel.quotidien,
          heure: 20,
          minute: 0,
        ).resumeSaisie(),
        'Tous les jours à 20:00',
      );
      expect(
        const PreferencesRappels(
          frequence: FrequenceRappel.hebdomadaire,
          jourSemaine: DateTime.monday,
          heure: 18,
          minute: 30,
        ).resumeSaisie(),
        'Chaque lundi à 18:30',
      );
      expect(
        const PreferencesRappels(
          frequence: FrequenceRappel.mensuel,
          jourMois: 1,
          heure: 8,
          minute: 0,
        ).resumeSaisie(),
        'Le 1er du mois à 08:00',
      );
      expect(
        PreferencesRappels.depuisJsonBrut('{invalide'),
        const PreferencesRappels(),
      );
      expect(FrequenceRappel.depuisCode('inconnu'), FrequenceRappel.quotidien);
    });
  });

  group('prochaineOccurrenceSaisie', () {
    test('quotidien : même jour si futur, lendemain si passé ou égal', () {
      const PreferencesRappels prefs = PreferencesRappels(
        frequence: FrequenceRappel.quotidien,
        heure: 20,
        minute: 0,
      );
      expect(
        prochaineOccurrenceSaisie(prefs, DateTime(2026, 6, 10, 19, 59)),
        DateTime(2026, 6, 10, 20, 0),
      );
      expect(
        prochaineOccurrenceSaisie(prefs, DateTime(2026, 6, 10, 20, 0)),
        DateTime(2026, 6, 11, 20, 0),
      );
      expect(
        prochaineOccurrenceSaisie(prefs, DateTime(2026, 6, 10, 21, 15)),
        DateTime(2026, 6, 11, 20, 0),
      );
    });

    test('hebdomadaire : prochain jour de semaine strictement futur', () {
      // 2026-06-10 est un mercredi (weekday == 3).
      const PreferencesRappels mercredi = PreferencesRappels(
        frequence: FrequenceRappel.hebdomadaire,
        jourSemaine: DateTime.wednesday,
        heure: 18,
        minute: 0,
      );
      expect(
        prochaineOccurrenceSaisie(mercredi, DateTime(2026, 6, 10, 17, 0)),
        DateTime(2026, 6, 10, 18, 0),
      );
      expect(
        prochaineOccurrenceSaisie(mercredi, DateTime(2026, 6, 10, 18, 30)),
        DateTime(2026, 6, 17, 18, 0),
      );

      const PreferencesRappels dimanche = PreferencesRappels(
        frequence: FrequenceRappel.hebdomadaire,
        jourSemaine: DateTime.sunday,
        heure: 20,
        minute: 0,
      );
      expect(
        prochaineOccurrenceSaisie(dimanche, DateTime(2026, 6, 10, 10, 0)),
        DateTime(2026, 6, 14, 20, 0),
      );
    });

    test('mensuel : gère février (28/29) et passage en janvier', () {
      const PreferencesRappels finDeMois = PreferencesRappels(
        frequence: FrequenceRappel.mensuel,
        jourMois: 31,
        heure: 9,
        minute: 0,
      );
      // Année non bissextile : 28 février 2026.
      expect(
        prochaineOccurrenceSaisie(finDeMois, DateTime(2026, 2, 10, 8, 0)),
        DateTime(2026, 2, 28, 9, 0),
      );
      // Année bissextile : 29 février 2028.
      expect(
        prochaineOccurrenceSaisie(finDeMois, DateTime(2028, 2, 10, 8, 0)),
        DateTime(2028, 2, 29, 9, 0),
      );
      // Décembre déjà passé → janvier année suivante.
      expect(
        prochaineOccurrenceSaisie(finDeMois, DateTime(2026, 12, 31, 10, 0)),
        DateTime(2027, 1, 31, 9, 0),
      );
    });
  });

  group('calculerRappelsEcheances', () {
    test('génère J-7 et J-1 futurs, ignore archivés, sans date ou passés', () {
      final DateTime maintenant = DateTime(2026, 6, 10, 12, 0);
      final List<ObjectifEpargne> objectifs = <ObjectifEpargne>[
        ObjectifEpargne(
          id: 1,
          nom: 'Vacances',
          cible: 200000,
          dateCible: '2026-06-20',
        ),
        ObjectifEpargne(
          id: 2,
          nom: 'PC portable',
          cible: 500000,
          dateCible: '2026-06-13',
        ),
        ObjectifEpargne(
          id: 3,
          nom: 'Déjà passé',
          cible: 100000,
          dateCible: '2026-06-10',
        ),
        ObjectifEpargne(
          id: 4,
          nom: 'Archivé',
          cible: 100000,
          dateCible: '2026-06-25',
          archive: true,
        ),
        ObjectifEpargne(id: 5, nom: 'Sans date', cible: 100000),
      ];

      final List<RappelEcheancePlanifie> rappels = calculerRappelsEcheances(
        objectifs,
        maintenant: maintenant,
      );

      // Objectif 1 : J-7 (13 juin) + J-1 (19 juin)
      // Objectif 2 : J-7 (6 juin, passé) ignoré, J-1 (12 juin) retenu
      expect(rappels.length, 3);
      expect(rappels[0].objectifId, 2);
      expect(rappels[0].joursAvant, 1);
      expect(rappels[0].dateEnvoi, DateTime(2026, 6, 12, 9, 0));

      expect(rappels[1].objectifId, 1);
      expect(rappels[1].joursAvant, 7);
      expect(rappels[1].dateEnvoi, DateTime(2026, 6, 13, 9, 0));

      expect(rappels[2].objectifId, 1);
      expect(rappels[2].joursAvant, 1);
      expect(rappels[2].dateEnvoi, DateTime(2026, 6, 19, 9, 0));

      // Identifiants tous distincts et >= idBaseNotificationEpargne
      final Set<int> ids = rappels.map((r) => r.id).toSet();
      expect(ids.length, 3);
      expect(ids.every((id) => id >= idBaseNotificationEpargne), isTrue);
    });
  });

  group('RappelsProvider', () {
    test(
      'charger() ne demande jamais la permission si désactivé par défaut',
      () async {
        final FakeTransactionDao dao = FakeTransactionDao();
        final _FakeRappelsService service = _FakeRappelsService();
        final RappelsProvider provider = RappelsProvider(
          database: dao,
          service: service,
          horloge: () => DateTime(2026, 6, 10, 10, 0),
        );

        await provider.charger();

        expect(provider.preferences.saisieActive, isFalse);
        expect(provider.preferences.echeancesEpargneActives, isFalse);
        expect(service.appelsDemanderPermission, 0);
        expect(provider.etatPermission, isA<PermissionRappelsInconnue>());
      },
    );

    test(
      'activer le rappel de saisie demande la permission puis planifie',
      () async {
        final FakeTransactionDao dao = FakeTransactionDao();
        final _FakeRappelsService service = _FakeRappelsService();
        final RappelsProvider provider = RappelsProvider(
          database: dao,
          service: service,
          horloge: () => DateTime(2026, 6, 10, 10, 0),
        );

        final bool ok = await provider.basculerRappelSaisie(true);

        expect(ok, isTrue);
        expect(service.appelsDemanderPermission, 1);
        expect(provider.etatPermission, isA<PermissionRappelsAccordee>());
        expect(provider.preferences.saisieActive, isTrue);
        expect(service.derniereDateSaisie, DateTime(2026, 6, 10, 20, 0));
        expect(dao.parametres[RappelsProvider.cleParametre], isNotNull);

        await provider.modifierFrequence(FrequenceRappel.hebdomadaire);
        await provider.modifierJourSemaine(DateTime.friday);
        await provider.modifierHeure(const TimeOfDay(hour: 19, minute: 30));

        expect(service.derniereFrequenceSaisie, FrequenceRappel.hebdomadaire);
        expect(service.derniereDateSaisie, DateTime(2026, 6, 12, 19, 30));

        await provider.basculerRappelSaisie(false);
        expect(provider.preferences.saisieActive, isFalse);
        expect(service.appelsAnnulerSaisie, 1);
      },
    );

    test('refus de permission conserve le rappel désactivé', () async {
      final FakeTransactionDao dao = FakeTransactionDao();
      final _FakeRappelsService service = _FakeRappelsService(
        permissionAccordee: false,
      );
      final RappelsProvider provider = RappelsProvider(
        database: dao,
        service: service,
      );

      final bool ok = await provider.basculerRappelSaisie(true);

      expect(ok, isFalse);
      expect(provider.preferences.saisieActive, isFalse);
      expect(provider.etatPermission, isA<PermissionRappelsRefusee>());
      expect(service.derniereDateSaisie, isNull);
    });

    test('synchronise les échéances d’épargne quand activé', () async {
      final FakeTransactionDao dao = FakeTransactionDao();
      final _FakeRappelsService service = _FakeRappelsService();
      final RappelsProvider provider = RappelsProvider(
        database: dao,
        service: service,
        horloge: () => DateTime(2026, 6, 10, 10, 0),
      );

      final ObjectifEpargne objectif = ObjectifEpargne(
        id: 7,
        nom: 'Fonds urgence',
        cible: 300000,
        dateCible: '2026-06-20',
      );
      await provider.synchroniserObjectifs([objectif]);
      expect(service.derniersRappelsEpargne, isEmpty);

      await provider.basculerRappelsEpargne(true);
      expect(service.derniersRappelsEpargne.length, 2);

      await provider.basculerRappelsEpargne(false);
      expect(service.appelsAnnulerEpargne, 1);
      expect(service.derniersRappelsEpargne, isEmpty);
    });

    test(
      'plateforme non supportée expose PermissionRappelsIndisponible',
      () async {
        final FakeTransactionDao dao = FakeTransactionDao();
        final _FakeRappelsService service = _FakeRappelsService(
          estSupporte: false,
        );
        final RappelsProvider provider = RappelsProvider(
          database: dao,
          service: service,
        );

        expect(provider.etatPermission, isA<PermissionRappelsIndisponible>());
        expect(await provider.basculerRappelSaisie(true), isFalse);
      },
    );

    test(
      'charger() ne supprime pas les échéances avant l’arrivée des objectifs',
      () async {
        final FakeTransactionDao dao = FakeTransactionDao();
        await dao.ecrireParametre(
          RappelsProvider.cleParametre,
          const PreferencesRappels(
            echeancesEpargneActives: true,
          ).toJsonString(),
        );
        final _FakeRappelsService service = _FakeRappelsService();
        final RappelsProvider provider = RappelsProvider(
          database: dao,
          service: service,
          horloge: () => DateTime(2026, 6, 10, 10, 0),
        );

        await provider.charger();

        expect(provider.preferences.echeancesEpargneActives, isTrue);
        expect(service.appelsAnnulerEpargne, 0);
      },
    );

    test('FlutterRappelsService désactive les rappels planifiés sur Linux', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        expect(FlutterRappelsService().estSupporte, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('ProfilScreen — section Rappels', () {
    testWidgets(
      'le rappel réactivé à 18 h 31 à Niamey est planifié à 17 h 31 UTC',
      (tester) async {
        final messenger = tester.binding.defaultBinaryMessenger;
        const android = MethodChannel('mybudget/reglages_notifications');
        const notifications = MethodChannel(
          'dexterous.com/flutter/local_notifications',
        );
        bool autorise = false;
        Map<Object?, Object?>? alarme;

        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        AndroidFlutterLocalNotificationsPlugin.registerWith();
        addTearDown(() {
          messenger.setMockMethodCallHandler(android, null);
          messenger.setMockMethodCallHandler(notifications, null);
          debugDefaultTargetPlatformOverride = null;
        });
        messenger.setMockMethodCallHandler(android, (appel) async {
          if (appel.method == 'fuseauHoraire') return 'Africa/Niamey';
          return true;
        });
        messenger.setMockMethodCallHandler(notifications, (appel) async {
          switch (appel.method) {
            case 'initialize':
              return true;
            case 'requestNotificationsPermission':
            case 'areNotificationsEnabled':
              return autorise;
            case 'canScheduleExactNotifications':
              return true;
            case 'zonedSchedule':
              alarme = appel.arguments as Map<Object?, Object?>;
          }
          return null;
        });

        final dao = FakeTransactionDao();
        addTearDown(dao.close);
        final rappels = RappelsProvider(
          database: dao,
          service: FlutterRappelsService(),
          horloge: () => DateTime(2030, 12, 10, 18),
        );
        addTearDown(rappels.dispose);
        await rappels.modifierHeure(const TimeOfDay(hour: 18, minute: 31));
        expect(await rappels.basculerRappelSaisie(true), isFalse);
        expect(await rappels.ouvrirReglages(), isTrue);
        autorise = true;
        await rappels.actualiserPermission();

        expect(alarme, isNotNull);
        expect(alarme!['timeZoneName'], 'Africa/Niamey');
        expect(
          DateTime.parse(alarme!['scheduledDateTimeISO8601'] as String).toUtc(),
          DateTime.utc(2030, 12, 10, 17, 31),
        );
        final details = alarme!['platformSpecifics'] as Map<Object?, Object?>;
        expect(details['scheduleMode'], 'exactAllowWhileIdle');
        expect(details['importance'], Importance.high.value);
        expect(details['priority'], Priority.high.value);
      },
    );

    Map<Object?, Object?>? Function() configurerCanauxAndroid({
      required TestDefaultBinaryMessenger messenger,
      required bool alarmesExactesAutorisees,
    }) {
      const android = MethodChannel('mybudget/reglages_notifications');
      const notifications = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      Map<Object?, Object?>? alarme;

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      addTearDown(() {
        messenger.setMockMethodCallHandler(android, null);
        messenger.setMockMethodCallHandler(notifications, null);
        debugDefaultTargetPlatformOverride = null;
      });
      messenger.setMockMethodCallHandler(android, (appel) async {
        if (appel.method == 'fuseauHoraire') return 'Africa/Niamey';
        return true;
      });
      messenger.setMockMethodCallHandler(notifications, (appel) async {
        switch (appel.method) {
          case 'initialize':
            return true;
          case 'pendingNotificationRequests':
            return <Map<String, Object?>>[];
          case 'canScheduleExactNotifications':
            return alarmesExactesAutorisees;
          case 'zonedSchedule':
            alarme = appel.arguments as Map<Object?, Object?>;
        }
        return null;
      });
      return () => alarme;
    }

    testWidgets(
      'bascule sur inexactAllowWhileIdle si les alarmes exactes sont refusées',
      (tester) async {
        final lireAlarme = configurerCanauxAndroid(
          messenger: tester.binding.defaultBinaryMessenger,
          alarmesExactesAutorisees: false,
        );

        final service = FlutterRappelsService();
        final ok = await service.planifierRappelSaisie(
          prochaineDate: DateTime(2030, 12, 10, 18, 31),
          frequence: FrequenceRappel.quotidien,
          titre: 'Test',
          corps: 'Corps',
        );

        expect(ok, isTrue);
        final alarme = lireAlarme();
        expect(alarme, isNotNull);
        final details = alarme!['platformSpecifics'] as Map<Object?, Object?>;
        expect(details['scheduleMode'], 'inexactAllowWhileIdle');
        expect(details['importance'], Importance.high.value);
        expect(details['priority'], Priority.high.value);
      },
    );

    testWidgets(
      'planifie les rappels d’échéance d’épargne en mode exact et haute priorité',
      (tester) async {
        final lireAlarme = configurerCanauxAndroid(
          messenger: tester.binding.defaultBinaryMessenger,
          alarmesExactesAutorisees: true,
        );

        final service = FlutterRappelsService();
        await service.synchroniserRappelsEcheances(<RappelEcheancePlanifie>[
          RappelEcheancePlanifie(
            id: idBaseNotificationEpargne + 2,
            objectifId: 1,
            nomObjectif: 'Vacances',
            joursAvant: 7,
            dateEnvoi: DateTime(2030, 12, 10, 9),
            titre: 'Échéance d’épargne proche',
            corps: 'Votre objectif « Vacances » arrive à échéance dans 7 jours.',
          ),
        ]);

        final alarme = lireAlarme();
        expect(alarme, isNotNull);
        final details = alarme!['platformSpecifics'] as Map<Object?, Object?>;
        expect(details['channelId'], 'mybudget_rappel_epargne_v2');
        expect(details['scheduleMode'], 'exactAllowWhileIdle');
        expect(details['importance'], Importance.high.value);
        expect(details['priority'], Priority.high.value);
      },
    );

    test(
      'initialiser supprime les anciens canaux Android v1 pour éviter les doublons',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        const canalNotifications = MethodChannel(
          'dexterous.com/flutter/local_notifications',
        );
        final List<Object?> canauxSupprimes = <Object?>[];
        addTearDown(
          () => messenger.setMockMethodCallHandler(canalNotifications, null),
        );
        messenger.setMockMethodCallHandler(canalNotifications, (appel) async {
          switch (appel.method) {
            case 'initialize':
              return true;
            case 'deleteNotificationChannel':
              canauxSupprimes.add(appel.arguments);
              return null;
          }
          return null;
        });

        final service = FlutterRappelsService();
        expect(await service.initialiser(), isTrue);
        expect(
          canauxSupprimes,
          containsAll(<String>[
            'mybudget_rappel_saisie',
            'mybudget_rappel_epargne',
          ]),
        );
      },
    );

    testWidgets(
      'rétablit le rappel de saisie après le retour des réglages système',
      (tester) async {
        final dao = FakeTransactionDao();
        addTearDown(dao.close);
        final service = _FakeRappelsService(permissionAccordee: false);
        final rappels = RappelsProvider(
          database: dao,
          service: service,
          horloge: () => DateTime(2026, 6, 10, 10),
        );
        addTearDown(rappels.dispose);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider<RappelsProvider>.value(value: rappels),
            ],
            child: const MaterialApp(home: Scaffold(body: ProfilScreen())),
          ),
        );

        await tester.ensureVisible(find.text('Rappel de saisie'));
        await tester.tap(find.text('Rappel de saisie'));
        await tester.pumpAndSettle();
        final reglages = find.text('Ouvrir les réglages');
        expect(reglages, findsOneWidget);
        await tester.ensureVisible(reglages);
        await tester.tap(reglages);
        await tester.pumpAndSettle();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        expect(service.reglagesOuverts, isTrue);
        service.permissionAccordee = true;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(reglages, findsNothing);
        expect(
          find.text('Prochain rappel le 10/06/2026 à 20:00'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'affiche les interrupteurs désactivés par défaut et les options après activation',
      (tester) async {
        final FakeTransactionDao dao = FakeTransactionDao();
        final _FakeRappelsService service = _FakeRappelsService();
        final RappelsProvider rappels = RappelsProvider(
          database: dao,
          service: service,
          horloge: () => DateTime(2026, 6, 10, 10, 0),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ThemeProvider()),
              ChangeNotifierProvider<RappelsProvider>.value(value: rappels),
            ],
            child: const MaterialApp(home: Scaffold(body: ProfilScreen())),
          ),
        );

        expect(find.text('Rappels'), findsOneWidget);
        expect(find.text('Rappel de saisie'), findsOneWidget);
        expect(find.text('Échéances d’épargne'), findsOneWidget);
        expect(find.text('Quotidien'), findsNothing);

        await tester.ensureVisible(find.text('Rappel de saisie'));
        await tester.tap(find.text('Rappel de saisie'));
        await tester.pumpAndSettle();

        expect(rappels.preferences.saisieActive, isTrue);
        expect(find.text('Quotidien'), findsOneWidget);
        expect(find.text('Hebdomadaire'), findsOneWidget);
        expect(find.text('Mensuel'), findsOneWidget);
        expect(find.text('20:00'), findsOneWidget);

        await tester.ensureVisible(find.text('Hebdomadaire'));
        await tester.tap(find.text('Hebdomadaire'));
        await tester.pumpAndSettle();

        expect(find.text('Lun'), findsOneWidget);
        expect(find.text('Dim'), findsOneWidget);
      },
    );
  });
}
