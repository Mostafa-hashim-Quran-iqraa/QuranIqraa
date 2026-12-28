package com.iqraa.quran.widgets

import android.graphics.Bitmap
import android.graphics.Color
import android.util.Size
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Draws only. It sets nothing, so any phone will do. */
@RunWith(AndroidJUnit4::class)
class LockDrawingTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    /** The lines crossed on the way up from the middle of the ornament. */
    private fun Bitmap.lines(): Int {
        val column = (0 until (height * 0.56f).toInt()).map { getPixel(width / 2, it) }
        val far = 6
        val marked = column.indices.map { at ->
            val ground = column[if (at >= far) at - far else at + far]
            listOf<(Int) -> Int>(Color::red, Color::green, Color::blue).any { abs(it(column[at]) - it(ground)) > 12 }
        }
        // A line of a few pixels marks the ground under it too.
        var lines = 0
        var last = -100
        marked.forEachIndexed { at, on -> if (on) { if (at - last > far * 2) lines++; last = at } }
        return lines
    }

    @Test
    fun theOrnamentIsOneSquare() {
        val size = Size(1080, 2400)
        val drawing = LockDrawing(context, "ar")
        val ours = listOf(LockBackground.GREEN, LockBackground.CREAM, LockBackground.NIGHT)
        val pictures = ours.map { drawing.background(it, null, size)!! }
        File(context.getExternalFilesDir(null), "ornament.png").outputStream().use {
            val sheet = Bitmap.createBitmap(size.width * 3, size.height, Bitmap.Config.ARGB_8888)
            pictures.forEachIndexed { at, p -> android.graphics.Canvas(sheet).drawBitmap(p, at * 1080f, 0f, null) }
            Bitmap.createScaledBitmap(sheet, 1080, 800, true).compress(Bitmap.CompressFormat.PNG, 100, it)
        }
        assertEquals(listOf(1, 1, 1), pictures.map { it.lines() })
    }
}
