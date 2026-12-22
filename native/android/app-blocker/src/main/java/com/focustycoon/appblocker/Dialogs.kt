package com.focustycoon.appblocker

import android.app.Activity
import android.app.AlertDialog
import android.view.WindowManager
import android.app.usage.UsageStatsManager
import android.content.Context
import org.json.JSONObject
import java.util.Calendar

object Dialogs {
    fun pickApps(activity: Activity, store: BlockerStore, texts: JSONObject, onDone: (Int) -> Unit) {
        val apps = InstalledApps.launchable(activity)
        val selected = store.blockedPackages.toMutableSet()
        val checked = apps.map { it.packageName in selected }.toBooleanArray()
        AlertDialog.Builder(activity, THEME)
            .setTitle(texts.optString("title"))
            .setMultiChoiceItems(apps.map { it.label }.toTypedArray(), checked) { _, index, isChecked ->
                if (isChecked) selected.add(apps[index].packageName) else selected.remove(apps[index].packageName)
            }
            .setPositiveButton(texts.optString("done")) { _, _ ->
                store.blockedPackages = selected
                onDone(selected.size)
            }
            .setNegativeButton(texts.optString("cancel"), null)
            .showCapped(activity)
    }

    fun usageReport(activity: Activity, texts: JSONObject) {
        val lines = todayUsage(activity).map { (label, minutes) -> texts.optString("line", "%s: %d").format(label, minutes) }
        val builder = AlertDialog.Builder(activity, THEME)
            .setTitle(texts.optString("title"))
            .setPositiveButton(texts.optString("close"), null)
        if (lines.isEmpty()) builder.setMessage(texts.optString("empty")) else builder.setItems(lines.toTypedArray(), null)
        builder.showCapped(activity)
    }

    private fun AlertDialog.Builder.showCapped(activity: Activity) {
        val window = show().window ?: return
        val metrics = activity.resources.displayMetrics
        val width = (metrics.widthPixels * WIDTH_SHARE).toInt()
        val maxHeight = (metrics.heightPixels * HEIGHT_SHARE).toInt()
        window.setLayout(width, WindowManager.LayoutParams.WRAP_CONTENT)
        window.decorView.post {
            if (window.decorView.height > maxHeight) window.setLayout(width, maxHeight)
        }
    }

    private fun todayUsage(context: Context): List<Pair<String, Long>> {
        if (!Permissions.hasUsageAccess(context)) return emptyList()
        val usage = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val start = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val labels = InstalledApps.launchable(context).associate { it.packageName to it.label }
        return usage.queryAndAggregateUsageStats(start, System.currentTimeMillis())
            .mapNotNull { (pkg, stats) ->
                val minutes = stats.totalTimeInForeground / 60000
                labels[pkg]?.takeIf { minutes >= 1 }?.let { it to minutes }
            }
            .sortedByDescending { it.second }
            .take(MAX_LINES)
    }

    private const val MAX_LINES = 15
    private const val WIDTH_SHARE = 0.9
    private const val HEIGHT_SHARE = 0.8
    private val THEME = android.R.style.Theme_DeviceDefault_Light_Dialog_Alert
}
