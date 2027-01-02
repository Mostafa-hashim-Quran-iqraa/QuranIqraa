package com.iqraa.quran.widgets

import java.io.File
import kotlin.math.max
import org.json.JSONObject

/** [part] of the screen's width. */
enum class AyahSize(val part: Float) { SMALL(0.054f), MEDIUM(0.068f), LARGE(0.083f), LARGEST(0.102f) }

/** Where the ayah stands, in parts of the screen. */
data class LockFrame(val left: Float, val top: Float, val width: Float, val height: Float) {
    fun inside(): LockFrame {
        val w = width.coerceIn(0.5f, 0.96f)
        val h = height.coerceIn(0.14f, 0.96f)
        return LockFrame(left.coerceIn(0.02f, 0.98f - w), top.coerceIn(0.02f, 0.98f - h), w, h)
    }
}

/**
 * How the picture lies on the screen: it covers all of it, [zoom] times as large as it must be, and the point at [x]
 * and [y] of the picture, in parts of it, is in the middle.
 */
data class LockCrop(val zoom: Float = 1f, val x: Float = 0.5f, val y: Float = 0.5f) {
    /** Where the picture's corner goes, and how much it grows. */
    data class Place(val scale: Float, val left: Float, val top: Float)

    /** The app's preview reckons it the same way: `LockCrop` in phone_widgets.dart. */
    fun place(width: Int, height: Int, screenWidth: Int, screenHeight: Int): Place {
        val scale = max(screenWidth.toFloat() / width, screenHeight.toFloat() / height) * zoom.coerceIn(1f, MOST)
        fun start(middle: Float, side: Int, screen: Int): Float {
            val whole = side * scale
            val half = (screen / 2f / whole).coerceAtMost(0.5f)
            return screen / 2f - middle.coerceIn(half, 1 - half) * whole
        }
        return Place(scale, start(x, width, screenWidth), start(y, height, screenHeight))
    }

    companion object {
        const val MOST = 5f
    }
}

data class LockSettings(
    /** [PHOTO], or the name of one of the app's own pictures, in assets/lock. */
    val background: String = FIRST,
    val crop: LockCrop = LockCrop(),
    val frame: LockFrame = LockFrame(0.1f, 0.46f, 0.8f, 0.2f),
    val size: AyahSize = AyahSize.MEDIUM,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("background", background)
        .put("size", size.key)
        // As text: a Float is another number once it is a Double.
        .put("left", frame.left.toString())
        .put("top", frame.top.toString())
        .put("width", frame.width.toString())
        .put("height", frame.height.toString())
        .put("zoom", crop.zoom.toString())
        .put("x", crop.x.toString())
        .put("y", crop.y.toString())

    companion object {
        /** The reader's own. */
        const val PHOTO = "photo"

        const val FIRST = "madinah-sunset"

        /** The plain ones of 1.4. */
        private val GONE = setOf("green", "cream", "night")

        fun read(json: JSONObject?): LockSettings {
            val first = LockSettings()
            if (json == null) return first
            fun part(name: String, or: Float) =
                json.optString(name).toFloatOrNull()?.takeIf { it.isFinite() } ?: or
            return LockSettings(
                background = json.text("background")?.takeIf { it !in GONE } ?: first.background,
                crop = LockCrop(part("zoom", 1f), part("x", 0.5f), part("y", 0.5f)),
                size = json.key<AyahSize>("size") ?: first.size,
                frame = LockFrame(
                    part("left", first.frame.left),
                    part("top", first.frame.top),
                    part("width", first.frame.width),
                    part("height", first.frame.height),
                ).inside(),
            )
        }
    }
}

/** The ayah on the lock screen's wallpaper. */
data class LockState(
    val on: Boolean = false,
    /** What is on the lock screen, or was last. */
    val settings: LockSettings = LockSettings(),
    /** The system's number for our wallpaper. Another number is another's wallpaper. */
    val paperId: Int = 0,
    /** The ayah that is drawn on it. */
    val ayah: String? = null,
    /** This phone does not tell the number, so the wallpaper is set once and never again by itself. */
    val fixedOnly: Boolean = false,
    /** It went off because the reader chose another wallpaper outside the app. */
    val changedOutside: Boolean = false,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("on", on)
        .put("settings", settings.toJson())
        .put("paperId", paperId)
        .put("ayah", ayah)
        .put("fixedOnly", fixedOnly)
        .put("changedOutside", changedOutside)

    companion object {
        fun read(json: JSONObject?): LockState = if (json == null) LockState() else LockState(
            on = json.optBoolean("on") && !json.inNotice(),
            settings = LockSettings.read(json.optJSONObject("settings")),
            paperId = json.optInt("paperId"),
            ayah = json.text("ayah"),
            fixedOnly = json.optBoolean("fixedOnly"),
            changedOutside = json.optBoolean("changedOutside") && !json.inNotice(),
        )

        /** Until 1.4.1 it was in one of the two only, and this said in which. */
        fun JSONObject.inNotice() = optJSONObject("settings")?.text("method") == "notification"
    }
}

