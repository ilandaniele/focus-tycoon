package com.focustycoon.appblocker

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.BaseAdapter
import android.widget.Checkable
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout

class AppRow(context: Context, private val checkable: Boolean) : FrameLayout(context), Checkable {
    private val icon = ImageView(context)
    private val name = GameStyle.label(context, "", 17f, GameStyle.REGULAR).apply {
        maxLines = 1
        ellipsize = TextUtils.TruncateAt.END
    }
    private val check = GameStyle.label(context, "", 16f, GameStyle.BOLD).apply { gravity = Gravity.CENTER }
    private val body = LinearLayout(context).apply {
        gravity = Gravity.CENTER_VERTICAL
        setPadding(context.dp(10), 0, context.dp(12), 0)
    }
    private var checked = false

    init {
        body.addView(icon, LinearLayout.LayoutParams(context.dp(40), context.dp(40)))
        body.addView(name, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
            marginStart = context.dp(14)
            marginEnd = context.dp(10)
        })
        if (checkable) body.addView(check, LinearLayout.LayoutParams(context.dp(28), context.dp(28)))
        addView(body, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(HEIGHT - GAP), Gravity.CENTER))
        layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, context.dp(HEIGHT))
        minimumHeight = context.dp(HEIGHT)
        refresh()
    }

    fun bind(text: String, image: Drawable?) {
        name.text = text
        icon.setImageDrawable(image)
    }

    override fun isChecked() = checked

    override fun toggle() = setChecked(!checked)

    override fun setChecked(value: Boolean) {
        checked = value
        refresh()
    }

    override fun onInitializeAccessibilityNodeInfo(info: AccessibilityNodeInfo) {
        super.onInitializeAccessibilityNodeInfo(info)
        info.isCheckable = checkable
        info.isChecked = checked
    }

    private fun refresh() {
        body.background = GameStyle.rounded(if (checked) GameStyle.MINT_SOFT else Color.TRANSPARENT, context.dp(16).toFloat())
        check.text = if (checked) "✓" else ""
        check.background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            if (checked) setColor(GameStyle.MINT) else setStroke(context.dp(2), GameStyle.SAND_DARK)
        }
    }

    companion object {
        const val HEIGHT = 60
        private const val GAP = 6
    }
}

class AppRowAdapter(private val rows: List<Pair<InstalledApp, String>>, private val checkable: Boolean) : BaseAdapter() {
    private val icons = HashMap<String, Drawable?>()

    override fun getCount() = rows.size

    override fun getItem(position: Int) = rows[position].first

    override fun getItemId(position: Int) = position.toLong()

    override fun getView(position: Int, recycled: View?, parent: ViewGroup): View {
        val row = recycled as? AppRow ?: AppRow(parent.context, checkable)
        val (app, text) = rows[position]
        row.bind(text, icons.getOrPut(app.packageName) { InstalledApps.icon(parent.context, app.packageName) })
        return row
    }
}
