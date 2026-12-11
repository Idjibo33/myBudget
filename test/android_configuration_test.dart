import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde la configuration Android cohérente : le manifeste `.MainActivity`
/// est résolu par le `namespace` Gradle, pas par le `applicationId` des flavors.
void main() {
  test('le package de MainActivity correspond au namespace Android', () {
    final File gradle = File('android/app/build.gradle.kts');
    final File manifeste = File('android/app/src/main/AndroidManifest.xml');
    final File activite = File(
      'android/app/src/main/kotlin/com/mybudget/app/MainActivity.kt',
    );

    expect(gradle.existsSync(), isTrue, reason: 'build.gradle.kts introuvable');
    expect(manifeste.existsSync(), isTrue, reason: 'AndroidManifest introuvable');
    expect(
      activite.existsSync(),
      isTrue,
      reason: 'MainActivity doit être dans le package du namespace',
    );

    final String contenuGradle = gradle.readAsStringSync();
    final String? namespace = RegExp(r'namespace\s*=\s*"([^"]+)"')
        .firstMatch(contenuGradle)
        ?.group(1);

    expect(namespace, 'com.mybudget.app');
    expect(activite.readAsStringSync(), contains('package $namespace'));
    expect(
      manifeste.readAsStringSync(),
      contains('android:name=".MainActivity"'),
    );
    expect(
      File(
        'android/app/src/main/kotlin/com/example/suivi_budget/MainActivity.kt',
      ).existsSync(),
      isFalse,
      reason: 'ancien package laissé sur le disque',
    );
  });

  test('la configuration Android déclare les permissions, récepteurs et R8 pour rappels et mises à jour', () {
    final String gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final String manifeste =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final String proguard =
        File('android/app/proguard-rules.pro').readAsStringSync();

    expect(gradle, contains('compileSdk = 37'));
    expect(gradle, contains('isCoreLibraryDesugaringEnabled = true'));
    expect(gradle, contains('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:'));

    expect(manifeste, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifeste, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifeste, contains('android.permission.SCHEDULE_EXACT_ALARM'));
    expect(manifeste, contains('android.permission.USE_EXACT_ALARM'));
    expect(manifeste, contains('android.permission.INTERNET'));
    expect(manifeste, contains('android:scheme="https"'));
    expect(
      manifeste,
      contains('com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver'),
    );
    expect(
      manifeste,
      contains('com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver'),
    );

    expect(proguard, contains('-keep class com.dexterous.**'));
  });
}
