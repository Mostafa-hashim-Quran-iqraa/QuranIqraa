package com.iqraa.quran.widgets

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class WidgetStateTest {
    @get:Rule
    val folder = TemporaryFolder()
    private val file get() = File(folder.root, "state.json")

    private val full = WidgetState(
        language = "en",
        ready = true,
        player = PlayerState("2:255", "البقرة", "Al-Baqarah", "text", "الحصري", "Al-Husary", playing = true, canPlay = false),
        reading = ReadingState(296, 15, "الكهف", "Al-Kahf"),
        styles = mapOf(WidgetKind.PLAYER to WidgetStyle.LIGHT, WidgetKind.READING to WidgetStyle.CLEAR),
        change = Change.SIX_HOURS,
        nextAt = 5,
        ayah = "94:6",
        widgetAyah = "1:2",
        shown = listOf("1:2", "94:6"),
    )

    @Test
    fun whatIsKeptIsReadAgain() {
        WidgetStore(folder.root).change { full }
        assertEquals(full, WidgetStore(folder.root).read())
    }

    @Test
    fun aBrokenFileGivesTheFirstState() {
        for (text in listOf("", "{", "[]", "null", "{\"player\":3,\"shown\":{},\"nextAt\":\"x\"}")) {
            file.writeText(text)
            assertEquals(WidgetState(), WidgetStore(folder.root).read())
        }
    }

    @Test
    fun anUnknownValueFallsBack() {
        file.writeText("""{"change":"weekly","language":"fr","styles":{"player":"red","clock":"green"}}""")
        val state = WidgetStore(folder.root).read()
        assertEquals(Change.DAILY, state.change)
        assertEquals("ar", state.language)
        assertEquals(WidgetStyle.GREEN, state.style(WidgetKind.PLAYER))
    }

    /** The numbers of another riwaya are other ayahs. */
    @Test
    fun aPlayerThatKeepsItsAyahOnlyStops() {
        val sent = org.json.JSONObject().put("ref", "2:255").put("text", "other").put("keeps", true)
        assertEquals(full.player!!.copy(playing = false), WidgetState.player(sent, full.player))
        assertEquals("other", WidgetState.player(sent, null)!!.text)
        assertEquals("other", WidgetState.player(sent.put("keeps", false), full.player)!!.text)
    }

    @Test
    fun aChangeThatFailsLeavesTheFile() {
        val store = WidgetStore(folder.root)
        store.change { full }
        runCatching { store.change { error("no") } }
        assertEquals(full, WidgetStore(folder.root).read())
        assertNull(folder.root.listFiles()!!.firstOrNull { it.name != "state.json" })
    }
}
