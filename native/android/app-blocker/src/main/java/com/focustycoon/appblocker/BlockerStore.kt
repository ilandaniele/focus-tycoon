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

    companion object {
        private const val KEY_PACKAGES = "packages"
        private const val KEY_WINDOWS = "windows"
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
