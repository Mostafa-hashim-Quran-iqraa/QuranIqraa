package com.iqraa.quran.widgets

import android.graphics.Bitmap
import android.graphics.Canvas
import android.util.Size
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.iqraa.quran.R
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class HomeWidgetsTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val density = context.resources.displayMetrics.density

    private fun state(language: String) = WidgetState(
        language = language,
        ready = true,
        player = PlayerState(
            "1:2", "الفاتحة", "Al-Fatihah", "ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ",
            "محمد صديق المنشاوي", "Mohamed Siddiq El-Minshawi", playing = true,
        ),
        reading = ReadingState(296, 15, "الكهف", "Al-Kahf"),
        ayah = "94:6",
    )

    /** As a home screen shows it. */
    private fun shown(state: WidgetState, kind: WidgetKind, style: WidgetStyle, size: Size): View {
        lateinit var view: View
        instrumentation.runOnMainSync {
            val parent = FrameLayout(context)
            view = HomeWidgets.views(context, state, kind, style, size).apply(context, parent)
            val width = (size.width * density).toInt()
            val height = (size.height * density).toInt()
            view.measure(
                View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY),
            )
            view.layout(0, 0, width, height)
        }
        return view
    }

    private fun all(view: View): List<View> =
        if (view is ViewGroup) (0 until view.childCount).flatMap { all(view.getChildAt(it)) } else listOf(view)

    @Test
    fun nothingIsCutOrOutsideInAnySize() {
        val wrong = mutableListOf<String>()
        for (language in listOf("ar", "en")) for (kind in WidgetKind.entries) {
            for (size in if (kind == WidgetKind.READING) listOf(Size(146, 116), Size(200, 200)) else listOf(Size(226, 116), Size(320, 140), Size(400, 320))) {
                for (view in all(shown(state(language), kind, WidgetStyle.GREEN, size))) {
                    val name = "$language $kind $size ${runCatching { context.resources.getResourceEntryName(view.id) }.getOrNull()}"
                    if (view is TextView && (view.height < view.layout.height || view.layout.getEllipsisCount(0) > 0 && size.width >= 320)) wrong += "$name cut"
                    val parent = view.parent as View
                    if (view.top < 0 || view.bottom > parent.height || view.right > parent.width || view.left < 0) wrong += "$name outside"
                }
            }
        }
        assertEquals(emptyList<String>(), wrong)
    }

    @Test
    fun beforeTheMushafIsThereItAsksToOpenTheApp() {
        for (kind in WidgetKind.entries) {
            val view = shown(WidgetState(), kind, WidgetStyle.GREEN, Size(320, 140))
            assertEquals("افتح التطبيق الأول", view.findViewById<TextView>(R.id.widget_title).text.toString())
        }
    }

    @Test
    fun theAppsLanguageGivesTheDirection() {
        assertEquals(View.LAYOUT_DIRECTION_RTL, shown(state("ar"), WidgetKind.PLAYER, WidgetStyle.GREEN, Size(320, 140)).layoutDirection)
        val english = shown(state("en"), WidgetKind.PLAYER, WidgetStyle.GREEN, Size(320, 140))
        assertEquals(View.LAYOUT_DIRECTION_LTR, english.layoutDirection)
        assertTrue(english.findViewById<TextView>(R.id.widget_title).text.startsWith("Surah Al-Fatihah"))
    }

    /** To be looked at, beside docs/superpowers/specs/widgets/home.png. */
    @Test
    fun aSheetOfTheWidgets() {
        val gap = (12 * density).toInt()
        val wide = (320 * density).toInt() + gap
        val tall = (156 * density).toInt() + gap
        val sheet = Bitmap.createBitmap(wide * 3 + gap, tall * 4 + gap, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(sheet)
        canvas.drawColor(0xFF8AA58F.toInt())
        WidgetStyle.entries.forEachIndexed { column, style ->
            listOf("ar" to WidgetKind.PLAYER, "ar" to WidgetKind.AYAH, "ar" to WidgetKind.READING, "en" to WidgetKind.PLAYER)
                .forEachIndexed { row, (language, kind) ->
                    val size = if (kind == WidgetKind.READING) Size(160, 140) else Size(320, 150)
                    val view = shown(state(language), kind, style, size)
                    canvas.save()
                    canvas.translate((gap + column * wide).toFloat(), (gap + row * tall).toFloat())
                    instrumentation.runOnMainSync { view.draw(canvas) }
                    canvas.restore()
                }
        }
        File(context.getExternalFilesDir(null), "widgets.png").outputStream().use {
            sheet.compress(Bitmap.CompressFormat.PNG, 100, it)
        }
    }
}
