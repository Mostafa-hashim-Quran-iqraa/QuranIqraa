package com.iqraa.quran.widgets

import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Typeface
import android.hardware.display.DisplayManager
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.DisplayMetrics
import android.util.Size
import android.view.Display
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import kotlin.math.max
import kotlin.math.min

/** The phone's own lock wallpaper. */
class LockWallpaper(private val context: Context) : LockPaper {
    private val manager = WallpaperManager.getInstance(context)

    override fun allowed() = manager.isWallpaperSupported && manager.isSetWallpaperAllowed

    override fun tells() = tells(Build.MANUFACTURER)

    override fun id(): Int = manager.getWallpaperId(WallpaperManager.FLAG_LOCK)

    /** The home screen's, when the lock screen has none of its own. */
    override fun read(to: File): Boolean {
        val there = manager.getWallpaperFile(WallpaperManager.FLAG_LOCK)
            ?: manager.getWallpaperFile(WallpaperManager.FLAG_SYSTEM)
            ?: return false
        val whole = File(context.cacheDir, "lock-current")
        return try {
            ParcelFileDescriptor.AutoCloseInputStream(there).use { from -> whole.outputStream().use { from.copyTo(it) } }
            PhotoPick.keep(context, Uri.fromFile(whole), to)
        } catch (_: IOException) {
            false
        } finally {
            whole.delete()
        }
    }

    override fun set(picture: LockPicture, started: (Int) -> Unit): Int {
        val language = WidgetStore.of(context).read().language
        val drawn = LockDrawing(context, language).whole(picture, screen(context)) ?: return 0
        val whole = ByteArrayOutputStream()
        drawn.compress(Bitmap.CompressFormat.PNG, 100, whole)
        drawn.recycle()
        return try {
            // Not in the phone's backup: the photo stays on this phone.
            manager.setStream(Heard(whole.toByteArray()) { started(id()) }, null, false, WallpaperManager.FLAG_LOCK)
        } catch (_: IOException) {
            0
        }
    }

    /** Tells when it is read first: by then the system has given the wallpaper its number. */
    private class Heard(bytes: ByteArray, private var first: (() -> Unit)?) : ByteArrayInputStream(bytes) {
        private fun hear() {
            val tell = first
            first = null
            tell?.invoke()
        }

        override fun read(): Int = hear().let { super.read() }

        override fun read(to: ByteArray, at: Int, length: Int): Int = hear().let { super.read(to, at, length) }
    }

    override fun clear() {
        try {
            manager.clear(WallpaperManager.FLAG_LOCK)
        } catch (_: IOException) {
            // It stays; the switch is off all the same.
        }
    }

    companion object {
        /**
         * The makers whose phones were tried: the number changed when a picture or a moving wallpaper was set outside
         * the app. On the others the ayah stays as it is until the button is pressed. See the trials in the design.
         */
        private val TRIED = setOf("google", "samsung")

        fun tells(maker: String) = maker.lowercase() in TRIED

        private var lock: LockScreen? = null

        @Synchronized
        fun lockOf(context: Context): LockScreen = lock ?: context.applicationContext.let { app ->
            LockScreen(WidgetStore.of(app), LockWallpaper(app), LockNotification(app), File(app.noBackupFilesDir, "lock"))
        }.also { lock = it }

        /** The whole screen, upright. */
        fun screen(context: Context): Size {
            val metrics = DisplayMetrics()
            val display = (context.getSystemService(Context.DISPLAY_SERVICE) as DisplayManager)
                .getDisplay(Display.DEFAULT_DISPLAY)
            @Suppress("DEPRECATION")
            display.getRealMetrics(metrics)
            return Size(
                min(metrics.widthPixels, metrics.heightPixels),
                max(metrics.widthPixels, metrics.heightPixels),
            )
        }
    }
}

/** Draws the lock screen's picture, for the wallpaper and for the page that sets it. */
class LockDrawing(private val context: Context, language: String) {
    private val texts = WidgetTexts(language)

