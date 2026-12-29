package com.focustycoon.appblocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import android.widget.Toast
import org.json.JSONObject

class BlockerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var store: BlockerStore
    private lateinit var tracker: UsageTracker
    private lateinit var overlay: ShieldOverlay
    private lateinit var alert: AppAlert
    private lateinit var power: PowerManager
    private var notificationText = ""
    private var warned = false

    private val tick = object : Runnable {
        override fun run() {
            if (check()) handler.postDelayed(this, if (power.isInteractive) TICK_MS else IDLE_TICK_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        store = BlockerStore(this)
        tracker = UsageTracker(this)
        alert = AppAlert(this)
        overlay = ShieldOverlay(this) { store.extendedUntil = nowSeconds() + EXTENSION_S }
        power = getSystemService(Context.POWER_SERVICE) as PowerManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startInForeground()
        handler.removeCallbacks(tick)
        handler.post(tick)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        overlay.hide()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun check(): Boolean {
        val now = nowSeconds()
        if (!store.hasWork(now) || !Permissions.hasAll(this)) {
            stopSelf()
            return false
        }
        tracker.update(System.currentTimeMillis())
        val focus = store.windows.firstOrNull { now >= it.start && now < it.end }
        val usedMinutes = (tracker.usedMs(store.blockedPackages) / 60000).toInt()
        refreshNotification(focus != null, usedMinutes)
        val shield = if (tracker.foregroundApp in store.blockedPackages) shieldFor(focus, usedMinutes) else null
        interrupt(shield, focus != null, now)
        return true
    }

    private fun interrupt(shield: Shield?, focusing: Boolean, now: Long) {
        val notifyOnly = store.mode == BlockerStore.MODE_NOTIFY
        val allowedForNow = store.mode == BlockerStore.MODE_INTERRUPT && now < store.extendedUntil
        if (shield == null || notifyOnly || allowedForNow) overlay.hide() else overlay.show(shield)
        val texts = store.texts
        if (shield == null) return remindToClose(texts, now)
        if (!notifyOnly) return alert.leave()
        if (focusing) {
            alert.remind(texts.optString("alert_title"), texts.optString("alert_body"), texts, now)
        } else {
            alert.remind(shield.title, shield.status, texts, now)
        }
    }

    private fun remindToClose(texts: JSONObject, now: Long) {
        val app = tracker.foregroundApp
        if (store.reminderMinutes == 0 || app == null || app !in store.blockedPackages) return alert.leave()
        val usedMinutes = (tracker.usedMs(setOf(app)) / 60000).toInt()
        alert.remind(
            texts.optString("remind_title", "%s").format(labelOf(app)),
            if (usedMinutes == 0) texts.optString("alert_body") else texts.optString("remind_body", "%d").format(usedMinutes),
            texts, now, store.reminderMinutes * 60L,
        )
    }

    private fun labelOf(app: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(app, 0)).toString()
    } catch (error: PackageManager.NameNotFoundException) {
        app
    }

    private fun shieldFor(focus: FocusWindow?, usedMinutes: Int): Shield? {
        val texts = store.texts
        if (focus != null) return focusShield(texts, focus.end - nowSeconds())
        val limit = store.dailyLimitMinutes
        if (limit == 0) return null
        if (usedMinutes >= limit) return limitShield(texts, usedMinutes, limit)
        warnWhenClose(texts, limit - usedMinutes)
        return null
    }

    private fun focusShield(texts: JSONObject, remainingS: Long) = Shield(
        title = texts.optString("title"),
        body = texts.optString("body"),
        status = texts.optString("remaining", "%s").format("%d:%02d".format(remainingS / 60, remainingS % 60)),
        button = texts.optString("button"),
        extendButton = extendLabel(texts, "pass"),
    )

    private fun limitShield(texts: JSONObject, usedMinutes: Int, limit: Int) = Shield(
        title = texts.optString("limit_title"),
        body = texts.optString("limit_body"),
        status = texts.optString("limit_status", "%d/%d").format(usedMinutes, limit),
        button = texts.optString("button"),
        extendButton = extendLabel(texts, "limit_extend"),
    )

    private fun extendLabel(texts: JSONObject, key: String): String? =
        if (store.mode == BlockerStore.MODE_INTERRUPT) texts.optString(key) else null

    private fun warnWhenClose(texts: JSONObject, minutesLeft: Int) {
        val close = minutesLeft <= WARNING_MINUTES
        if (close && !warned) {
            Toast.makeText(this, texts.optString("limit_warning", "%d").format(minutesLeft), Toast.LENGTH_LONG).show()
        }
        warned = close
    }

    private fun refreshNotification(focusing: Boolean, usedMinutes: Int) {
        val text = when {
            focusing -> store.texts.optString("notification")
            store.dailyLimitMinutes > 0 -> store.texts.optString("limit_status", "%d/%d").format(usedMinutes, store.dailyLimitMinutes)
            else -> store.texts.optString("remind_notification")
        }
        if (text == notificationText) return
        notificationText = text
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, buildNotification())
    }

    private fun startInForeground() {
        val manager = getSystemService(NotificationManager::class.java)
        if (notificationText.isEmpty()) notificationText = store.texts.optString("notification")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val texts = store.texts
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, texts.optString("channel", "Focus"), NotificationManager.IMPORTANCE_LOW)
            )
        }
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun buildNotification(): Notification {
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        val content = PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return builder
            .setSmallIcon(R.drawable.app_blocker_notification)
            .setContentTitle(notificationText)
            .setOnlyAlertOnce(true)
            .setContentIntent(content)
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val TAG = "AppBlocker"
        private const val CHANNEL_ID = "focus_tycoon_app_blocker"
        private const val NOTIFICATION_ID = 7301
        private const val TICK_MS = 1000L
        private const val IDLE_TICK_MS = 5000L
        private const val EXTENSION_S = 5 * 60L
        private const val WARNING_MINUTES = 5

        private fun nowSeconds() = System.currentTimeMillis() / 1000

        fun sync(context: Context) {
            val needed = BlockerStore(context).hasWork(nowSeconds()) && Permissions.hasAll(context)
            if (needed) start(context) else context.stopService(Intent(context, BlockerService::class.java))
        }

        private fun start(context: Context) {
            val intent = Intent(context, BlockerService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (error: IllegalStateException) {
                Log.w(TAG, "Could not start blocker service", error)
            }
        }
    }
}
