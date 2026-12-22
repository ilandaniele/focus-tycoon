package com.focustycoon.appblocker

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject

class ShieldOverlay(private val context: Context) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var root: View? = null
    private var remainingLabel: TextView? = null

    val isShown: Boolean get() = root != null

    fun show(texts: JSONObject, remainingS: Long) {
        if (root == null) {
            root = build(texts)
            windowManager.addView(root, layoutParams())
        }
        remainingLabel?.text = texts.optString("remaining", "%s").format(mmss(remainingS))
    }

    fun hide() {
        root?.let { windowManager.removeView(it) }
        root = null
        remainingLabel = null
    }

    private fun build(texts: JSONObject): View {
        val layout = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(BACKGROUND)
            val pad = dp(32)
            setPadding(pad, pad, pad, pad)
        }
        layout.addView(text(texts.optString("title"), 26f, TITLE_COLOR))
        layout.addView(text(texts.optString("body"), 17f, BODY_COLOR))
        remainingLabel = text("", 20f, TITLE_COLOR)
        layout.addView(remainingLabel)
        layout.addView(button(texts.optString("button")))
        return layout
    }

    private fun text(value: String, sizeSp: Float, color: Int) = TextView(context).apply {
        text = value
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
        setTextColor(color)
        gravity = Gravity.CENTER
        setPadding(0, 0, 0, dp(20))
    }

    private fun button(label: String) = Button(context).apply {
        text = label
        isAllCaps = false
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
        background = GradientDrawable().apply {
            setColor(ACCENT)
            cornerRadius = dp(24).toFloat()
        }
        setPadding(dp(28), dp(12), dp(28), dp(12))
        setOnClickListener { openGame() }
    }

    private fun openGame() {
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        context.startActivity(launch)
        hide()
    }

    private fun layoutParams() = WindowManager.LayoutParams(
        WindowManager.LayoutParams.MATCH_PARENT,
        WindowManager.LayoutParams.MATCH_PARENT,
        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
        PixelFormat.OPAQUE,
    )

    private fun dp(value: Int) = (value * context.resources.displayMetrics.density).toInt()

    companion object {
        private val BACKGROUND = Color.rgb(0xF4, 0xEE, 0xE1)
        private val TITLE_COLOR = Color.rgb(0x2E, 0x3B, 0x2F)
        private val BODY_COLOR = Color.rgb(0x5A, 0x63, 0x55)
        private val ACCENT = Color.rgb(0x4F, 0x8A, 0x5B)

        fun mmss(seconds: Long) = "%d:%02d".format(seconds / 60, seconds % 60)
    }
}
