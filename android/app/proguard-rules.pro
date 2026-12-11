# Règles R8 / ProGuard pour MyBudget (Flutter release)
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# local_auth / AndroidX Biometric
-keep class androidx.biometric.** { *; }

# flutter_local_notifications (récepteurs et sérialisation des notifications planifiées)
-keep class com.dexterous.** { *; }

# Évite les avertissements R8 sur les composants Play Core optionnels de Flutter
-dontwarn com.google.android.play.core.**
