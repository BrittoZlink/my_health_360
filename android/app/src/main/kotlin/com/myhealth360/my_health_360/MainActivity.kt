package com.myhealth360.my_health_360

import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "my_health_360/notifications")
            .setMethodCallHandler { call, result ->
                val channelId = call.argument<String>("channelId")
                if (channelId == null) {
                    result.error("bad_args", "channelId is missing", null)
                } else {
                    when (call.method) {
                        "isVisible" -> result.success(isVisible(channelId))
                        "openSettings" -> result.success(openSettings(channelId))
                        else -> result.notImplemented()
                    }
                }
            }
    }

    private fun manager() = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    /** False when the user turned off this notification, or all of the app's notifications. */
    private fun isVisible(channelId: String): Boolean {
        val nm = manager()
        if (!nm.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val channel = nm.getNotificationChannel(channelId) ?: return true
        return channel.importance != NotificationManager.IMPORTANCE_NONE
    }

    /**
     * Opens the settings page of this one notification, or of the whole app when all of its
     * notifications are off or the phone has no such page.
     */
    private fun openSettings(channelId: String): Boolean {
        val nm = manager()
        val pages = mutableListOf<Intent>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.areNotificationsEnabled() && nm.getNotificationChannel(channelId) != null) {
                pages += Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    .putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
            }
            pages += Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        }
        pages += Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null),
        )
        for (page in pages) {
            try {
                startActivity(page)
                return true
            } catch (_: ActivityNotFoundException) {
                // Try the next, more general page.
            } catch (_: SecurityException) {
                // Same: some phones block the direct page.
            }
        }
        return false
    }
}
