package com.iqraa.quran.adhkar

import java.time.Duration
import java.time.ZonedDateTime

enum class DayPart {
    MORNING, EVENING;

    val key get() = name.lowercase(java.util.Locale.ROOT)

    companion object {
        /** `adhkar.dart` has the same hours. */
        fun at(hour: Int): DayPart = if (hour in 3..13) MORNING else EVENING

        fun of(key: String?): DayPart? = entries.find { it.key == key }
    }
}

object AdhkarTimes {
    /** A reminder that comes later than this is of no use. */
    private val LATE = Duration.ofHours(2)

    /** The system's shortest for an alarm that is not exact. It often comes at the end of it. */
    const val WINDOW = 10 * 60 * 1000L

    private const val HOUR = 60 * 60 * 1000L

    /** When the alarm for [time] may begin to come. */
    fun alarm(now: Long, time: Long): Long = maxOf(now, time - WINDOW)

    /**
     * The same for the alarm that comes while the phone sleeps. The system takes three quarters of the time until it
     * for bringing it, and an hour at most.
     */
    fun sleepingAlarm(now: Long, time: Long): Long = maxOf(now, time - HOUR, now + (time - now) * 4 / 7)

    /** Nobody asked for it so long before its [time]: it is set again. */
    fun isEarly(now: Long, time: Long): Boolean = now < time - WINDOW

    /** False when the one of [time] was shown already, by another alarm. */
    fun isDue(now: Long, time: Long, last: Long): Boolean = time > last || setBack(now, last)

    /** [last] is further ahead than an alarm that came early: the clock was set back since, and it says nothing. */
    private fun setBack(now: Long, last: Long) = last > now + WINDOW

    /**
     * When to remind next at [minutes] after midnight. It is over already when the phone was off at the time and there
     * is still use in it. [last] is when it was shown, or chosen, whichever was later.
     */
    fun next(now: ZonedDateTime, minutes: Int, last: Long): ZonedDateTime {
        val seen = if (setBack(now.toInstant().toEpochMilli(), last)) 0 else last
        val today = now.toLocalDate()
        return (-1L..1L).asSequence()
            .map { today.plusDays(it).atTime(minutes / 60, minutes % 60).atZone(now.zone) }
            .first { it.isAfter(now.minus(LATE)) && it.toInstant().toEpochMilli() > seen }
    }
}
