package com.mybudget.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mybudget/reglages_notifications"
        ).setMethodCallHandler { appel, resultat ->
            if (appel.method == "fuseauHoraire") {
                resultat.success(TimeZone.getDefault().id)
                return@setMethodCallHandler
            }
            if (appel.method != "ouvrir") {
                resultat.notImplemented()
                return@setMethodCallHandler
            }
            val intention = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                    .setData(Uri.fromParts("package", packageName, null))
            }
            try {
                startActivity(intention)
                resultat.success(true)
            } catch (erreur: android.content.ActivityNotFoundException) {
                resultat.success(false)
            }
        }
    }
}
