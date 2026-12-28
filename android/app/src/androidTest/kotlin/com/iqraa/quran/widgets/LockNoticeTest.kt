package com.iqraa.quran.widgets

import android.view.View
import android.widget.FrameLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The notification's views, without one that is posted. */
@RunWith(AndroidJUnit4::class)
class LockNoticeTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val density = context.resources.displayMetrics.density

    /** In dp, where the system gives it the width that a phone does. */
    private fun opened(ayah: AyahText): Float {
        val room = FrameLayout(context)
        val view = LockNotification(context).opened(ayah, "الأحزاب • آية 56").apply(context, room)
        view.measure(
            View.MeasureSpec.makeMeasureSpec((270 * density).toInt(), View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
        )
        return view.measuredHeight / density
    }

    @Test
    fun theOpenNotificationIsAsHighAsItsAyah() {
        val ayahs = Ayahs.of(context)
        val short = opened(ayahs.find("94:6")!!)
        val middle = opened(ayahs.find("33:56")!!)
        val tallest = ayahs.all.maxOf(::opened)
        val said = "short $short, middle $middle, tallest $tallest"
        assertTrue(said, short in 40f..70f)
        assertTrue(said, middle in 60f..110f)
        assertTrue(said, tallest <= 160f)
    }
}
