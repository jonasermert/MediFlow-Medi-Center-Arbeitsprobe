package dev.ermert.mediflow

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val CHANNEL = "appointment_reminders"
private const val PERMISSION_REQUEST = 7293

private fun Context.canNotify(): Boolean {
    val manager = getSystemService(NotificationManager::class.java)!!
    if (Build.VERSION.SDK_INT >= 24 && !manager.areNotificationsEnabled()) return false
    if (Build.VERSION.SDK_INT >= 26) {
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Terminerinnerungen", NotificationManager.IMPORTANCE_DEFAULT)
        )
        return manager.getNotificationChannel(CHANNEL).importance != NotificationManager.IMPORTANCE_NONE
    }
    return true
}

class MainActivity : FlutterActivity() {
    private var afterPermission: (() -> Unit)? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.ermert.mediflow/reminders")
            .setMethodCallHandler { call, result ->
                val key = call.argument<String>("key")
                if (key == null) {
                    result.error("invalid", "Missing key", null)
                    return@setMethodCallHandler
                }
                val intent = Intent(this, ReminderReceiver::class.java).apply {
                    data = Uri.fromParts("mediflow", key, null)
                }
                val alarm = PendingIntent.getBroadcast(
                    this, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                val alarms = getSystemService(AlarmManager::class.java)!!
                when (call.method) {
                    "cancel" -> {
                        alarms.cancel(alarm)
                        getSystemService(NotificationManager::class.java)!!.cancel(key, 1)
                        result.success(null)
                    }
                    "schedule" -> {
                        val time = call.argument<Number>("time")?.toLong() ?: 0L
                        val schedule: () -> Unit = {
                            when {
                                time <= System.currentTimeMillis() -> result.error("past", null, null)
                                !canNotify() -> result.error("denied", null, null)
                                else -> {
                                    alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, alarm)
                                    result.success(null)
                                }
                            }
                        }
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                        ) {
                            if (afterPermission != null) {
                                result.error("busy", null, null)
                            } else {
                                afterPermission = schedule
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), PERMISSION_REQUEST)
                            }
                        } else {
                            schedule()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST) {
            val callback = afterPermission
            afterPermission = null
            callback?.invoke()
        }
    }
}

class ReminderReceiver : BroadcastReceiver() {
    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        val key = intent.data?.schemeSpecificPart ?: return
        if (!context.canNotify()) return
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(context, CHANNEL)
        } else {
            Notification.Builder(context)
        }
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE
        )
        val notification = builder.setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle("MediFlow")
            .setContentText("Bitte den Terminplan prüfen.")
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        context.getSystemService(NotificationManager::class.java)!!.notify(key, 1, notification)
    }
}
