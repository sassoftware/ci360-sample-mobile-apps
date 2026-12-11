package com.example.ci360simple

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.graphics.drawable.GradientDrawable
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.core.content.res.ResourcesCompat

/** Hand-built views matching the real app's card/section look -- no module system behind it. */
object Style {

    fun dp(context: Context, value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()

    private var cachedTypeface: Typeface? = null

    /** The same Material Icons font the reference app bundles -- real glyphs, not hand-drawn shapes. */
    private fun iconTypeface(context: Context): Typeface =
        cachedTypeface ?: requireNotNull(ResourcesCompat.getFont(context, R.font.material_icons_regular))
            .also { cachedTypeface = it }

    /** Resolves a manifest color token (shared/design/tokens.json names) to this app's color resource. */
    private fun tokenColor(context: Context, token: String): Int = ContextCompat.getColor(
        context,
        when (token) {
            "amber" -> R.color.ci360_amber
            "muted" -> R.color.ci360_muted
            "light" -> R.color.ci360_light
            "secondary" -> R.color.ci360_secondary
            "danger" -> R.color.ci360_danger
            "green" -> R.color.ci360_green
            "purple" -> R.color.ci360_purple
            else -> R.color.ci360_primary
        },
    )

    private fun iconGlyph(context: Context, iconId: String, sizeSp: Float, color: Int): View =
        TextView(context).apply {
            text = Ci360Icons.glyph(iconId)
            typeface = iconTypeface(context)
            textSize = sizeSp
            gravity = Gravity.CENTER
            setTextColor(color)
        }

    /** The big icon-box + bold title row every screen starts with (e.g. "Home Screen"). */
    fun screenHeader(context: Context, iconId: String, title: String): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(context, 24), dp(context, 24), dp(context, 24), dp(context, 20))
        }
        val iconBox = LinearLayout(context).apply {
            layoutParams = LinearLayout.LayoutParams(dp(context, 48), dp(context, 48))
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#E3F0FB"))
        }
        iconBox.addView(iconGlyph(context, iconId, 22f, ContextCompat.getColor(context, R.color.ci360_primary)))
        val titleView = TextView(context).apply {
            text = title
            textSize = 22f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(ContextCompat.getColor(context, R.color.ci360_text))
            setPadding(dp(context, 16), 0, 0, 0)
        }
        row.addView(iconBox)
        row.addView(titleView)
        return row
    }

    fun divider(context: Context): View = View(context).apply {
        layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(context, 1)).apply {
            setMargins(dp(context, 24), 0, dp(context, 24), dp(context, 16))
        }
        setBackgroundColor(ContextCompat.getColor(context, R.color.ci360_border))
    }

    /** Small gray uppercase label above a card group, e.g. "SDK CONTROL". */
    fun sectionLabel(context: Context, text: String): View = TextView(context).apply {
        this.text = text.uppercase()
        textSize = 12f
        setTypeface(typeface, Typeface.BOLD)
        setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
        letterSpacing = 0.05f
        setPadding(dp(context, 24), 0, dp(context, 24), dp(context, 8))
    }

    /** A rounded, bordered card that groups one or more rows with dividers between them. */
    fun cardGroup(context: Context, vararg rows: View): View {
        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = ContextCompat.getDrawable(context, R.drawable.card_bg)
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                setMargins(dp(context, 24), 0, dp(context, 24), dp(context, 20))
            }
        }
        rows.forEachIndexed { index, row ->
            if (index > 0) {
                card.addView(View(context).apply {
                    layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(context, 1))
                    setBackgroundColor(ContextCompat.getColor(context, R.color.ci360_border))
                })
            }
            card.addView(row)
        }
        return card
    }

    /** One row inside a card: icon box, title + subtitle, optional chevron, optional click. */
    fun cardRow(
        context: Context,
        title: String,
        subtitle: String? = null,
        navigable: Boolean = false,
        iconId: String? = null,
        onClick: (() -> Unit)? = null,
    ): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(context, 16), dp(context, 16), dp(context, 16), dp(context, 16))
            isClickable = onClick != null
            isFocusable = onClick != null
            onClick?.let { handler ->
                val outValue = android.util.TypedValue()
                context.theme.resolveAttribute(android.R.attr.selectableItemBackground, outValue, true)
                setBackgroundResource(outValue.resourceId)
                setOnClickListener { handler() }
            }
        }
        if (iconId != null) {
            val iconColor = tokenColor(context, Ci360Icons.colorToken(iconId))
            android.util.Log.d(
                "CI360Simple",
                "cardRow icon=$iconId token=${Ci360Icons.colorToken(iconId)} color=#${Integer.toHexString(iconColor)}",
            )
            val iconBox = LinearLayout(context).apply {
                layoutParams = LinearLayout.LayoutParams(dp(context, 40), dp(context, 40)).apply {
                    marginEnd = dp(context, 16)
                }
                gravity = Gravity.CENTER
                background = GradientDrawable().apply {
                    shape = GradientDrawable.RECTANGLE
                    cornerRadius = dp(context, 10).toFloat()
                    setColor(androidx.core.graphics.ColorUtils.setAlphaComponent(iconColor, 31))
                }
            }
            iconBox.addView(iconGlyph(context, iconId, 18f, iconColor))
            row.addView(iconBox)
        }
        val texts = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        texts.addView(TextView(context).apply {
            text = title
            textSize = 16f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(ContextCompat.getColor(context, R.color.ci360_text))
        })
        if (!subtitle.isNullOrBlank()) {
            texts.addView(TextView(context).apply {
                text = subtitle
                textSize = 13f
                setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
            })
        }
        row.addView(texts)
        if (navigable) {
            row.addView(TextView(context).apply {
                text = "›"
                textSize = 20f
                setTextColor(ContextCompat.getColor(context, R.color.ci360_light))
            })
        }
        return row
    }

    /** A plain paragraph of body text, e.g. an explanation above a form or button. */
    fun bodyText(context: Context, text: String): View = TextView(context).apply {
        this.text = text
        textSize = 14f
        setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
        setPadding(dp(context, 24), 0, dp(context, 24), dp(context, 16))
    }

    /** A label/value row, e.g. Info's "Application  CI 360 Reference". */
    fun valueRow(context: Context, label: String, value: String, selectable: Boolean = false): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(dp(context, 16), dp(context, 14), dp(context, 16), dp(context, 14))
        }
        row.addView(TextView(context).apply {
            text = label
            textSize = 15f
            setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 0.42f)
        })
        row.addView(TextView(context).apply {
            text = value
            textSize = 15f
            gravity = Gravity.END
            setTextColor(ContextCompat.getColor(context, R.color.ci360_text))
            // Device ID (and anything else marked selectable) can be long-pressed to copy.
            if (selectable) setTextIsSelectable(true)
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 0.58f)
        })
        return row
    }

    /** An outlined text field with a floating-style label above it, inside a card row. */
    fun fieldRow(context: Context, label: String, initialValue: String): Pair<View, EditText> {
        val column = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(context, 16), dp(context, 12), dp(context, 16), dp(context, 12))
        }
        column.addView(TextView(context).apply {
            text = label
            textSize = 13f
            setTextColor(ContextCompat.getColor(context, R.color.ci360_muted))
        })
        val input = EditText(context).apply {
            setText(initialValue)
            textSize = 16f
            setTextColor(ContextCompat.getColor(context, R.color.ci360_text))
            setPadding(0, dp(context, 6), 0, dp(context, 6))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setStroke(0, Color.TRANSPARENT)
                setColor(Color.TRANSPARENT)
            }
        }
        column.addView(input)
        column.addView(View(context).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(context, 1))
            setBackgroundColor(ContextCompat.getColor(context, R.color.ci360_border))
        })
        return column to input
    }

    private fun button(context: Context, label: String, backgroundColor: Int, textColor: Int, onClick: () -> Unit): View =
        TextView(context).apply {
            text = label
            textSize = 15f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(textColor)
            gravity = Gravity.CENTER
            setPadding(0, dp(context, 16), 0, dp(context, 16))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(context, 8).toFloat()
                setColor(backgroundColor)
            }
            isClickable = true
            isFocusable = true
            setOnClickListener { onClick() }
        }

    fun primaryButton(context: Context, label: String, onClick: () -> Unit): View =
        button(context, label, ContextCompat.getColor(context, R.color.ci360_primary), Color.WHITE, onClick)

    fun dangerButton(context: Context, label: String, onClick: () -> Unit): View =
        button(context, label, ContextCompat.getColor(context, R.color.ci360_danger), Color.WHITE, onClick)

    /** Two buttons side by side with a gap, e.g. Save / Clear. */
    fun buttonRow(context: Context, vararg buttons: View): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(dp(context, 24), 0, dp(context, 24), dp(context, 20))
        }
        buttons.forEachIndexed { index, button ->
            if (index > 0) {
                row.addView(View(context).apply {
                    layoutParams = LinearLayout.LayoutParams(dp(context, 12), 0)
                })
            }
            row.addView(button, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        }
        return row
    }

    /** One row of the Debug Log's Timestamp/Type/Function/Actual Code table. */
    fun debugTableRow(
        context: Context,
        timestamp: String,
        type: String,
        source: String,
        code: String,
        header: Boolean = false,
        typeColor: Int? = null,
        onClick: (() -> Unit)? = null,
    ): View {
        val textColor = ContextCompat.getColor(context, R.color.ci360_text)
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(context, 8), dp(context, 6), dp(context, 8), dp(context, 6))
            setBackgroundColor(if (header) Color.parseColor("#F1F1F1") else Color.WHITE)
            onClick?.let { handler ->
                isClickable = true
                setOnClickListener { handler() }
            }
        }
        fun cell(text: String, widthDp: Int, color: Int, weight: Float = 0f) = TextView(context).apply {
            this.text = text
            textSize = 11f
            setTextColor(color)
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
            setTypeface(typeface, if (header) Typeface.BOLD else Typeface.NORMAL)
            layoutParams = if (weight > 0)
                LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, weight)
            else
                LinearLayout.LayoutParams(dp(context, widthDp), LinearLayout.LayoutParams.WRAP_CONTENT)
        }
        row.addView(cell(timestamp, 64, textColor))
        row.addView(cell(type, 56, if (header) textColor else (typeColor ?: textColor)))
        row.addView(cell(source, 76, textColor))
        row.addView(cell(code, 0, if (header) textColor else ContextCompat.getColor(context, R.color.ci360_primary), 1f))
        return row
    }

    /** A small pill button used for the Debug Log's ALL/Clear/level filter chips. */
    fun filterChip(context: Context, label: String, active: Boolean, danger: Boolean = false, onClick: () -> Unit): View =
        TextView(context).apply {
            text = label.uppercase()
            textSize = 10f
            setTypeface(typeface, Typeface.BOLD)
            gravity = Gravity.CENTER
            setPadding(0, dp(context, 6), 0, dp(context, 6))
            val color = when {
                danger -> ContextCompat.getColor(context, R.color.ci360_danger)
                active -> ContextCompat.getColor(context, R.color.ci360_primary)
                else -> ContextCompat.getColor(context, R.color.ci360_muted)
            }
            setTextColor(color)
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(context, 6).toFloat()
                setStroke(dp(context, 1), color)
                setColor(Color.WHITE)
            }
            isClickable = true
            setOnClickListener { onClick() }
        }
}
