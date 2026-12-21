import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:suivi_budget/features/settings/models/frequence_rappel.dart';
import 'package:suivi_budget/features/settings/helpers/planification_rappels.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Contrat d'accès aux notifications locales planifiées (injectable en tests).
abstract class RappelsService {
  /// Indique si la plateforme courante prend en charge les rappels planifiés.
  bool get estSupporte;

  /// Initialise le sous-système sans demander aucune permission utilisateur.
  Future<bool> initialiser();

  /// Demande explicitement la permission système d'afficher des notifications.
  Future<bool> demanderPermission();

  Future<bool?> lirePermission();

  bool get peutOuvrirReglages;

  Future<bool> ouvrirReglages();

  /// Planifie (ou remplace) le rappel récurrent de saisie des transactions.
  Future<bool> planifierRappelSaisie({
    required DateTime prochaineDate,
    required FrequenceRappel frequence,
    required String titre,
    required String corps,
  });

  /// Annule le rappel récurrent de saisie.
  Future<void> annulerRappelSaisie();

  /// Remplace l'ensemble des rappels d'échéance d'objectifs d'épargne.
  Future<void> synchroniserRappelsEcheances(
    List<RappelEcheancePlanifie> rappels,
  );

  /// Annule tous les rappels d'échéance d'objectifs d'épargne.
  Future<void> annulerRappelsEcheances();
}

/// Implémentation basée sur `flutter_local_notifications` et `timezone`.
class FlutterRappelsService implements RappelsService {
  static const _canalReglagesAndroid = MethodChannel(
    'mybudget/reglages_notifications',
  );
  static const String _canalSaisieId = 'mybudget_rappel_saisie_v2';
  static const String _canalSaisieNom = 'Rappels de saisie';
  static const String _canalSaisieDesc =
      'Rappel périodique pour enregistrer vos dépenses et revenus.';

  static const String _canalEpargneId = 'mybudget_rappel_epargne_v2';
  static const String _canalEpargneNom = 'Échéances d’épargne';
  static const String _canalEpargneDesc =
      'Rappels avant l’échéance de vos objectifs d’épargne (J-7 et J-1).';
  static const List<String> _anciensCanauxAndroid = <String>[
    'mybudget_rappel_saisie',
    'mybudget_rappel_epargne',
  ];

  static const String _windowsAppGuid = 'a8e5d8f2-6c1b-4e9a-9f3c-1b2c3d4e5f6a';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialise = false;
  late final tz.Location _fuseauDeRepli = _deduireFuseauDepuisDart();
  final Set<int> _idsEpargnePlanifies = <int>{};