/** The ayah in the silent notification, whatever the wallpaper is. */
data class NoticeState(
    val on: Boolean = false,
    /** The ayah that was shown last. */
    val ayah: String? = null,
    /** It went off because the reader forbade the notifications. */
    val forbidden: Boolean = false,
) {
    fun toJson(): JSONObject = JSONObject().put("on", on).put("ayah", ayah).put("forbidden", forbidden)

    companion object {
        /** [lock] is what 1.4.1 kept, when there is no [json] yet. */
        fun read(json: JSONObject?, lock: JSONObject?): NoticeState = when {
            json != null -> NoticeState(json.optBoolean("on"), json.text("ayah"), json.optBoolean("forbidden"))
            lock != null && with(LockState) { lock.inNotice() } ->
                NoticeState(lock.optBoolean("on"), lock.text("ayah"), lock.optBoolean("changedOutside"))
            else -> NoticeState()
        }
    }
}

/** What is drawn. Without an [ayah] it is the reader's own [photo] again. */
data class LockPicture(val settings: LockSettings, val photo: File?, val ayah: AyahText?)

/** The phone's lock wallpaper, or a test's. */
interface LockPaper {
    /** False where the phone's owner, such as a company, forbids it. */
    fun allowed(): Boolean = true

    /**
     * Whether its number is known to change with every change of the picture. Some makers' own themes and lock
     * screens may leave it as it was, and then we would write over the reader's picture.
     */
    fun tells(): Boolean

    /** The number of the wallpaper that is there now. */
    fun id(): Int

    /** Writes the picture that is there to [to]. False when there is none to read, such as a moving one. */
    fun read(to: File): Boolean

    /**
     * The number it got; 0 when it was not set. [started] hears it before the picture is written: that takes seconds,
     * and the phone may freeze or end the app half way.
     */
    fun set(picture: LockPicture, started: (Int) -> Unit): Int

    fun clear()
}

/** The notification, or a test's. */
interface LockNotice {
    fun allowed(): Boolean

    fun show(ayah: AyahText)

    fun clear()
}

/** NOT_OURS: the wallpaper there is not ours, and the reader has to agree that it goes. */
enum class LockResult { DONE, NOT_ALLOWED, NOT_OURS, FAILED }

/** OURS: there is an ayah on it already. */
enum class CurrentPhoto { PICKED, OURS, FAILED }

enum class StopResult { PHOTO_BACK, REMOVED, NOT_OURS }

/**
 * The ayah on the lock screen: on its wallpaper, in a silent notification, or in both. It never writes over a
 * wallpaper that is not its own, except when asked by the button.
 */