    /** Null when the photo cannot be read. */
    fun whole(picture: LockPicture, size: Size): Bitmap? {
        val bitmap = background(picture.settings, picture.photo, size) ?: return null
        val ayah = picture.ayah ?: return bitmap
        val frame = picture.settings.frame
        val text = text(picture.settings, ayah, size)
        Canvas(bitmap).drawBitmap(text, frame.left * size.width, frame.top * size.height, null)
        text.recycle()
        return bitmap
    }

    private fun background(settings: LockSettings, photo: File?, size: Size): Bitmap? {
        val enough = settings.crop.zoom.coerceIn(1f, LockCrop.MOST)
        val source = read(settings.background, photo, (size.width * enough).toInt(), (size.height * enough).toInt())
            ?: return null
        val bitmap = Bitmap.createBitmap(size.width, size.height, Bitmap.Config.ARGB_8888)
        val place = settings.crop.place(source.width, source.height, size.width, size.height)
        val matrix = Matrix().apply {
            setScale(place.scale, place.scale)
            postTranslate(place.left, place.top)
        }
        Canvas(bitmap).drawBitmap(source, matrix, Paint(Paint.FILTER_BITMAP_FLAG))
        source.recycle()
        return bitmap
    }

    /** All of the reader's photo, for the page to lay out: no side is longer than [longest]. */
    fun photo(photo: File, longest: Int): Bitmap? {
        val read = read(LockSettings.PHOTO, photo, 0, 0, longest) ?: return null
        val part = longest.toFloat() / max(read.width, read.height)
        if (part >= 1) return read
        return Bitmap.createScaledBitmap(read, max(1, (read.width * part).toInt()), max(1, (read.height * part).toInt()), true)
            .also { read.recycle() }
    }

    /** The ayah and its place in the frame, with nothing behind. */
    fun text(settings: LockSettings, ayah: AyahText, screen: Size): Bitmap {
        val width = (settings.frame.width * screen.width).toInt()
        val height = (settings.frame.height * screen.height).toInt()
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = labelFont(context)
            textSize = screen.width * 0.036f
            textAlign = Paint.Align.CENTER
            color = Color.WHITE
            setShadowLayer(textSize * 0.2f, 0f, textSize * 0.05f, Color.argb(166, 0, 0, 0))
        }
        val place = texts.ayahPlace(ayah.ar, ayah.en, ayah.ref)
        // A long English name in the narrowest frame.
        val room = width * 0.94f
        val length = label.measureText(place)
        if (length > room) label.textSize *= room / length
        val row = label.textSize * 1.9f
        val painted = AyahPainter(context).paint(
            ayah.text, width, (height - row).toInt(), settings.size.part * screen.width, Color.WHITE, shadow = true,
        )
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        Canvas(bitmap).apply {
            drawBitmap(painted.bitmap, 0f, 0f, null)
            // Close under the ayah, and not at the frame's foot.
            drawText(place, width / 2f, painted.bottom + label.textSize * 1.35f, label)
        }
        painted.bitmap.recycle()
        return bitmap
    }

    /** Null too when there is no such picture. It is read no larger than it must be to cover the size. */
    private fun read(name: String, photo: File?, width: Int, height: Int, longest: Int = 0): Bitmap? {
        fun open(): InputStream? = try {
            if (name == LockSettings.PHOTO) photo?.inputStream() else context.assets.open("flutter_assets/assets/lock/$name.webp")
        } catch (_: IOException) {
            null
        }
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        open()?.use { BitmapFactory.decodeStream(it, null, bounds) }
        if (bounds.outWidth <= 0) return null
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= width && bounds.outHeight / (sample * 2) >= height &&
            max(bounds.outWidth, bounds.outHeight) / (sample * 2) >= longest
        ) sample *= 2
        return open()?.use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample }) }
    }

    private companion object {
        var label: Typeface? = null

        fun labelFont(context: Context): Typeface = label
            ?: "flutter_assets/assets/fonts/Rubik-VariableFont_wght.ttf".let {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    Typeface.Builder(context.assets, it).setFontVariationSettings("'wght' 500").build()
                } else {
                    Typeface.createFromAsset(context.assets, it)
                }
            }.also { label = it }
    }
}
