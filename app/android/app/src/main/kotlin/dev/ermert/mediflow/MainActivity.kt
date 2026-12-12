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
private const val REMINDER_PREFERENCES = "mediflow_reminders"
private const val TIME_PREFIX = "time:"
private const val PROBLEM_PREFIX = "problem:"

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

private fun reminderPendingIntent(
    context: Context,
    key: String,
    noCreate: Boolean = false,
): PendingIntent? {
    val intent = Intent(context, ReminderReceiver::class.java).apply {
        data = Uri.fromParts("mediflow", key, null)
    }
    val flags = PendingIntent.FLAG_IMMUTABLE or
        if (noCreate) PendingIntent.FLAG_NO_CREATE else PendingIntent.FLAG_UPDATE_CURRENT
    return PendingIntent.getBroadcast(context, 0, intent, flags)
}

private fun Context.scheduleReminderAlarm(key: String, time: Long) {
    val pending = reminderPendingIntent(this, key) ?: return
    getSystemService(AlarmManager::class.java)!!
        .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, pending)
}

private fun Context.reminderStatus(key: String): Map<String, Any?> {
    val preferences = getSharedPreferences(REMINDER_PREFERENCES, Context.MODE_PRIVATE)
    val timeKey = TIME_PREFIX + key
    val problemKey = PROBLEM_PREFIX + key
    val time = preferences.getLong(timeKey, 0L)
    val permitted = canNotify()
    var scheduled = false
    var problem = preferences.getString(problemKey, null)

    if (time > 0L) {
        if (time <= System.currentTimeMillis()) {
            preferences.edit().remove(timeKey).putString(problemKey, "expired").apply()
            problem = "expired"
        } else if (reminderPendingIntent(this, key, noCreate = true) != null) {
            scheduled = true
        } else if (permitted) {
            try {
                scheduleReminderAlarm(key, time)
                preferences.edit().remove(problemKey).apply()
                scheduled = true
                problem = null
            } catch (_: RuntimeException) {
                preferences.edit().putString(problemKey, "schedule").apply()
                problem = "schedule"
            }
        } else {
            problem = "permission"
        }
    }
    if (!permitted) problem = "permission"
    return mapOf(
        "available" to true,
        "permissionGranted" to permitted,
        "scheduled" to scheduled,
        "problem" to problem,
    )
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
                when (call.method) {
                    "cancel" -> {
                        val alarm = reminderPendingIntent(this, key)!!
                        getSystemService(AlarmManager::class.java)!!.cancel(alarm)
                        getSystemService(NotificationManager::class.java)!!.cancel(key, 1)
                        getSharedPreferences(REMINDER_PREFERENCES, MODE_PRIVATE).edit()
                            .remove(TIME_PREFIX + key)
                            .remove(PROBLEM_PREFIX + key)
                            .apply()
                        result.success(null)
                    }
                    "status" -> result.success(reminderStatus(key))
                    "schedule" -> {
                        val time = call.argument<Number>("time")?.toLong() ?: 0L
                        val schedule: () -> Unit = {
                            when {
                                time <= System.currentTimeMillis() -> result.error("past", null, null)
                                !canNotify() -> result.error("denied", null, null)
                                else -> {
                                    val preferences = getSharedPreferences(
                                        REMINDER_PREFERENCES,
                                        MODE_PRIVATE,
                                    )
                                    val stored = preferences.edit()
                                        .putLong(TIME_PREFIX + key, time)
                                        .remove(PROBLEM_PREFIX + key)
                                        .commit()
                                    if (!stored) {
                                        result.error("storage", null, null)
                                    } else {
                                        try {
                                            scheduleReminderAlarm(key, time)
                                            result.success(null)
                                        } catch (error: RuntimeException) {
                                            preferences.edit()
                                                .remove(TIME_PREFIX + key)
                                                .putString(PROBLEM_PREFIX + key, "schedule")
                                                .apply()
                                            result.error("schedule", error.message, null)
                                        }
                                    }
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
        val preferences = context.getSharedPreferences(
            REMINDER_PREFERENCES,
            Context.MODE_PRIVATE,
        )
        val timeKey = TIME_PREFIX + key
        val problemKey = PROBLEM_PREFIX + key
        if (!context.canNotify()) {
            preferences.edit()
                .remove(timeKey)
                .putString(problemKey, "permission")
                .apply()
            return
        }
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
        try {
            context.getSystemService(NotificationManager::class.java)!!
                .notify(key, 1, notification)
            preferences.edit().remove(timeKey).remove(problemKey).apply()
        } catch (_: SecurityException) {
            preferences.edit()
                .remove(timeKey)
                .putString(problemKey, "permission")
                .apply()
        } catch (_: RuntimeException) {
            preferences.edit()
                .remove(timeKey)
                .putString(problemKey, "delivery")
                .apply()
        }
    }
}

class ReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val preferences = context.getSharedPreferences(
            REMINDER_PREFERENCES,
            Context.MODE_PRIVATE,
        )
        val now = System.currentTimeMillis()
        val editor = preferences.edit()

        for ((preferenceKey, value) in preferences.all) {
            if (!preferenceKey.startsWith(TIME_PREFIX) || value !is Long) continue
            val key = preferenceKey.removePrefix(TIME_PREFIX)
            val problemKey = PROBLEM_PREFIX + key
            when {
                value <= now -> {
                    editor.remove(preferenceKey)
                        .putString(problemKey, "expired")
                }
                !context.canNotify() -> editor.putString(problemKey, "permission")
                else -> try {
                    context.scheduleReminderAlarm(key, value)
                    editor.remove(problemKey)
                } catch (_: RuntimeException) {
                    editor.putString(problemKey, "schedule")
                }
            }
        }
        editor.apply()
    }
}
