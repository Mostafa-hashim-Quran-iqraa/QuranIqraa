package com.iqraa.quran.adhkar

import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Test

class AdhkarTimesTest {
    private val cairo = ZoneId.of("Africa/Cairo")
    private fun at(day: Int, hour: Int, minute: Int = 0, month: Int = 1) =
        ZonedDateTime.of(2027, month, day, hour, minute, 0, 0, cairo)

    private fun next(now: ZonedDateTime, minutes: Int, last: ZonedDateTime) =
        AdhkarTimes.next(now, minutes, last.toInstant().toEpochMilli())

    private val half = 5 * 60 + 30

    @Test
    fun todayWhenItIsToCome() = assertEquals(at(2, 5, 30), next(at(2, 4), half, at(1, 5, 30)))

    @Test
    fun tomorrowWhenItWasShown() = assertEquals(at(3, 5, 30), next(at(2, 5, 31), half, at(2, 5, 30)))

    /** It was chosen after its time today. */
    @Test
    fun aNewOneDoesNotComeAtOnce() = assertEquals(at(3, 5, 30), next(at(2, 6), half, at(2, 6)))

    @Test
    fun oneMissedWithThePhoneOffComesLate() =
        assertEquals(at(2, 5, 30), next(at(2, 7), half, at(1, 5, 30)))

    @Test
    fun oneMissedLongAgoDoesNotCome() =
        assertEquals(at(3, 5, 30), next(at(2, 9), half, at(1, 5, 30)))

    /** The evening's, missed before midnight. */
    @Test
    fun oneMissedYesterdayEvening() =
        assertEquals(at(1, 23, 30), next(at(2, 0, 30), 23 * 60 + 30, at(1, 0)))

    @Test
    fun aClockThatWasSetBackDoesNotSilenceIt() =
        assertEquals(at(2, 5, 30), next(at(2, 4), half, at(20, 5, 30)))

    /** The system may bring it some minutes before its time. */
    @Test
    fun oneThatCameEarlyDoesNotComeAgainToday() =
        assertEquals(at(3, 5, 30), next(at(2, 5, 21), half, at(2, 5, 30)))

    @Test
    fun theSecondAlarmOfOneShowsNothing() {
        fun due(now: ZonedDateTime, time: ZonedDateTime, last: ZonedDateTime) = AdhkarTimes.isDue(
            now.toInstant().toEpochMilli(), time.toInstant().toEpochMilli(), last.toInstant().toEpochMilli(),
        )
        assertEquals(true, due(at(2, 5, 21), at(2, 5, 30), at(1, 5, 30)))
        assertEquals(false, due(at(2, 5, 21), at(2, 5, 30), at(2, 5, 30)))
        assertEquals(false, due(at(2, 5, 31), at(2, 5, 30), at(2, 5, 30)))
        // Kept before the clock was set back.
        assertEquals(true, due(at(2, 5, 21), at(2, 5, 30), at(20, 5, 30)))
    }

    /** It waits for the end of the time it is given, so that is the time the reader chose. */
    @Test
    fun theAlarmIsGivenTheMinutesBefore() {
        val (now, time) = listOf(at(2, 4), at(2, 5, 30)).map { it.toInstant().toEpochMilli() }
        assertEquals(at(2, 5, 20).toInstant().toEpochMilli(), AdhkarTimes.alarm(now, time))
        assertEquals(time - 60_000, AdhkarTimes.alarm(time - 60_000, time))
    }

    /** The system gives this one three quarters of the time until it, and an hour at most. */
    @Test
    fun theAlarmOfASleepingPhoneEndsAtTheTimeToo() {
        val time = at(2, 5, 30).toInstant().toEpochMilli()
        for (before in listOf(1L, 13L, 40L, 105L, 24 * 60L)) {
            val now = time - before * 60_000
            val from = AdhkarTimes.sleepingAlarm(now, time)
            val end = from + minOf((from - now) * 3 / 4, 3_600_000L)
            assertEquals("$before", 0.0, (end - time) / 1000.0, 1.0)
        }
        assertEquals(time + 5, AdhkarTimes.sleepingAlarm(time + 5, time))
    }

    @Test
    fun oneThatComesMuchTooEarlyWaits() {
        val time = at(2, 5, 30).toInstant().toEpochMilli()
        assertEquals(true, AdhkarTimes.isEarly(time - 11 * 60_000, time))
        assertEquals(false, AdhkarTimes.isEarly(time - 9 * 60_000, time))
        assertEquals(false, AdhkarTimes.isEarly(time + 9 * 60_000, time))
    }

    @Test
    fun theHourOfTheClockStaysWhenSummerTimeComes() {
        val after = next(at(29, 6, month = 4), half, at(29, 5, 30, month = 4))
        assertEquals(at(30, 5, 30, month = 4), after)
    }

    @Test
    fun thePartOfTheDay() {
        assertEquals(
            listOf(DayPart.EVENING, DayPart.MORNING, DayPart.MORNING, DayPart.EVENING),
            listOf(2, 3, 13, 14).map { DayPart.at(it) },
        )
    }
}
