package com.iqraa.quran.widgets

import java.io.File
import org.json.JSONObject

enum class LockMethod { WALLPAPER, NOTIFICATION }

enum class LockBackground { PHOTO, GREEN, CREAM, NIGHT }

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

data class LockSettings(
    val method: LockMethod = LockMethod.WALLPAPER,
    val background: LockBackground = LockBackground.GREEN,
    val frame: LockFrame = LockFrame(0.1f, 0.46f, 0.8f, 0.2f),
    val size: AyahSize = AyahSize.MEDIUM,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("method", method.key)
        .put("background", background.key)
        .put("size", size.key)
        // As text: a Float is another number once it is a Double.
        .put("left", frame.left.toString())
        .put("top", frame.top.toString())
        .put("width", frame.width.toString())
        .put("height", frame.height.toString())

    companion object {
        fun read(json: JSONObject?): LockSettings {
            val first = LockSettings()
            if (json == null) return first
            fun part(name: String, or: Float) =
                json.optString(name).toFloatOrNull()?.takeIf { it.isFinite() } ?: or
            return LockSettings(
                method = json.key<LockMethod>("method") ?: first.method,
                background = json.key<LockBackground>("background") ?: first.background,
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
    /** It went off because the reader chose another wallpaper outside the app, or forbade the notifications. */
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
            on = json.optBoolean("on"),
            settings = LockSettings.read(json.optJSONObject("settings")),
            paperId = json.optInt("paperId"),
            ayah = json.text("ayah"),
            fixedOnly = json.optBoolean("fixedOnly"),
            changedOutside = json.optBoolean("changedOutside"),
        )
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

    /** The number it got; 0 when it was not set. */
    fun set(picture: LockPicture): Int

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

enum class StopResult { PHOTO_BACK, REMOVED, NOT_OURS, HIDDEN }

/** The ayah on the lock screen. It never writes over a wallpaper that is not its own, except when asked by the button. */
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
        if (settings.method == LockMethod.NOTIFICATION) return notify(settings, ayah)
        if (!paper.allowed()) return LockResult.NOT_ALLOWED
        val usesPhoto = settings.background == LockBackground.PHOTO
        val picture = if (!usesPhoto) null else listOf(draft, photo).firstOrNull { it.exists() } ?: return LockResult.FAILED
        if (!agreed && !ours()) return LockResult.NOT_OURS
        val id = put(LockPicture(settings, picture, ayah))
        if (id == 0) return LockResult.FAILED
        val fixedOnly = !paper.tells() || paper.id() != id
        if (usesPhoto && draft.exists()) {
            photo.delete()
            draft.renameTo(photo)
        }
        if (lock.settings.method == LockMethod.NOTIFICATION) notice.clear()
        keep(ayah, LockState(on = true, settings = settings, paperId = id, ayah = ayah.ref, fixedOnly = fixedOnly))
        return LockResult.DONE
    }

    /** The picture that is on the lock screen now, as if the reader picked it. */
    @Synchronized
    fun takeCurrent(): CurrentPhoto {
        val now = lock
        if (now.paperId != 0 && paper.id() == now.paperId) {
            if (now.settings.background != LockBackground.PHOTO || !photo.exists()) return CurrentPhoto.OURS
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
    private fun ours() = lock.settings.method == LockMethod.WALLPAPER && !lock.fixedOnly && check()

    /** 0 too when the phone's own service breaks, or there is no memory for the picture. */
    private fun put(picture: LockPicture): Int = try {
        paper.set(picture)
    } catch (_: RuntimeException) {
        0
    } catch (_: OutOfMemoryError) {
        0
    }

    private fun notify(settings: LockSettings, ayah: AyahText): LockResult {
        if (!notice.allowed()) return LockResult.NOT_ALLOWED
        if (lock.settings.method == LockMethod.WALLPAPER) stop()
        notice.show(ayah)
        // Our picture may still be there, and this is how it is known.
        keep(ayah, LockState(on = true, settings = settings, paperId = lock.paperId, ayah = ayah.ref))
        return LockResult.DONE
    }

    private fun keep(ayah: AyahText, lock: LockState) {
        store.change {
            it.copy(
                ayah = ayah.ref,
                shown = if (ayah.ref in it.shown) it.shown else it.shown + ayah.ref,
                lock = lock,
            )
        }
    }

    /** The schedule's. */
    @Synchronized
    fun turn(ayah: AyahText) {
        if (!check() || lock.fixedOnly) return
        if (lock.settings.method == LockMethod.NOTIFICATION) {
            notice.show(ayah)
            store.change { it.copy(lock = it.lock.copy(ayah = ayah.ref)) }
            return
        }
        val id = put(LockPicture(lock.settings, photo.takeIf { lock.settings.background == LockBackground.PHOTO }, ayah))
        if (id != 0) store.change { it.copy(lock = it.lock.copy(paperId = id, ayah = ayah.ref)) }
    }

    /** Brings it to the ayah of now. One that could not be set is tried again. */
    @Synchronized
    fun follow(ayahs: Ayahs) {
        if (!check()) return
        val now = ayahs.find(store.read().ayah) ?: return
        if (now.ref != lock.ayah) turn(now)
    }

    /** The phone restarted or the app was updated, and the system dropped the notification. */
    @Synchronized
    fun restarted(ayahs: Ayahs) {
        if (lock.settings.method != LockMethod.NOTIFICATION || !check()) return
        ayahs.find(lock.ayah)?.let(::turn)
    }

    /** The page reads it. When it opens, a photo that was picked and not applied is forgotten. */
    @Synchronized
    fun seen(opening: Boolean): Boolean {
        if (opening) draft.delete()
        check()
        return photo.exists()
    }

    /** The one the page shows. */
    fun shownPhoto(): File? = listOf(draft, photo).firstOrNull { it.exists() }

    /** False when it is off, and when it goes off now: the wallpaper there is not ours, or notifications are off. */
    @Synchronized
    fun check(): Boolean {
        val now = lock
        if (!now.on) return false
        val there = when (now.settings.method) {
            LockMethod.NOTIFICATION -> notice.allowed()
            LockMethod.WALLPAPER -> now.fixedOnly || paper.id() == now.paperId
        }
        if (there) return true
        store.change { it.copy(lock = it.lock.copy(on = false, changedOutside = true)) }
        return false
    }

    @Synchronized
    fun stop(): StopResult {
        val now = lock
        if (now.settings.method == LockMethod.NOTIFICATION) {
            notice.clear()
            store.change { it.copy(lock = it.lock.copy(on = false, changedOutside = false)) }
            return StopResult.HIDDEN
        }
        if (!check() || now.fixedOnly) {
            store.change { it.copy(lock = it.lock.copy(on = false)) }
            return StopResult.NOT_OURS
        }
        val back = now.settings.background == LockBackground.PHOTO && photo.exists() &&
            put(LockPicture(now.settings, photo, null)) != 0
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
