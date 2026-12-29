package com.focustycoon.appblocker

import android.app.Activity
import android.app.Dialog
import android.content.Context
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.view.ViewGroup
import android.view.Window
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.widget.BaseAdapter
import android.widget.LinearLayout
import android.widget.ListView
import kotlin.math.min

class CardDialog(private val activity: Activity, title: String) {
    private val metrics = activity.resources.displayMetrics
    private val dialog = Dialog(activity).apply { requestWindowFeature(Window.FEATURE_NO_TITLE) }
    private val card = LinearLayout(activity).apply {
        orientation = LinearLayout.VERTICAL
        background = GameStyle.rounded(GameStyle.CREAM, activity.dp(28).toFloat())
        val pad = activity.dp(20)
        setPadding(pad, pad, pad, pad)
    }

    init {
        card.addView(GameStyle.label(activity, title, 22f, GameStyle.BOLD), spaced(4, 12))
    }

    fun message(text: String) = apply {
        card.addView(GameStyle.label(activity, text, 17f, GameStyle.REGULAR), spaced(0, 8))
    }

    fun list(adapter: BaseAdapter, setup: ListView.() -> Unit = {}) = apply {
        val list = ListView(activity).apply {
            this.adapter = adapter
            divider = null
            selector = ColorDrawable(Color.TRANSPARENT)
            isVerticalScrollBarEnabled = false
            isVerticalFadingEdgeEnabled = true
            setFadingEdgeLength(activity.dp(24))
            setup()
        }
        val maxHeight = (metrics.heightPixels * LIST_HEIGHT_SHARE).toInt()
        val height = min(adapter.count * activity.dp(AppRow.HEIGHT), maxHeight)
        card.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, height))
    }

    fun button(text: String, color: Int, onClick: () -> Unit = {}) = apply {
        val button = GameStyle.button(activity, text, color) {
            onClick()
            dialog.dismiss()
        }
        card.addView(button, spaced(10, 0))
    }

    fun show() {
        dialog.setContentView(card)
        dialog.window?.apply {
            setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
            addFlags(WindowManager.LayoutParams.FLAG_DIM_BEHIND)
            setDimAmount(DIM)
            setLayout(min((metrics.widthPixels * WIDTH_SHARE).toInt(), activity.dp(MAX_WIDTH)), ViewGroup.LayoutParams.WRAP_CONTENT)
        }
        dialog.show()
        enter()
    }

    private fun enter() {
        card.alpha = 0f
        card.scaleX = ENTER_SCALE
        card.scaleY = ENTER_SCALE
        card.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(ENTER_MS).setInterpolator(DecelerateInterpolator(2f)).start()
    }

    private fun spaced(top: Int, bottom: Int) =
        LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            topMargin = activity.dp(top)
            bottomMargin = activity.dp(bottom)
        }

    companion object {
        private const val WIDTH_SHARE = 0.9
        private const val MAX_WIDTH = 480
        private const val LIST_HEIGHT_SHARE = 0.55
        private const val DIM = 0.5f
        private const val ENTER_SCALE = 0.95f
        private const val ENTER_MS = 200L
    }
}

internal fun Context.dp(value: Int) = (value * resources.displayMetrics.density).toInt()