class LockScreen(
    private val store: WidgetStore,
    private val paper: LockPaper,
    private val notice: LockNotice,
    folder: File,
) {
    private val photo = File(folder, "photo.jpg")

    /** Picked, and not on the lock screen yet. */
    val draft = File(folder, "photo-draft.jpg")

    private val lock get() = store.read().lock

    /** The page's button. */
    @Synchronized
    fun apply(settings: LockSettings, ayah: AyahText, agreed: Boolean): LockResult {
        if (!paper.allowed()) return LockResult.NOT_ALLOWED
        val usesPhoto = settings.background == LockSettings.PHOTO
        val picture = if (!usesPhoto) null else listOf(draft, photo).firstOrNull { it.exists() } ?: return LockResult.FAILED
        if (!agreed && !ours()) return LockResult.NOT_OURS
        val id = put(LockPicture(settings, picture, ayah)) { started ->
            if (usesPhoto && draft.exists()) {
                photo.delete()
                draft.renameTo(photo)
            }
            store.change {
                val half = LockState(on = true, settings = settings, paperId = started, fixedOnly = !paper.tells())
                it.copy(ayah = ayah.ref, lock = half)
            }
        }
        if (id == 0) return LockResult.FAILED
        val fixedOnly = !paper.tells() || paper.id() != id
        keep(ayah) {
            it.copy(lock = LockState(on = true, settings = settings, paperId = id, ayah = ayah.ref, fixedOnly = fixedOnly))
        }
        // One ayah in both.
        if (checkNotice()) tell(ayah)
        return LockResult.DONE
    }

    /** The picture that is on the lock screen now, as if the reader picked it. */
    @Synchronized
    fun takeCurrent(): CurrentPhoto {
        val now = lock
        if (now.paperId != 0 && paper.id() == now.paperId) {
            if (now.settings.background != LockSettings.PHOTO || !photo.exists()) return CurrentPhoto.OURS
            draft.delete()
            return CurrentPhoto.PICKED
        }
        val read = try {
            paper.read(draft)
        } catch (_: RuntimeException) {
            false
        } catch (_: OutOfMemoryError) {
            false
        }
        return if (read) CurrentPhoto.PICKED else CurrentPhoto.FAILED
    }

    /** The wallpaper there is surely the one that we set. */
    private fun ours() = !lock.fixedOnly && check()

    /** 0 too when the phone's own service breaks, or there is no memory for the picture. */
    private fun put(picture: LockPicture, started: (Int) -> Unit): Int = try {
        paper.set(picture, started)
    } catch (_: RuntimeException) {
        0
    } catch (_: OutOfMemoryError) {
        0
    }

    /** The notification's switch. */
    @Synchronized
    fun notify(ayah: AyahText): LockResult {
        if (!notice.allowed()) return LockResult.NOT_ALLOWED
        notice.show(ayah)
        keep(ayah) { it.copy(notice = NoticeState(on = true, ayah = ayah.ref)) }
        return LockResult.DONE
    }

    @Synchronized
    fun hide() {
        notice.clear()
        store.change { it.copy(notice = NoticeState(ayah = it.notice.ayah)) }
    }

    private fun tell(ayah: AyahText) {
        notice.show(ayah)
        store.change { it.copy(notice = it.notice.copy(ayah = ayah.ref)) }
    }

    private fun keep(ayah: AyahText, edit: (WidgetState) -> WidgetState) {
        store.change {
            edit(it).copy(
                ayah = ayah.ref,
                shown = if (ayah.ref in it.shown) it.shown else it.shown + ayah.ref,
            )
        }
    }

    /** The schedule's. */
    @Synchronized
    fun turn(ayah: AyahText) {
        // The notification first: the wallpaper takes a second, and may fail.
        if (checkNotice() && store.read().notice.ayah != ayah.ref) tell(ayah)
        if (!check() || lock.fixedOnly || lock.ayah == ayah.ref) return
        val picture = LockPicture(lock.settings, photo.takeIf { lock.settings.background == LockSettings.PHOTO }, ayah)
        // Without an ayah until it is whole, so one that is cut off is ours, and is set again.
        val id = put(picture) { started -> store.change { it.copy(lock = it.lock.copy(paperId = started, ayah = null)) } }
        if (id != 0) store.change { it.copy(lock = it.lock.copy(paperId = id, ayah = ayah.ref)) }
    }

    /** Brings it to the ayah of now. One that could not be set is tried again. */
    @Synchronized
    fun follow(ayahs: Ayahs) {
        ayahs.find(store.read().ayah)?.let(::turn)
    }

    /** The phone restarted or the app was updated, and the system dropped the notification. */
    @Synchronized
    fun restarted(ayahs: Ayahs) {
        if (checkNotice()) ayahs.find(store.read().notice.ayah)?.let(::tell)
    }

    /** The page reads it. When it opens, a photo that was picked and not applied is forgotten. */
    @Synchronized
    fun seen(opening: Boolean): Boolean {
        if (opening) draft.delete()
        check()
        checkNotice()
        return photo.exists()
    }

    /** The one the page shows. */
    fun shownPhoto(): File? = listOf(draft, photo).firstOrNull { it.exists() }

    /** False when the wallpaper's is off, and when it goes off now: the one there is not ours. */
    @Synchronized
    fun check(): Boolean {
        val now = lock
        if (!now.on) return false
        if (now.fixedOnly || paper.id() == now.paperId) return true
        store.change { it.copy(lock = it.lock.copy(on = false, changedOutside = true)) }
        return false
    }

    /** The same for the notification: it goes off when the reader forbade it. */
    private fun checkNotice(): Boolean {
        val now = store.read().notice
        if (!now.on) return false
        if (notice.allowed()) return true
        store.change { it.copy(notice = it.notice.copy(on = false, forbidden = true)) }
        return false
    }

    /** The wallpaper's only. */
    @Synchronized
    fun stop(): StopResult {
        val now = lock
        if (!check() || now.fixedOnly) {
            store.change { it.copy(lock = it.lock.copy(on = false)) }
            return StopResult.NOT_OURS
        }
        val back = now.settings.background == LockSettings.PHOTO && photo.exists() &&
            put(LockPicture(now.settings, photo, null)) { store.change { it.copy(lock = it.lock.copy(on = false)) } } != 0
        if (!back) paper.clear()
        store.change { it.copy(lock = it.lock.copy(on = false, changedOutside = false)) }
        return if (back) StopResult.PHOTO_BACK else StopResult.REMOVED
    }

    @Synchronized
    fun removePhoto() {
        draft.delete()
        photo.delete()
    }
}
