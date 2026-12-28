package com.iqraa.quran.widgets

import java.time.ZonedDateTime
import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test

class ScheduleTest {
    private fun at(text: String) = ZonedDateTime.parse("$text[Africa/Cairo]")
    private fun ms(text: String) = at(text).toInstant().toEpochMilli()

    private val now = at("2026-12-28T14:00:00+02:00")
    private val ayahs = Ayahs(listOf("1:2", "2:152", "94:6").map { AyahText(it, "", "", it) })
    private val state =
        WidgetState(change = Change.DAILY, ayah = "1:2", shown = listOf("1:2"), nextAt = ms("2026-12-29T00:00:00+02:00"))

    private fun WidgetState.at(time: ZonedDateTime) = turned(time, ayahs, Random(1))

    @Test
    fun dailyChangesAtTheNextMidnight() =
        assertEquals(ms("2026-12-29T00:00:00+02:00"), Schedule.next(now, Change.DAILY))

    @Test
    fun sixHoursChangesAtTheNextQuarter() {
        assertEquals(ms("2026-12-28T18:00:00+02:00"), Schedule.next(now, Change.SIX_HOURS))
        assertEquals(ms("2026-12-29T00:00:00+02:00"), Schedule.next(now.withHour(18), Change.SIX_HOURS))
    }

    /** Cairo's clocks go from 00:00 to 01:00 that night. */
    @Test
    fun aMidnightThatIsNotThereIsTheHourAfterIt() =
        assertEquals(ms("2026-04-24T01:00:00+03:00"), Schedule.next(at("2026-04-23T20:00:00+02:00"), Change.DAILY))

    @Test
    fun fixedHasNoNext() = assertNull(Schedule.next(now, Change.FIXED))

    @Test
    fun theFirstTimeGivesAnAyah() {
        val first = WidgetState().at(now)
        assertEquals(listOf(first.ayah), first.shown)
        assertEquals(ms("2026-12-29T00:00:00+02:00"), first.nextAt)
    }

    @Test
    fun nothingChangesBeforeTheTime() = assertEquals(state, state.at(now))

    @Test
    fun aPhoneThatWasOffForThreeDaysChangesOnce() {
        val turned = state.at(now.plusDays(3))
        assertEquals(2, turned.shown.size)
        assertNotEquals("1:2", turned.ayah)
        assertEquals(ms("2027-01-01T00:00:00+02:00"), turned.nextAt)
        assertEquals(turned, turned.at(now.plusDays(3)))
    }

    @Test
    fun aClockSetBackDoesNotHoldTheAyahForLong() {
        val turned = state.copy(nextAt = ms("2027-03-01T00:00:00+02:00")).at(now)
        assertEquals("1:2", turned.ayah)
        assertEquals(ms("2026-12-29T00:00:00+02:00"), turned.nextAt)
    }

    @Test
    fun aTurnEndsTheWidgetsOwnAyah() =
        assertNull(state.copy(widgetAyah = "94:6").at(now.plusDays(1)).widgetAyah)

    @Test
    fun fixedKeepsTheAyahAndTheWidgetsOwn() {
        val fixed = state.copy(change = Change.FIXED, widgetAyah = "94:6", nextAt = null)
        assertEquals(fixed, fixed.at(now.plusDays(30)))
    }

    @Test
    fun fromFixedToDailyWaitsForTheTime() {
        val turned = state.copy(nextAt = null).at(now)
        assertEquals("1:2", turned.ayah)
        assertEquals(ms("2026-12-29T00:00:00+02:00"), turned.nextAt)
    }

    @Test
    fun anAyahThatLeftTheListIsChanged() =
        assertNotEquals("9:999", state.copy(change = Change.FIXED, ayah = "9:999", nextAt = null).at(now).ayah)
}
