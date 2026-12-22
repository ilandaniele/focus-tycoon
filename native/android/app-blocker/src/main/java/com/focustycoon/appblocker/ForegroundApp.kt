package com.focustycoon.appblocker

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager

class ForegroundApp(private val usage: UsageStatsManager) {
    private var lastQueryMs = System.currentTimeMillis() - LOOKBACK_MS
    private var current: String? = null

    fun current(nowMs: Long): String? {
        val events = usage.queryEvents(lastQueryMs, nowMs)
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            @Suppress("DEPRECATION")
            if (event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) {
                current = event.packageName
            }
        }
        lastQueryMs = nowMs
        return current
    }

    companion object {
        private const val LOOKBACK_MS = 60 * 60 * 1000L
    }
}
