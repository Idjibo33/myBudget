import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:suivi_budget/models/etats/frequence_rappel.dart';
import 'package:suivi_budget/models/helpers/planification_rappels.dart';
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

  /// Planifie (ou remplace) le rappel récurrent de saisie des transactions.
  Future<void> planifierRappelSaisie({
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
  static const String _canalSaisieId = 'mybudget_rappel_saisie';
  static const String _canalSaisieNom = 'Rappels de saisie';
  static const String _canalSaisieDesc =
      'Rappel périodique pour enregistrer vos dépenses et revenus.';

  static const String _canalEpargneId = 'mybudget_rappel_epargne';
  static const String _canalEpargneNom = 'Échéances d’épargne';
  static const String _canalEpargneDesc =
      'Rappels avant l’échéance de vos objectifs d’épargne (J-7 et J-1).';

  static const String _windowsAppGuid = 'a8e5d8f2-6c1b-4e9a-9f3c-1b2c3d4e5f6a';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialise = false;
  bool _fuseauxInitialises = false;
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
      _initialiserFuseauLocal();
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
      _initialise = true;
      return true;
    } catch (error) {
      log('Initialisation notifications impossible : $error');
      return false;
    }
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
  Future<void> planifierRappelSaisie({
    required DateTime prochaineDate,
    required FrequenceRappel frequence,
    required String titre,
    required String corps,
  }) async {
    if (!estSupporte) return;
    if (!await initialiser()) return;

    await annulerRappelSaisie();

    final DateTimeComponents? composants = switch (frequence) {
      FrequenceRappel.quotidien => DateTimeComponents.time,
      FrequenceRappel.hebdomadaire => DateTimeComponents.dayOfWeekAndTime,
      FrequenceRappel.mensuel => DateTimeComponents.dayOfMonthAndTime,
    };

    try {
      await _plugin.zonedSchedule(
        id: idNotificationRappelSaisie,
        title: titre,
        body: corps,
        scheduledDate: _versTzDateTime(prochaineDate),
        notificationDetails: _detailsNotification(
          canalId: _canalSaisieId,
          canalNom: _canalSaisieNom,
          canalDescription: _canalSaisieDesc,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: composants,
      );
    } catch (error) {
      log('Planification rappel de saisie impossible : $error');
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

    await annulerRappelsEcheances();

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
          scheduledDate: _versTzDateTime(rappel.dateEnvoi),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
      linux: const LinuxNotificationDetails(),
      windows: const WindowsNotificationDetails(),
    );
  }

  void _initialiserFuseauLocal() {
    if (_fuseauxInitialises) return;
    tz_data.initializeTimeZones();
    final DateTime maintenant = DateTime.now();
    final int decalageMs = maintenant.timeZoneOffset.inMilliseconds;
    final String nomFuseau = maintenant.timeZoneName;
    tz.Location? correspondanceDecalage;
    tz.Location? correspondanceExacte;
    for (final tz.Location location in tz.timeZoneDatabase.locations.values) {
      final tz.TimeZone courant = location.currentTimeZone;
      if (courant.offset == decalageMs) {
        correspondanceDecalage ??= location;
        if (courant.abbreviation == nomFuseau) {
          correspondanceExacte = location;
          break;
        }
      }
    }
    tz.setLocalLocation(correspondanceExacte ?? correspondanceDecalage ?? tz.UTC);
    _fuseauxInitialises = true;
  }

  tz.TZDateTime _versTzDateTime(DateTime date) {
    _initialiserFuseauLocal();
    return tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      date.hour,
      date.minute,
      date.second,
    );
  }
}
