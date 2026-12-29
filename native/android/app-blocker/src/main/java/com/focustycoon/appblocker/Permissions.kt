package com.focustycoon.appblocker

import android.app.Activity
import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings

object Permissions {
    fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun hasOverlay(context: Context): Boolean = Settings.canDrawOverlays(context)

    fun hasAll(context: Context): Boolean = hasUsageAccess(context) && hasOverlay(context)

    fun openUsageAccess(activity: Activity) = activity.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))

    fun openNextSettings(activity: Activity) {
        val packageUri = Uri.parse("package:" + activity.packageName)
        val intent = when {
            !hasUsageAccess(activity) -> return openUsageAccess(activity)
            !hasOverlay(activity) -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, packageUri)
            else -> return
        }
        activity.startActivity(intent)
    }
}
