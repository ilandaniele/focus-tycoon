package com.focustycoon.appblocker

import android.os.Build
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import org.json.JSONObject

class AppBlockerPlugin(godot: Godot) : GodotPlugin(godot) {
    private val store by lazy { BlockerStore(activity!!.applicationContext) }

    override fun getPluginName() = "AppBlocker"

    override fun getPluginSignals() = setOf(SignalInfo("selection_changed", Integer::class.java))

    @UsedByGodot
    fun isSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O

    @UsedByGodot
    fun hasPermissions(): Boolean = activity?.let { Permissions.hasAll(it) } ?: false

    @UsedByGodot
    fun requestPermissions() {
        activity?.let { Permissions.openNextSettings(it) }
    }

    @UsedByGodot
    fun selectedCount(): Int = store.blockedPackages.size

    @UsedByGodot
    fun pickApps(textsJson: String) {
        val activity = activity ?: return
        activity.runOnUiThread {
            Dialogs.pickApps(activity, store, JSONObject(textsJson)) { count -> emitSignal("selection_changed", count) }
        }
    }

    @UsedByGodot
    fun startBlocking(windowsJson: String, textsJson: String) {
        val context = activity?.applicationContext ?: return
        store.windows = BlockerStore.parseWindows(windowsJson)
        store.texts = JSONObject(textsJson)
        BlockerService.start(context)
    }

    @UsedByGodot
    fun stopBlocking() {
        val context = activity?.applicationContext ?: return
        store.windows = emptyList()
        BlockerService.stop(context)
    }

    @UsedByGodot
    fun showUsageReport(textsJson: String) {
        val activity = activity ?: return
        activity.runOnUiThread { Dialogs.usageReport(activity, JSONObject(textsJson)) }
    }
}
