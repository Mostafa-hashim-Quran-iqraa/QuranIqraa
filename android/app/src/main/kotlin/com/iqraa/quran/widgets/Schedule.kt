package com.iqraa.quran.widgets

import java.time.ZonedDateTime
import kotlin.random.Random

enum class Change { FIXED, DAILY, SIX_HOURS }

object Schedule {
    /** The midnight after [now], or the next of 0, 6, 12 and 18 o'clock. Null when the ayah is fixed. */
    fun next(now: ZonedDateTime, change: Change): Long? {
        val midnight = now.toLocalDate().atStartOfDay(now.zone)
        val next = when (change) {
            Change.FIXED -> return null
            Change.DAILY -> now.toLocalDate().plusDays(1).atStartOfDay(now.zone)
            Change.SIX_HOURS ->
                if (now.hour >= 18) now.toLocalDate().plusDays(1).atStartOfDay(now.zone)
                else midnight.withHour((now.hour / 6 + 1) * 6)
        }
        return next.toInstant().toEpochMilli()
    }
}

/** The state at [now]: another ayah when its time has come, however long ago that was. */
fun WidgetState.turned(now: ZonedDateTime, ayahs: Ayahs, random: Random): WidgetState {
    val next = Schedule.next(now, change)
    val due = nextAt != null && change != Change.FIXED && now.toInstant().toEpochMilli() >= nextAt
    if (ayahs.find(ayah) != null && !due) {
        // The clock was set back, or the change was made shorter.
        val at = if (nextAt == null || next == null || nextAt > next) next else nextAt
        return copy(nextAt = at)
    }
    val (ayah, shown) = ayahs.next(shown, random)
    return copy(ayah = ayah.ref, shown = shown, widgetAyah = null, nextAt = next)
}
