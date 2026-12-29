package com.focustycoon.appblocker

import android.app.Activity
import android.content.Context
import android.widget.ListView
import org.json.JSONObject

object Dialogs {
    fun pickApps(activity: Activity, store: BlockerStore, texts: JSONObject, onDone: (Int) -> Unit) {
        val selected = store.blockedPackages.toMutableSet()
        val apps = InstalledApps.launchable(activity).sortedByDescending { it.packageName in selected }
        CardDialog(activity, texts.optString("title"))
            .list(AppRowAdapter(apps.map { it to it.label }, checkable = true)) {
                choiceMode = ListView.CHOICE_MODE_MULTIPLE
                apps.forEachIndexed { index, app -> setItemChecked(index, app.packageName in selected) }
                setOnItemClickListener { _, _, index, _ ->
                    val app = apps[index].packageName
                    if (isItemChecked(index)) selected.add(app) else selected.remove(app)
                }
            }
            .button(texts.optString("done"), GameStyle.CORAL) {
                store.blockedPackages = selected
                onDone(selected.size)
            }
            .button(texts.optString("cancel"), GameStyle.SAND)
            .show()
    }

    fun usageReport(activity: Activity, texts: JSONObject) {
        val rows = todayUsage(activity).map { (app, minutes) -> app to texts.optString("line", "%s: %d").format(app.label, minutes) }
        val dialog = CardDialog(activity, texts.optString("title"))
        if (rows.isEmpty()) dialog.message(texts.optString("empty")) else dialog.list(AppRowAdapter(rows, checkable = false))
        dialog.button(texts.optString("close"), GameStyle.CORAL).show()
    }

    private fun todayUsage(context: Context): List<Pair<InstalledApp, Long>> {
        if (!Permissions.hasUsageAccess(context)) return emptyList()
        val tracker = UsageTracker(context).apply { update(System.currentTimeMillis()) }
        val apps = InstalledApps.launchable(context).associateBy { it.packageName }
        return tracker.usedMsByPackage()
            .mapNotNull { (pkg, usedMs) ->
                val minutes = usedMs / 60000
                apps[pkg]?.takeIf { minutes >= 1 }?.let { it to minutes }
            }
            .sortedByDescending { it.second }
            .take(MAX_LINES)
    }

    private const val MAX_LINES = 15
}