  FlutterRappelsService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  @override
  bool get estSupporte =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  @override
  Future<bool> initialiser() async {
    if (!estSupporte) return false;
    if (_initialise) return true;

    try {
      const InitializationSettings settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(
          defaultActionName: 'Ouvrir MyBudget',
        ),
        windows: WindowsInitializationSettings(
          appName: 'MyBudget',
          appUserModelId: 'com.mybudget.app',
          guid: _windowsAppGuid,
        ),
      );
      await _plugin.initialize(settings: settings);
      await _nettoyerAnciensCanauxAndroid();
      _initialise = true;
      return true;
    } catch (error) {
      log('Initialisation notifications impossible : $error');
      return false;
    }
  }

  Future<void> _nettoyerAnciensCanauxAndroid() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _pluginAndroid();
    if (android == null) return;
    for (final String canalId in _anciensCanauxAndroid) {
      try {
        await android.deleteNotificationChannel(channelId: canalId);
      } catch (error) {
        log('Suppression de l’ancien canal $canalId impossible : $error');
      }
    }
  }

  AndroidFlutterLocalNotificationsPlugin? _pluginAndroid() {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    return _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
  }

  @override
  Future<bool> demanderPermission() async {
    if (!estSupporte) return false;
    if (!await initialiser()) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidFlutterLocalNotificationsPlugin? android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final bool? accordee = await android?.requestNotificationsPermission();
        return accordee ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final IOSFlutterLocalNotificationsPlugin? ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final bool? accordee = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return accordee ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final MacOSFlutterLocalNotificationsPlugin? macos = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final bool? accordee = await macos?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return accordee ?? false;
      }
      return true;
    } catch (error) {
      log('Demande de permission notifications impossible : $error');
      return false;
    }
  }

  @override
  Future<bool?> lirePermission() async {
    if (!estSupporte || !await initialiser()) return null;

    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled();
        case TargetPlatform.iOS:
          final options = await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.checkPermissions();
          return options != null &&
              (options.isEnabled || options.isProvisionalEnabled);
        case TargetPlatform.macOS:
          final options = await _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.checkPermissions();
          return options != null &&
              (options.isEnabled || options.isProvisionalEnabled);
        default:
          return null;
      }
    } catch (error) {
      log('Lecture de la permission de notifications impossible : $error');
      return null;
    }
  }

  @override
  bool get peutOuvrirReglages =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> ouvrirReglages() async {
    if (!peutOuvrirReglages) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _canalReglagesAndroid.invokeMethod<bool>('ouvrir') ??
            false;
      }
      return await launchUrl(
        Uri.parse('app-settings:'),
        mode: LaunchMode.externalApplication,
      );
    } catch (error) {
      log('Ouverture des réglages de notifications impossible : $error');
      return false;
    }
  }

  @override
  Future<bool> planifierRappelSaisie({
    required DateTime prochaineDate,
    required FrequenceRappel frequence,
    required String titre,
    required String corps,
  }) async {
    if (!estSupporte || !await initialiser()) return false;

    final DateTimeComponents composants = switch (frequence) {
      FrequenceRappel.quotidien => DateTimeComponents.time,
      FrequenceRappel.hebdomadaire => DateTimeComponents.dayOfWeekAndTime,
      FrequenceRappel.mensuel => DateTimeComponents.dayOfMonthAndTime,
    };

    try {
      final fuseau = await _lireFuseauSysteme();
      final AndroidScheduleMode modePlanification =
          await _modePlanificationAndroid();
      await annulerRappelSaisie();
      await _plugin.zonedSchedule(
        id: idNotificationRappelSaisie,
        title: titre,
        body: corps,
        scheduledDate: _versTzDateTime(prochaineDate, fuseau),
        notificationDetails: _detailsNotification(
          canalId: _canalSaisieId,
          canalNom: _canalSaisieNom,
          canalDescription: _canalSaisieDesc,
        ),
        androidScheduleMode: modePlanification,
        matchDateTimeComponents: composants,
      );
      return true;
    } catch (error) {
      log('Planification rappel de saisie impossible : $error');
      return false;
    }
  }

  @override
  Future<void> annulerRappelSaisie() async {
    if (!estSupporte) return;
    if (!await initialiser()) return;
    try {
      await _plugin.cancel(id: idNotificationRappelSaisie);
    } catch (error) {
      log('Annulation rappel de saisie impossible : $error');
    }
  }

  @override
  Future<void> synchroniserRappelsEcheances(
    List<RappelEcheancePlanifie> rappels,
  ) async {
    if (!estSupporte) return;
    if (!await initialiser()) return;

    final tz.Location fuseau;
    try {
      fuseau = await _lireFuseauSysteme();
    } catch (error) {
      log('Lecture du fuseau des rappels d’épargne impossible : $error');
      return;
    }
    await annulerRappelsEcheances();

    final AndroidScheduleMode modePlanification =
        await _modePlanificationAndroid();
    final NotificationDetails details = _detailsNotification(
      canalId: _canalEpargneId,
      canalNom: _canalEpargneNom,
      canalDescription: _canalEpargneDesc,
    );

    for (final RappelEcheancePlanifie rappel in rappels) {
      try {
        await _plugin.zonedSchedule(
          id: rappel.id,
          title: rappel.titre,
          body: rappel.corps,
          scheduledDate: _versTzDateTime(rappel.dateEnvoi, fuseau),
          notificationDetails: details,
          androidScheduleMode: modePlanification,
        );
        _idsEpargnePlanifies.add(rappel.id);
      } catch (error) {
        log('Planification rappel épargne (${rappel.id}) impossible : $error');
      }
    }
  }

  @override
  Future<void> annulerRappelsEcheances() async {
    if (!estSupporte) return;
    if (!await initialiser()) return;

    final Set<int> aAnnuler = Set<int>.of(_idsEpargnePlanifies);
    try {
      final List<PendingNotificationRequest> enAttente = await _plugin
          .pendingNotificationRequests();
      for (final PendingNotificationRequest requete in enAttente) {
        if (requete.id >= idBaseNotificationEpargne) {
          aAnnuler.add(requete.id);
        }
      }
    } catch (_) {
      // Certaines plateformes desktop ne prennent pas en charge le listing.
    }

    for (final int id in aAnnuler) {
      try {
        await _plugin.cancel(id: id);
      } catch (_) {}
    }
    _idsEpargnePlanifies.clear();
  }

  Future<AndroidScheduleMode> _modePlanificationAndroid() async {
    final AndroidFlutterLocalNotificationsPlugin? android = _pluginAndroid();
    if (android == null) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final bool? autorise = await android.canScheduleExactNotifications();
      if (autorise == true) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (error) {
      log('Vérification des alarmes exactes impossible : $error');
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static const DarwinNotificationDetails _detailsDarwin =
      DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      );

  NotificationDetails _detailsNotification({
    required String canalId,
    required String canalNom,
    required String canalDescription,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        canalId,
        canalNom,
        channelDescription: canalDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: _detailsDarwin,
      macOS: _detailsDarwin,
      linux: const LinuxNotificationDetails(),
      windows: const WindowsNotificationDetails(),
    );
  }

  static final tz.LocationDatabase _baseFuseaux = _chargerBaseFuseaux();

  static tz.LocationDatabase _chargerBaseFuseaux() {
    tz_data.initializeTimeZones();
    return tz.timeZoneDatabase;
  }

  Future<tz.Location> _lireFuseauSysteme() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final identifiant = await _canalReglagesAndroid.invokeMethod<String>(
        'fuseauHoraire',
      );
      if (identifiant == null) {
        throw StateError('Fuseau horaire Android indisponible.');
      }
      return _baseFuseaux.get(identifiant);
    }
    return _fuseauDeRepli;
  }

  tz.Location _deduireFuseauDepuisDart() {
    final DateTime maintenant = DateTime.now();
    final Duration decalage = maintenant.timeZoneOffset;
    final String nomFuseau = maintenant.timeZoneName;
    tz.Location? correspondanceDecalage;
    tz.Location? correspondanceExacte;
    for (final tz.Location location in _baseFuseaux.locations.values) {
      final tz.TimeZone courant = location.currentTimeZone;
      if (courant.offset == decalage) {
        correspondanceDecalage ??= location;
        if (courant.abbreviation == nomFuseau) {
          correspondanceExacte = location;
          break;
        }
      }
    }
    return correspondanceExacte ?? correspondanceDecalage ?? tz.UTC;
  }

  tz.TZDateTime _versTzDateTime(DateTime date, tz.Location fuseau) {
    return tz.TZDateTime(
      fuseau,
      date.year,
      date.month,
      date.day,
      date.hour,
      date.minute,
      date.second,
    );
  }
}
