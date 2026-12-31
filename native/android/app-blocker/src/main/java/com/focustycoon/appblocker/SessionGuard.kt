package com.focustycoon.appblocker

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import org.json.JSONArray
import org.json.JSONObject

class SessionPlan(json: String) {
    private val data = JSONObject(json)
    val windows = BlockerStore.parseWindows((data.optJSONArray("windows") ?: JSONArray()).toString())
    val pauses = data.optBoolean("pauses")
    val graceS = data.optLong("grace_s")
    val texts = data.optJSONObject("texts") ?: JSONObject()
    val alarms = (data.optJSONArray("alarms") ?: JSONArray()).let { ids -> (0 until ids.length()).map(ids::getInt) }

    fun windowAt(now: Long) = windows.firstOrNull { now >= it.start && now < it.end }

    fun isOver(now: Long) = windows.none { it.end > now }
}

class SessionGuard(private val context: Context, private val store: BlockerStore) {
    private val alert = AppAlert(context, CHANNEL_ID, ALERT_ID)
    private var elsewhereSince = 0L

    fun check(foregroundApp: String?, shielded: Boolean, now: Long) {
        val plan = store.session ?: return
        val isUsingAnother = plan.pauses && store.leftAt == 0L && plan.windowAt(now) != null &&
            !shielded && foregroundApp != null && !isNeutral(foregroundApp)
        if (!isUsingAnother) {
            elsewhereSince = 0L
            return
        }
        if (elsewhereSince == 0L) elsewhereSince = now
        if (now - elsewhereSince >= plan.graceS) pause(plan, now)
    }

    private fun pause(plan: SessionPlan, now: Long) {
        store.leftAt = now
        elsewhereSince = 0L
        plan.alarms.forEach(::cancelPhaseNotification)
        alert.show(plan.texts.optString("paused"), plan.texts.optString("paused_body"), plan.texts)
    }

    private fun isNeutral(app: String) = app == context.packageName || app in SYSTEM_APPS || app == launcher()

    private fun launcher(): String? {
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        return context.packageManager.resolveActivity(home, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName
    }

    private fun cancelPhaseNotification(id: Int) {
        val intent = Intent().setClassName(context, PHASE_NOTIFICATION_RECEIVER)
        val pending = PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
        if (pending != null) (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pending)
    }

    companion object {
        private const val CHANNEL_ID = "session_paused"
        const val ALERT_ID = 7403
        private const val PHASE_NOTIFICATION_RECEIVER = "org.godotengine.plugin.notification.NotificationReceiver"
        private val SYSTEM_APPS = setOf("android", "com.android.systemui", "com.android.settings", "com.google.android.permissioncontroller")
    }
}
