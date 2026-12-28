package com.iqraa.quran.widgets

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import java.io.File
import java.io.IOException
import kotlin.math.max
import kotlin.math.min

/** The reader's own photo. The phone's picker gives this one only, so no permission is asked for. */
object PhotoPick {
    /** The first that the phone has is used. */
    fun intents(): List<Intent> = listOfNotNull(
        Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
            .takeIf { Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU },
        Intent(Intent.ACTION_GET_CONTENT).setType("image/*").addCategory(Intent.CATEGORY_OPENABLE),
    )

    /** Copies [photo] to [to], upright and no larger than the screen needs. False when it is not a picture. */
    fun keep(context: Context, photo: Uri, to: File): Boolean {
        val screen = LockWallpaper.screen(context)
        return try {
            val resolver = context.contentResolver
            val turn = resolver.openInputStream(photo)?.use { turned(ExifInterface(it)) } ?: return false
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            resolver.openInputStream(photo)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            if (bounds.outWidth <= 0) return false
            val need = max(screen.width, screen.height)
            var sample = 1
            while (min(bounds.outWidth, bounds.outHeight) / (sample * 2) >= screen.width &&
                max(bounds.outWidth, bounds.outHeight) / (sample * 2) >= need
            ) sample *= 2
            // A panorama is only held to what the memory takes.
            while (bounds.outWidth.toLong() / sample * (bounds.outHeight / sample) > MOST_PIXELS) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            val read = resolver.openInputStream(photo)?.use { BitmapFactory.decodeStream(it, null, options) } ?: return false
            val upright = if (turn.isIdentity) read else Bitmap.createBitmap(read, 0, 0, read.width, read.height, turn, true)
            to.parentFile?.mkdirs()
            val fresh = File(to.path + ".new")
            fresh.outputStream().use { upright.compress(Bitmap.CompressFormat.JPEG, 93, it) }
            to.delete()
            fresh.renameTo(to)
        } catch (_: IOException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    private const val MOST_PIXELS = 24_000_000L

    private fun turned(exif: ExifInterface): Matrix = Matrix().apply {
        when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> postScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> postRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { postRotate(90f); postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> postRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { postRotate(270f); postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> postRotate(270f)
        }
    }
}
