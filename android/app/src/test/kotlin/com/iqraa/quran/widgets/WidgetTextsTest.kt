package com.iqraa.quran.widgets

import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetTextsTest {
    private val ar = WidgetTexts("ar")
    private val en = WidgetTexts("en")

    @Test
    fun aPlaceIsNamedInTheAppsLanguage() {
        assertEquals("سورة الفاتحة • آية 2", ar.surahAyah("الفاتحة", "Al-Fatihah", "1:2"))
        assertEquals("Surah Al-Fatihah • ayah 2", en.surahAyah("الفاتحة", "Al-Fatihah", "1:2"))
        assertEquals("البقرة • آية 152", ar.ayahPlace("البقرة", "Al-Baqarah", "2:152"))
    }

    @Test
    fun theReadingIsNamed() {
        val reading = ReadingState(296, 15, "الكهف", "Al-Kahf")
        assertEquals("سورة الكهف", ar.surah(reading.ar, reading.en))
        assertEquals("صفحة 296 • الجزء 15", ar.reading(reading))
        assertEquals("Page 296 • Juz 15", en.reading(reading))
    }

    @Test
    fun aNameThatIsMissingInEnglishIsArabic() = assertEquals("الحصري", en.name("الحصري", ""))
}
