package com.focustycoon.appblocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.widget.Toast
import org.json.JSONObject

class AppAlert(
    private val context: Context,
    private val channelId: String = CHANNEL_ID,
    private val notificationId: Int = NOTIFICATION_ID,
) {
    private val manager = context.getSystemService(NotificationManager::class.java)
    private var lastShownS = 0L
    private var insideApp = false

    fun remind(title: String, body: String, texts: JSONObject, nowS: Long, repeatS: Long = REPEAT_S) {
        val pause = if (insideApp) repeatS else REENTRY_S
        insideApp = true
        if (nowS - lastShownS < pause) return
        lastShownS = nowS
        show(title, body, texts, REENTRY_S * 1000)
    }

    fun show(title: String, body: String, texts: JSONObject, timeoutMs: Long = 0L) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && manager.areNotificationsEnabled()) {
            manager.notify(notificationId, build(title, body, texts, timeoutMs))
        } else {
            Toast.makeText(context, "$title\n$body", Toast.LENGTH_LONG).show()
        }
    }

    fun leave() {
        insideApp = false
    }

    private fun build(title: String, body: String, texts: JSONObject, timeoutMs: Long): Notification {
        manager.createNotificationChannel(
            NotificationChannel(channelId, texts.optString("alert_channel", "Alerts"), NotificationManager.IMPORTANCE_HIGH)
        )
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        return Notification.Builder(context, channelId)
            .setSmallIcon(R.drawable.app_blocker_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE))
            .setAutoCancel(true)
            .setTimeoutAfter(timeoutMs)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "app_alerts"
        private const val NOTIFICATION_ID = 7402
        private const val REPEAT_S = 5 * 60L
        private const val REENTRY_S = 60L
    }
}
