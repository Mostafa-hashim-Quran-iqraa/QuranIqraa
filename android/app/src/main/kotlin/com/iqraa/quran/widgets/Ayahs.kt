package com.iqraa.quran.widgets

import android.content.Context
import kotlin.random.Random
import org.json.JSONArray

class AyahText(val ref: String, val ar: String, val en: String, val text: String)

/** The ayahs that come by themselves. `tool/ayahs/make.py` makes the list. */
class Ayahs(val all: List<AyahText>) {
    private val byRef = all.associateBy { it.ref }

    fun find(ref: String?): AyahText? = byRef[ref]

    /** One that is not in [shown], and [shown] with it. When all were shown it starts again, not with the last one. */
    fun next(shown: List<String>, random: Random): Pair<AyahText, List<String>> {
        val known = shown.filter { it in byRef }
        val left = all.filter { it.ref !in known }
        if (left.isNotEmpty()) {
            val ayah = left.random(random)
            return ayah to known + ayah.ref
        }
        val ayah = all.filter { it.ref != known.last() }.ifEmpty { all }.random(random)
        return ayah to listOf(ayah.ref)
    }

    companion object {
        private var loaded: Ayahs? = null

        fun of(context: Context): Ayahs = loaded
            ?: read(context.assets.open("ayahs.json").bufferedReader().use { it.readText() }).also { loaded = it }

        fun read(json: String): Ayahs {
            val list = JSONArray(json)
            return Ayahs(
                List(list.length()) {
                    val a = list.getJSONObject(it)
                    AyahText(a.getString("ref"), a.getString("ar"), a.getString("en"), a.getString("text"))
                },
            )
        }
    }
}
