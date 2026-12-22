package com.focustycoon.appblocker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log

class BlockerService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var store: BlockerStore
    private lateinit var foreground: ForegroundApp
    private lateinit var overlay: ShieldOverlay

    private val tick = object : Runnable {
        override fun run() {
            if (check()) handler.postDelayed(this, TICK_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        store = BlockerStore(this)
        foreground = ForegroundApp(getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager)
        overlay = ShieldOverlay(this)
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
        val nowMs = System.currentTimeMillis()
        val now = nowMs / 1000
        val windows = store.windows
        if (windows.none { it.end > now } || !Permissions.hasAll(this)) {
            stopSelf()
            return false
        }
        val active = windows.firstOrNull { now >= it.start && now < it.end }
        val app = foreground.current(nowMs)
        if (active != null && app != null && app in store.blockedPackages) {
            overlay.show(store.texts, active.end - now)
        } else if (overlay.isShown) {
            overlay.hide()
        }
        return true
    }

    private fun startInForeground() {
        val manager = getSystemService(NotificationManager::class.java)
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
            .setContentTitle(store.texts.optString("notification"))
            .setContentIntent(content)
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val TAG = "AppBlocker"
        private const val CHANNEL_ID = "focus_tycoon_app_blocker"
        private const val NOTIFICATION_ID = 7301
        private const val TICK_MS = 1000L

        fun start(context: Context) {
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

        fun stop(context: Context) {
            context.stopService(Intent(context, BlockerService::class.java))
        }
    }
}
