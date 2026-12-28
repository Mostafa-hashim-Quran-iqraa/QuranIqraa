package com.iqraa.quran.widgets

import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Shader
import android.graphics.Typeface
import android.hardware.display.DisplayManager
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.DisplayMetrics
import android.util.Size
import android.view.Display
import java.io.File
import java.io.IOException
import kotlin.math.max
import kotlin.math.min

/** The phone's own lock wallpaper. */
class LockWallpaper(private val context: Context) : LockPaper {
    private val manager = WallpaperManager.getInstance(context)

    override fun allowed() = manager.isWallpaperSupported && manager.isSetWallpaperAllowed

    override fun tells() = Build.MANUFACTURER.lowercase() in TRIED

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

    override fun set(picture: LockPicture): Int {
        val language = WidgetStore.of(context).read().language
        val drawn = LockDrawing(context, language).whole(picture, screen(context)) ?: return 0
        return try {
            // Not in the phone's backup: the photo stays on this phone.
            manager.setBitmap(drawn, null, false, WallpaperManager.FLAG_LOCK)
        } catch (_: IOException) {
            0
        } finally {
            drawn.recycle()
        }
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
         * The makers whose phones were tried: the number changed with every way to change the lock picture. On the
         * others the ayah stays as it is until the button is pressed. See the trials in the design.
         */
        private val TRIED = setOf("google")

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
        val bitmap = background(picture.settings.background, picture.photo, size) ?: return null
        val ayah = picture.ayah ?: return bitmap
        val frame = picture.settings.frame
        val text = text(picture.settings, ayah, size)
        Canvas(bitmap).drawBitmap(text, frame.left * size.width, frame.top * size.height, null)
        text.recycle()
        return bitmap
    }

    fun background(background: LockBackground, photo: File?, size: Size): Bitmap? {
        val bitmap = Bitmap.createBitmap(size.width, size.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val width = size.width.toFloat()
        val height = size.height.toFloat()
        fun fill(from: Long, to: Long, star: Int) {
            val paint = Paint(Paint.DITHER_FLAG)
            paint.shader = LinearGradient(width * 0.4f, 0f, width * 0.6f, height, from.toInt(), to.toInt(), Shader.TileMode.CLAMP)
            canvas.drawRect(0f, 0f, width, height, paint)
            star(canvas, width, height, star)
        }
        when (background) {
            LockBackground.GREEN -> fill(0xFF0B6B50, 0xFF052A20, 0x52E5C988)
            LockBackground.CREAM -> fill(0xFFFBF6E9, 0xFFEBDDBF, 0x3D0B6B50)
            LockBackground.NIGHT -> fill(0xFF17243B, 0xFF060A14, 0x47E5C988)
            LockBackground.PHOTO -> {
                val source = photo?.let { read(it, size) } ?: return null
                val scale = max(width / source.width, height / source.height)
                val place = Matrix().apply {
                    setScale(scale, scale)
                    postTranslate((width - source.width * scale) / 2, (height - source.height * scale) / 2)
                }
                canvas.drawBitmap(source, place, Paint(Paint.FILTER_BITMAP_FLAG))
                source.recycle()
            }
        }
        return bitmap
    }

    /** Two squares, one turned on the other, twice. Around the ayah's first place, which is the page's "middle". */
    private fun star(canvas: Canvas, width: Float, height: Float, color: Int) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = width * 0.0035f
            this.color = color
        }
        canvas.save()
        canvas.translate(width / 2, height * MIDDLE)
        for (turn in 0..1) {
            for (half in floatArrayOf(0.309f, 0.338f)) {
                canvas.drawRect(-half * width, -half * width, half * width, half * width, paint)
            }
            canvas.rotate(45f)
        }
        canvas.restore()
    }

    /** The ayah and its place in the frame, with nothing behind. */
    fun text(settings: LockSettings, ayah: AyahText, screen: Size): Bitmap {
        val width = (settings.frame.width * screen.width).toInt()
        val height = (settings.frame.height * screen.height).toInt()
        val cream = settings.background == LockBackground.CREAM
        val color = if (cream) 0xFF16201C.toInt() else Color.WHITE
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = labelFont(context)
            textSize = screen.width * 0.036f
            textAlign = Paint.Align.CENTER
            this.color = color
            if (!cream) setShadowLayer(textSize * 0.2f, 0f, textSize * 0.05f, Color.argb(166, 0, 0, 0))
        }
        val place = texts.ayahPlace(ayah.ar, ayah.en, ayah.ref)
        // A long English name in the narrowest frame.
        val room = width * 0.94f
        val length = label.measureText(place)
        if (length > room) label.textSize *= room / length
        val row = label.textSize * 1.9f
        val painted = AyahPainter(context).paint(
            ayah.text, width, (height - row).toInt(), settings.size.part * screen.width, color, shadow = !cream,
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

    private fun read(file: File, size: Size): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        if (bounds.outWidth <= 0) return null
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= size.width && bounds.outHeight / (sample * 2) >= size.height) sample *= 2
        return BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample })
    }

    private companion object {
        const val MIDDLE = 0.56f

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
