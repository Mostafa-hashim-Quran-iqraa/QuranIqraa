package com.iqraa.quran.widgets

import android.content.Context
import java.io.File
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

enum class WidgetKind { PLAYER, AYAH, READING }

enum class WidgetStyle { GREEN, LIGHT, CLEAR }

/** The recitation as the app told it last. */
data class PlayerState(
    val ref: String,
    val ar: String,
    val en: String,
    val text: String,
    val reciterAr: String,
    val reciterEn: String,
    val playing: Boolean = false,
    val canPlay: Boolean = true,
)

/** Where the reader stopped. */
data class ReadingState(val page: Int, val juz: Int, val ar: String, val en: String)

/** All that the widgets and the lock screen know while the app is closed. */
data class WidgetState(
    val language: String = "ar",
    /** The Mushaf was opened once, so its files are on the phone. */
    val ready: Boolean = false,
    val player: PlayerState? = null,
    val reading: ReadingState? = null,
    val styles: Map<WidgetKind, WidgetStyle> = emptyMap(),
    val change: Change = Change.DAILY,
    val nextAt: Long? = null,
    val ayah: String? = null,
    /** After "another ayah" in the widget, until the next change. */
    val widgetAyah: String? = null,
    /** Since the list began again, the newest last. */
    val shown: List<String> = emptyList(),
    val lock: LockState = LockState(),
    val notice: NoticeState = NoticeState(),
) {
    /** The ayah of now is not on the lock screen yet, or was cut off half way. */
    val lockBehind: Boolean
        get() = (lock.on && !lock.fixedOnly && lock.ayah != ayah) || (notice.on && notice.ayah != ayah)

    fun style(kind: WidgetKind): WidgetStyle = styles[kind] ?: WidgetStyle.GREEN

    fun toJson(): JSONObject = JSONObject()
        .put("language", language)
        .put("ready", ready)
        .put("player", player?.let {
            JSONObject()
                .put("ref", it.ref).put("ar", it.ar).put("en", it.en).put("text", it.text)
                .put("reciterAr", it.reciterAr).put("reciterEn", it.reciterEn)
                .put("playing", it.playing).put("canPlay", it.canPlay)
        })
        .put("reading", reading?.let {
            JSONObject().put("page", it.page).put("juz", it.juz).put("ar", it.ar).put("en", it.en)
        })
        .put("styles", JSONObject().also { for ((kind, style) in styles) it.put(kind.key, style.key) })
        .put("change", change.key)
        .put("nextAt", nextAt)
        .put("ayah", ayah)
        .put("widgetAyah", widgetAyah)
        .put("shown", JSONArray(shown))
        .put("lock", lock.toJson())
        .put("notice", notice.toJson())

    companion object {
        /** What cannot be read is as it was in the beginning. */
        fun read(json: JSONObject): WidgetState = WidgetState(
            language = if (json.text("language") == "en") "en" else "ar",
            ready = json.optBoolean("ready"),
            player = json.optJSONObject("player")?.let(::readPlayer),
            reading = json.optJSONObject("reading")?.let(::readReading),
            styles = json.optJSONObject("styles")?.let { styles ->
                WidgetKind.entries.mapNotNull { kind ->
                    styles.key<WidgetStyle>(kind.key)?.let { kind to it }
                }.toMap()
            } ?: emptyMap(),
            change = json.key<Change>("change") ?: Change.DAILY,
            nextAt = json.optLong("nextAt").takeIf { it > 0 },
            ayah = json.text("ayah"),
            widgetAyah = json.text("widgetAyah"),
            shown = json.optJSONArray("shown")?.let { list ->
                List(list.length()) { list.optString(it) }
            } ?: emptyList(),
            lock = LockState.read(json.optJSONObject("lock")),
            notice = NoticeState.read(json.optJSONObject("notice"), json.optJSONObject("lock")),
        )

        /** What the app sends, over [before]. In a riwaya numbered otherwise the ayah that was recited stays. */
        fun player(sent: JSONObject?, before: PlayerState?): PlayerState? = when {
            sent == null -> before
            sent.optBoolean("keeps") && before != null -> before.copy(
                playing = sent.optBoolean("playing"),
                canPlay = sent.optBoolean("canPlay"),
            )
            else -> readPlayer(sent) ?: before
        }

        fun readPlayer(json: JSONObject): PlayerState? = PlayerState(
            ref = json.text("ref") ?: return null,
            ar = json.optString("ar"),
            en = json.optString("en"),
            text = json.optString("text"),
            reciterAr = json.optString("reciterAr"),
            reciterEn = json.optString("reciterEn"),
            playing = json.optBoolean("playing"),
            canPlay = json.optBoolean("canPlay"),
        )

        fun readReading(json: JSONObject): ReadingState? = ReadingState(
            page = json.optInt("page").takeIf { it > 0 } ?: return null,
            juz = json.optInt("juz"),
            ar = json.optString("ar"),
            en = json.optString("en"),
        )
    }
}

/** As the enums are written, here and in the app: SIX_HOURS is "sixHours". */
val Enum<*>.key: String
    get() = name.lowercase().replace(Regex("_(.)")) { it.groupValues[1].uppercase() }

inline fun <reified T : Enum<T>> keyed(key: String?): T? = enumValues<T>().firstOrNull { it.key == key }

inline fun <reified T : Enum<T>> JSONObject.key(name: String): T? = keyed<T>(text(name))

fun JSONObject.text(name: String): String? = opt(name) as? String

/** Keeps the state in a file. The widgets, the job and the app work in one process, and share one store. */
class WidgetStore(private val folder: File) {
    private val file = File(folder, "state.json")

    @Synchronized
    fun read(): WidgetState = try {
        if (file.exists()) WidgetState.read(JSONObject(file.readText())) else WidgetState()
    } catch (_: JSONException) {
        WidgetState()
    }

    @Synchronized
    fun change(edit: (WidgetState) -> WidgetState): WidgetState {
        val before = read()
        val after = edit(before)
        if (after == before && file.exists()) return after
        folder.mkdirs()
        // Written aside first: a phone that goes off half way keeps the old one.
        val fresh = File(folder, "state.json.new")
        fresh.writeText(after.toJson().toString())
        if (!fresh.renameTo(file)) {
            file.delete()
            fresh.renameTo(file)
        }
        return after
    }

    companion object {
        private var store: WidgetStore? = null

        /** Not in Google's backup: another phone has its own widgets, and no photo. */
        @Synchronized
        fun of(context: Context): WidgetStore = store
            ?: WidgetStore(File(context.applicationContext.noBackupFilesDir, "widgets")).also { store = it }
    }
}
