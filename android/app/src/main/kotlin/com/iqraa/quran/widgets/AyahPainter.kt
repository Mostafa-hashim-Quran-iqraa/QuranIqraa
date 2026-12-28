package com.iqraa.quran.widgets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextDirectionHeuristics
import android.text.TextPaint
import android.text.TextUtils
import kotlin.math.ceil

/** An ayah's picture. [size] is what its letters came to; [cut] when only its beginning is there; [bottom] where they end. */
class Painted(val bitmap: Bitmap, val size: Float, val cut: Boolean, val bottom: Float)

/**
 * Draws the ayahs as pictures: widgets, wallpapers and notifications take no font. Shubah's font comes with quran_lib
 * and has every mark of Hafs in its place; the font of the app's own lists puts the open dammatan on the letter.
 */
class AyahPainter(context: Context) {
    private val font = fontOf(context)

    /**
     * [text] in the middle of [width] by [height] pixels. It is smaller than [size] when that is what it takes to
     * have all of it in. With [min] it does not get smaller than that: it is cut, and ends with "…".
     */
    fun paint(
        text: String,
        width: Int,
        height: Int,
        size: Float,
        color: Int,
        shadow: Boolean = false,
        min: Float? = null,
        maxLines: Int = Int.MAX_VALUE,
    ): Painted {
        val bitmap = Bitmap.createBitmap(width.coerceAtLeast(1), height.coerceAtLeast(1), Bitmap.Config.ARGB_8888)
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG or TextPaint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = font
            this.color = color
        }
        fun layout(at: Float, lines: Int = Int.MAX_VALUE): StaticLayout {
            paint.textSize = at
            val room = (width - 2 * margin(at)).coerceAtLeast(1)
            return StaticLayout.Builder.obtain(text, 0, text.length, paint, room)
                .setAlignment(Layout.Alignment.ALIGN_CENTER)
                .setTextDirection(TextDirectionHeuristics.RTL)
                .setBreakStrategy(Layout.BREAK_STRATEGY_BALANCED)
                .setIncludePad(true)
                .apply { if (lines != Int.MAX_VALUE) setMaxLines(lines).setEllipsize(TextUtils.TruncateAt.END) }
                .build()
        }
        fun fits(at: Float): Boolean {
            val all = layout(at)
            return all.height + 2 * margin(at) <= height && all.lineCount <= maxLines && !breaksWord(all)
        }

        val least = min ?: SMALLEST
        var at = size
        var cut = false
        if (!fits(size)) {
            if (min != null && !fits(least)) {
                at = least
                cut = true
            } else {
                var small = least
                var large = size
                while (large - small > 0.25f) {
                    val middle = (small + large) / 2
                    if (fits(middle)) small = middle else large = middle
                }
                at = small
            }
        }
        val lines = if (cut) {
            val all = layout(at)
            val room = height - 2 * margin(at)
            (0 until all.lineCount).count { all.getLineBottom(it) <= room }.coerceIn(1, maxLines)
        } else {
            Int.MAX_VALUE
        }
        val drawn = layout(at, lines)
        if (shadow) paint.setShadowLayer(at * 0.12f, 0f, at * 0.03f, Color.argb(166, 0, 0, 0))
        Canvas(bitmap).apply {
            translate(margin(at).toFloat(), (height - drawn.height) / 2f)
            drawn.draw(this)
        }
        return Painted(bitmap, at, cut, (height + drawn.height) / 2f)
    }

    /** A line narrower than a word is broken inside it, which no ayah may be. */
    private fun breaksWord(layout: StaticLayout): Boolean =
        (0 until layout.lineCount - 1).any { !layout.text[layout.getLineEnd(it) - 1].isWhitespace() }

    companion object {
        private const val SMALLEST = 1f
        private var font: Typeface? = null

        /** The letters and their marks reach out of their lines. */
        private fun margin(size: Float): Int = ceil(size * 0.2f).toInt()

        private fun fontOf(context: Context): Typeface = font
            ?: Typeface.createFromAsset(
                context.assets,
                "flutter_assets/packages/quran_lib/assets/fonts/riwayat/kfgqpc_shubah.ttf",
            ).also { font = it }
    }
}
