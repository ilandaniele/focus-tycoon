package com.focustycoon.appblocker

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.TextView

object GameStyle {
    val CREAM = Color.rgb(0xFF, 0xFD, 0xF8)
    val LAVENDER = Color.rgb(0xDB, 0xCF, 0xEE)
    val OUTLINE = Color.rgb(0xBB, 0xA9, 0xF2)
    val INK = Color.rgb(0x40, 0x30, 0x5C)
    val SUN = Color.rgb(0xFF, 0xB9, 0x36)
    val LEAF = Color.rgb(0x5F, 0xAF, 0x7A)
    val LEAF_SOFT = Color.rgb(0xE2, 0xF3, 0xE8)

    const val REGULAR = 600
    const val BOLD = 800

    private const val PRESSED_SCALE = 0.97f
    private const val PRESS_MS = 120L

    fun rounded(color: Int, radius: Float) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = radius
    }

    fun label(context: Context, value: String, sizeSp: Float, weight: Int) = TextView(context).apply {
        text = value
        setTextColor(INK)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            typeface = resources.getFont(R.font.nunito)
            fontVariationSettings = "'wght' $weight"
        } else {
            typeface = Typeface.DEFAULT_BOLD
        }
    }

    fun button(context: Context, value: String, color: Int, onClick: () -> Unit) = label(context, value, 18f, BOLD).apply {
        gravity = Gravity.CENTER
        minHeight = context.dp(52)
        background = rounded(color, context.dp(16).toFloat())
        isClickable = true
        isFocusable = true
        setOnClickListener { onClick() }
        shrinkOnPress(this)
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun shrinkOnPress(view: View) = view.setOnTouchListener { _, event ->
        val scale = when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> PRESSED_SCALE
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> 1f
            else -> return@setOnTouchListener false
        }
        view.animate().scaleX(scale).scaleY(scale).setDuration(PRESS_MS).start()
        false
    }
}
