package com.focustycoon.appblocker

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class FocusWindow(val start: Long, val end: Long)

class BlockerStore(context: Context) {
    private val prefs = context.getSharedPreferences("app_blocker", Context.MODE_PRIVATE)

    var blockedPackages: Set<String>
        get() = prefs.getStringSet(KEY_PACKAGES, emptySet()) ?: emptySet()
        set(value) = prefs.edit().putStringSet(KEY_PACKAGES, value).apply()

    var windows: List<FocusWindow>
        get() = parseWindows(prefs.getString(KEY_WINDOWS, "[]") ?: "[]")
        set(value) = prefs.edit().putString(KEY_WINDOWS, JSONArray(value.map { JSONArray(listOf(it.start, it.end)) }).toString()).apply()

    var texts: JSONObject
        get() = JSONObject(prefs.getString(KEY_TEXTS, "{}") ?: "{}")
        set(value) = prefs.edit().putString(KEY_TEXTS, value.toString()).apply()

    var dailyLimitMinutes: Int
        get() = prefs.getInt(KEY_LIMIT, 0)
        set(value) = prefs.edit().putInt(KEY_LIMIT, value).apply()

    var reminderMinutes: Int
        get() = prefs.getInt(KEY_REMINDER, 0)
        set(value) = prefs.edit().putInt(KEY_REMINDER, value).apply()

    var mode: String
        get() = prefs.getString(KEY_MODE, MODE_INTERRUPT) ?: MODE_INTERRUPT
        set(value) = prefs.edit().putString(KEY_MODE, value).apply()

    var extendedUntil: Long
        get() = prefs.getLong(KEY_EXTENDED, 0L)
        set(value) = prefs.edit().putLong(KEY_EXTENDED, value).apply()

    val session: SessionPlan?
        get() = prefs.getString(KEY_SESSION, null)?.let(::SessionPlan)

    var leftAt: Long
        get() = prefs.getLong(KEY_LEFT_AT, 0L)
        set(value) = prefs.edit().putLong(KEY_LEFT_AT, value).apply()

    fun saveSession(json: String?) = prefs.edit().putString(KEY_SESSION, json).apply()

    fun hasSession(now: Long): Boolean = session?.isOver(now) == false

    fun hasBlockingWork(now: Long): Boolean =
        blockedPackages.isNotEmpty() && (dailyLimitMinutes > 0 || reminderMinutes > 0 || windows.any { it.end > now })

    companion object {
        const val MODE_NOTIFY = "notify"
        const val MODE_INTERRUPT = "interrupt"
        private const val KEY_MODE = "mode"
        private const val KEY_PACKAGES = "packages"
        private const val KEY_WINDOWS = "windows"
        private const val KEY_LIMIT = "daily_limit"
        private const val KEY_REMINDER = "reminder_minutes"
        private const val KEY_EXTENDED = "extended_until"
        private const val KEY_SESSION = "session"
        private const val KEY_LEFT_AT = "left_at"
        private const val KEY_TEXTS = "texts"

        fun parseWindows(json: String): List<FocusWindow> {
            val array = JSONArray(json)
            return (0 until array.length()).map {
                val pair = array.getJSONArray(it)
                FocusWindow(pair.getLong(0), pair.getLong(1))
            }
        }
    }
}
