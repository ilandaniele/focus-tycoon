package com.focustycoon.appblocker

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

data class Shield(
    val title: String,
    val body: String,
    val status: String,
    val button: String,
    val extendButton: String? = null,
)

class ShieldOverlay(private val context: Context, private val onExtend: () -> Unit) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var root: View? = null
    private var shownTitle: String? = null
    private var statusLabel: TextView? = null

    fun show(shield: Shield) {
        if (shownTitle != shield.title) {
            hide()
            root = build(shield).also { windowManager.addView(it, layoutParams()) }
            shownTitle = shield.title
        }
        statusLabel?.text = shield.status
    }

    fun hide() {
        root?.let { windowManager.removeView(it) }
        root = null
        shownTitle = null
        statusLabel = null
    }

    private fun build(shield: Shield): View {
        val content = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
        }
        content.addView(gameIcon())
        content.addView(text(shield.title, 28f, TITLE_COLOR))
        content.addView(text(shield.body, 17f, BODY_COLOR))
        statusLabel = text(shield.status, 20f, TITLE_COLOR)
        content.addView(statusLabel)
        content.addView(primaryButton(shield.button), size(ViewGroup.LayoutParams.WRAP_CONTENT))
        shield.extendButton?.let { content.addView(extendButton(it), size(ViewGroup.LayoutParams.WRAP_CONTENT)) }
        enter(content)
        return LinearLayout(context).apply {
            gravity = Gravity.CENTER
            setBackgroundColor(BACKGROUND)
            val pad = dp(32)
            setPadding(pad, pad, pad, pad)
            addView(content, size(ViewGroup.LayoutParams.MATCH_PARENT))
        }
    }

    private fun size(width: Int) = LinearLayout.LayoutParams(width, ViewGroup.LayoutParams.WRAP_CONTENT)

    private fun enter(view: View) {
        view.alpha = 0f
        view.scaleX = ENTER_SCALE
        view.scaleY = ENTER_SCALE
        view.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(ENTER_MS).setInterpolator(DecelerateInterpolator(2f)).start()
    }

    private fun gameIcon() = ImageView(context).apply {
        setImageDrawable(context.packageManager.getApplicationIcon(context.packageName))
        layoutParams = LinearLayout.LayoutParams(dp(112), dp(112)).apply { bottomMargin = dp(24) }
    }

    private fun text(value: String, sizeSp: Float, color: Int) = TextView(context).apply {
        text = value
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
        setTextColor(color)
        gravity = Gravity.CENTER
        setPadding(0, 0, 0, dp(20))
    }

    private fun primaryButton(label: String) = plainButton(label).apply {
        setTextColor(Color.WHITE)
        background = GradientDrawable().apply {
            setColor(ACCENT)
            cornerRadius = dp(24).toFloat()
        }
        setOnClickListener { openGame() }
    }

    private fun extendButton(label: String) = plainButton(label).apply {
        setTextColor(BODY_COLOR)
        background = null
        setOnClickListener {
            onExtend()
            hide()
        }
        countDown(this, label, EXTEND_WAIT_S)
    }

    private fun countDown(button: Button, label: String, secondsLeft: Int) {
        button.isEnabled = secondsLeft == 0
        button.alpha = if (button.isEnabled) 1f else WAITING_ALPHA
        button.text = if (button.isEnabled) label else "$label ($secondsLeft)"
        if (secondsLeft > 0) button.postDelayed({ countDown(button, label, secondsLeft - 1) }, 1000L)
    }

    private fun plainButton(label: String) = Button(context).apply {
        text = label
        isAllCaps = false
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
        setPadding(dp(28), dp(12), dp(28), dp(12))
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
        private const val ENTER_SCALE = 0.92f
        private const val ENTER_MS = 250L
        private const val EXTEND_WAIT_S = 5
        private const val WAITING_ALPHA = 0.5f
    }
}
