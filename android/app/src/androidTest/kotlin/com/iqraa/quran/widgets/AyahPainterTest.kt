package com.iqraa.quran.widgets

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class AyahPainterTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val painter = AyahPainter(context)
    private val ayahs = Ayahs.of(context).all
    private val density = 2.625f

    /** Nothing reaches the edge, so nothing is lost there. */
    private fun edgesAreClear(b: Bitmap): Boolean {
        val rows = IntArray(b.width)
        for (y in listOf(0, b.height - 1)) {
            b.getPixels(rows, 0, b.width, 0, y, b.width, 1)
            if (rows.any { Color.alpha(it) > 0 }) return false
        }
        val columns = IntArray(b.height)
        for (x in listOf(0, b.width - 1)) {
            b.getPixels(columns, 0, 1, x, 0, 1, b.height)
            if (columns.any { Color.alpha(it) > 0 }) return false
        }
        return true
    }

    private fun allFit(width: Int, height: Int, size: Float) {
        val wrong = ayahs.mapNotNull {
            val painted = painter.paint(it.text, width, height, size, Color.WHITE)
            val dp = painted.size / density
            when {
                painted.cut -> "${it.ref} cut"
                dp < 11 -> "${it.ref} $dp dp"
                !edgesAreClear(painted.bitmap) -> "${it.ref} at the edge"
                else -> null
            }
        }
        assertEquals(emptyList<String>(), wrong)
    }

    @Test
    fun everyAyahFitsTheSmallestAyahWidget() = allFit((226 * density).toInt(), (56 * density).toInt(), 25 * density)

    @Test
    fun everyAyahFitsTheSmallestFrameOnTheLockScreen() = allFit(540, 336 - 60, 0.054f * 1080)

    /** The first row with anything on it. */
    private fun top(text: String): Int {
        val b = painter.paint(text, 400, 400, 120f, Color.WHITE).bitmap
        val row = IntArray(b.width)
        return (0 until b.height).first { y ->
            b.getPixels(row, 0, b.width, 0, y, b.width, 1)
            row.any { Color.alpha(it) > 128 }
        }
    }

    /** One of the Complex's fonts puts it on the letter, and "شَدِيدٞ" reads as another word. */
    @Test
    fun theOpenDammatanIsAboveItsLetter() {
        for (letter in listOf("د", "ق", "م", "ر")) {
            assertTrue(letter, top(letter + "\u065E") < top(letter) - 10)
        }
    }

    @Test
    fun aLongAyahInThePlayerIsCutAtTheSmallestSize() {
        val long = List(12) { "ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِ" }.joinToString(" ")
        val painted = painter.paint(long, 700, 250, 70f, Color.WHITE, min = 16 * density, maxLines = 3)
        assertTrue(painted.cut)
        assertEquals(16 * density, painted.size, 0.01f)
        assertTrue(edgesAreClear(painted.bitmap))
    }

    @Test
    fun aShortAyahKeepsItsSize() {
        val painted = painter.paint("ٱللَّهُ أَحَدٌ", 900, 400, 60f, Color.WHITE, min = 40f)
        assertFalse(painted.cut)
        assertEquals(60f, painted.size, 0f)
    }

    @Test
    fun nothingIsAClearPicture() {
        assertTrue(edgesAreClear(painter.paint("", 10, 10, 60f, Color.WHITE).bitmap))
        assertEquals(1, painter.paint("", 0, 0, 60f, Color.WHITE).bitmap.width)
    }

    /** To be looked at: marks whole, words joined. */
    @Test
    fun aSheetOfAyahs() {
        val some = ayahs.filterIndexed { i, _ -> i % 9 == 0 }.take(12)
        val sheet = Bitmap.createBitmap(1240, 6 * 300, Bitmap.Config.ARGB_8888)
        Canvas(sheet).apply {
            drawColor(0xFF0B6B50.toInt())
            some.forEachIndexed { i, a ->
                val p = painter.paint(a.text, 600, 280, 66f, Color.WHITE, shadow = true)
                drawBitmap(p.bitmap, 10f + i % 2 * 620, 10f + i / 2 * 300, Paint())
            }
        }
        File(context.getExternalFilesDir(null), "sheet.png").outputStream().use {
            sheet.compress(Bitmap.CompressFormat.PNG, 100, it)
        }
    }
}
