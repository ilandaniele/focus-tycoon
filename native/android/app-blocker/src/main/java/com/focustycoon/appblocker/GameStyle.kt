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
    val CREAM = Color.rgb(0xFF, 0xF8, 0xEC)
    val SAND = Color.rgb(0xEF, 0xE2, 0xC8)
    val SAND_DARK = Color.rgb(0xE2, 0xD2, 0xB3)
    val INK = Color.rgb(0x3D, 0x3A, 0x35)
    val CORAL = Color.rgb(0xF0, 0x8A, 0x6C)
    val MINT = Color.rgb(0x7F, 0xD1, 0xB9)
    val MINT_SOFT = Color.rgb(0xDD, 0xF1, 0xE6)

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
