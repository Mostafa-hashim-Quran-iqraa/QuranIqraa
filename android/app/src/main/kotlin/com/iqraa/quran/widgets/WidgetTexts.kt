package com.iqraa.quran.widgets

import com.iqraa.quran.adhkar.DayPart

/** The words of the widgets and the lock screen, in the app's language and not the phone's. */
class WidgetTexts(language: String) {
    val arabic = language != "en"

    private fun of(ar: String, en: String) = if (arabic) ar else en

    fun name(ar: String, en: String) = if (arabic || en.isEmpty()) ar else en

    val openFirst get() = of("افتح التطبيق أولًا", "Open the app first")
    val continueReading get() = of("تابع القراءة", "Continue reading")
    val search get() = of("بحث", "Search")
    val play get() = of("تشغيل", "Play")
    val pause get() = of("إيقاف مؤقت", "Pause")
    val next get() = of("الآية التالية", "Next ayah")
    val previous get() = of("الآية السابقة", "Previous ayah")
    val listen get() = of("استمع إلى الآية", "Listen to the ayah")
    val another get() = of("آية أخرى", "Another ayah")

    fun surah(ar: String, en: String) = of("سورة $ar", "Surah ${name(ar, en)}")

    /** [ref] is "surah:ayah". */
    fun surahAyah(ar: String, en: String, ref: String) = "${surah(ar, en)} • ${ayah(ref)}"

    val adhkarChannel get() = of("التذكير بالأذكار", "Adhkar reminders")
    val adhkarHint get() = of("حان وقتها، اضغط لقراءتها", "It is time. Tap to read them")

    fun adhkar(part: DayPart) = when (part) {
        DayPart.MORNING -> of("أذكار الصباح", "Morning adhkar")
        DayPart.EVENING -> of("أذكار المساء", "Evening adhkar")
    }

    val lockChannel get() = of("آية على شاشة القفل", "Ayah on the lock screen")

    fun ayahPlace(ar: String, en: String, ref: String) = "${name(ar, en)} • ${ayah(ref)}"

    fun reading(at: ReadingState) =
        of("صفحة ${at.page} • الجزء ${at.juz}", "Page ${at.page} • Juz ${at.juz}")

    private fun ayah(ref: String) = ref.substringAfter(':').let { of("آية $it", "ayah $it") }
}
