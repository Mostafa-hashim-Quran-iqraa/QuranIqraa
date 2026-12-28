package com.iqraa.quran.widgets

import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetQueueTest {
    private val sent = mutableListOf<String>()
    private val answers = mutableListOf<() -> Unit>()
    private val queue = WidgetQueue { method, arguments, done ->
        sent += "$method ${arguments["kind"]}"
        answers += done
    }

    @Test
    fun whatIsPressedBeforeTheAppIsReadyWaits() {
        var done = 0
        queue.press(mapOf("kind" to "toggle")) { done++ }
        queue.open(mapOf("kind" to "search"))
        assertEquals(emptyList<String>(), sent)
        queue.ready()
        assertEquals(listOf("press toggle", "open search"), sent)
        assertEquals(0, done)
        answers.first()()
        assertEquals(1, done)
    }

    /** Play, pressed again while the app starts, is not a pause. */
    @Test
    fun onlyTheLastPressWaits() {
        var done = 0
        repeat(3) { queue.press(mapOf("kind" to "toggle")) { done++ } }
        assertEquals(2, done)
        queue.ready()
        assertEquals(listOf("press toggle"), sent)
    }

    @Test
    fun whenReadyItGoesAtOnceAndOnlyOnce() {
        queue.ready()
        queue.press(mapOf("kind" to "next")) {}
        queue.ready()
        assertEquals(listOf("press next"), sent)
    }

    @Test
    fun anotherEngineIsWaitedForAgain() {
        queue.ready()
        queue.restart()
        queue.press(mapOf("kind" to "next")) {}
        assertEquals(emptyList<String>(), sent)
    }
}
