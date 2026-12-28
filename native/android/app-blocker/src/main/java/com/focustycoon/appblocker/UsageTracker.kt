package com.focustycoon.appblocker

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import java.util.Calendar

class UsageTracker(context: Context) {
    private val usage = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    private val totals = HashMap<String, Long>()
    private val resumed = LinkedHashMap<String, String>()
    private var dayStartMs = 0L
    private var lastQueryMs = 0L
    private var foregroundSinceMs = 0L

    var foregroundApp: String? = null
        private set

    fun update(nowMs: Long) {
        val today = startOfDay(nowMs)
        if (today != dayStartMs) {
            totals.clear()
            dayStartMs = today
            foregroundSinceMs = maxOf(foregroundSinceMs, today)
            if (lastQueryMs == 0L) lastQueryMs = today - LOOKBACK_MS
        }
        readEvents(nowMs)
        credit(nowMs)
    }

    fun usedMs(packages: Set<String>): Long = packages.sumOf { totals[it] ?: 0L }

    fun usedMsByPackage(): Map<String, Long> = totals

    private fun readEvents(nowMs: Long) {
        val events = usage.queryEvents(lastQueryMs, nowMs) ?: return
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            @Suppress("DEPRECATION")
            when (event.eventType) {
                UsageEvents.Event.MOVE_TO_FOREGROUND -> onResumed(event)
                UsageEvents.Event.MOVE_TO_BACKGROUND -> onPaused(event)
                UsageEvents.Event.SCREEN_NON_INTERACTIVE, UsageEvents.Event.DEVICE_SHUTDOWN -> {
                    resumed.clear()
                    switchTo(null, event.timeStamp)
                }
            }
        }
        lastQueryMs = nowMs
    }

    private fun onResumed(event: UsageEvents.Event) {
        val activity = activityKey(event)
        resumed.remove(activity)
        resumed[activity] = event.packageName
        switchTo(event.packageName, event.timeStamp)
    }

    // Touching the home gesture bar resumes and pauses the launcher without resuming the app below it again.
    private fun onPaused(event: UsageEvents.Event) {
        resumed.remove(activityKey(event)) ?: return
        val stillVisible = resumed.values.lastOrNull() ?: return
        if (stillVisible != foregroundApp) switchTo(stillVisible, event.timeStamp)
    }

    private fun activityKey(event: UsageEvents.Event) = "${event.packageName}/${event.className}"

    private fun switchTo(packageName: String?, atMs: Long) {
        credit(atMs)
        foregroundApp = packageName
        foregroundSinceMs = atMs
    }

    private fun credit(untilMs: Long) {
        val app = foregroundApp ?: return
        val fromMs = maxOf(foregroundSinceMs, dayStartMs)
        if (untilMs <= fromMs) return
        totals[app] = (totals[app] ?: 0L) + untilMs - fromMs
        foregroundSinceMs = untilMs
    }

    companion object {
        private const val LOOKBACK_MS = 60 * 60 * 1000L

        private fun startOfDay(nowMs: Long): Long = Calendar.getInstance().apply {
            timeInMillis = nowMs
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
    }
}
