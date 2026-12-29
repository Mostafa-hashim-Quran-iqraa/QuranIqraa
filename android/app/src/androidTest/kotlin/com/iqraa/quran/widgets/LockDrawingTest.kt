package com.iqraa.quran.widgets

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.util.Size
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.io.File
import kotlin.math.abs
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Draws only. It sets nothing, so any phone will do. */
@RunWith(AndroidJUnit4::class)
class LockDrawingTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    private val left = Color.rgb(200, 0, 0)
    private val right = Color.rgb(0, 0, 200)

    /** Red on the left half, blue on the right. */
    private fun photo(width: Int, height: Int) = File(context.cacheDir, "halves.jpg").also { file ->
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(left)
        Canvas(bitmap).drawRect(width / 2f, 0f, width.toFloat(), height.toFloat(), Paint().apply { color = right })
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.JPEG, 95, it) }
    }

    private fun near(expected: Int, bitmap: Bitmap, x: Int) {
        val seen = bitmap.getPixel(x, bitmap.height / 2)
        assertTrue(abs(Color.red(expected) - Color.red(seen)) < 25 && abs(Color.blue(expected) - Color.blue(seen)) < 25)
    }

    @Test
    fun thePictureIsCutAsItWasLaidOut() {
        val size = Size(400, 800)
        val file = photo(3000, 2000)
        fun drawn(crop: LockCrop) = LockDrawing(context, "ar")
            .whole(LockPicture(LockSettings(background = LockSettings.PHOTO, crop = crop), file, null), size)!!
        drawn(LockCrop()).let { near(left, it, 150); near(right, it, 250) }
        drawn(LockCrop(x = 0.2f)).let { near(left, it, 10); near(left, it, 390) }
        drawn(LockCrop(zoom = 3f, x = 0.9f)).let { near(right, it, 10); near(right, it, 390) }
    }

    @Test
    fun everyPictureOfTheAppIsRead() {
        val names = context.assets.list("flutter_assets/assets/lock")!!.filter { it.endsWith(".webp") }
        assertTrue(LockSettings.FIRST + ".webp" in names)
        for (name in names) {
            val settings = LockSettings(background = name.removeSuffix(".webp"))
            assertNotNull(name, LockDrawing(context, "ar").whole(LockPicture(settings, null, null), Size(400, 800)))
        }
    }

    @Test
    fun aPictureThatIsNotThereIsNotDrawn() {
        val none = LockPicture(LockSettings(background = "none"), null, null)
        assertNull(LockDrawing(context, "ar").whole(none, Size(400, 800)))
    }
}
