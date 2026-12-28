package com.iqraa.quran.widgets

import java.io.File
import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AyahsTest {
    private val three = Ayahs(listOf("1:2", "2:152", "94:6").map { AyahText(it, "", "", it) })

    @Test
    fun everyAyahComesOnceBeforeAnyComesAgain() {
        var shown = emptyList<String>()
        val given = List(3) {
            val (ayah, next) = three.next(shown, Random(it))
            shown = next
            ayah.ref
        }
        assertEquals(setOf("1:2", "2:152", "94:6"), given.toSet())
    }

    @Test
    fun afterTheLastOneTheNextIsNotTheSame() {
        for (seed in 0 until 200) {
            val (ayah, shown) = three.next(listOf("1:2", "2:152", "94:6"), Random(seed))
            assertNotEquals("94:6", ayah.ref)
            assertEquals(listOf(ayah.ref), shown)
        }
    }

    @Test
    fun aRefThatLeftTheListIsPassedOver() {
        val (ayah, shown) = three.next(listOf("9:999", "1:2", "2:152"), Random(1))
        assertEquals("94:6", ayah.ref)
        assertEquals(listOf("1:2", "2:152", "94:6"), shown)
    }

    @Test
    fun theOnlyAyahComesAgain() {
        val one = Ayahs(three.all.take(1))
        assertEquals("1:2", one.next(listOf("1:2"), Random(1)).first.ref)
    }

    @Test
    fun findsByRef() {
        assertEquals("94:6", three.find("94:6")?.ref)
        assertNull(three.find("94:7"))
        assertNull(three.find(null))
    }

    @Test
    fun theAppsOwnListIsRead() {
        val ayahs = Ayahs.read(File("src/main/assets/ayahs.json").readText())
        assertTrue(ayahs.all.size in 90..110)
        assertEquals("الشرح", ayahs.find("94:6")?.ar)
        assertTrue(ayahs.all.all { it.text.isNotBlank() && it.en.isNotBlank() })
    }
}
