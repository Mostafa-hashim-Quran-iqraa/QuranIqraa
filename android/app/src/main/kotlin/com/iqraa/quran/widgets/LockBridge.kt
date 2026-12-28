package com.iqraa.quran.widgets

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Size
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.random.Random
import org.json.JSONObject

/** The lock screen's part of the bridge. It draws off the main thread, and answers on it. */
object LockBridge {
    /** The app's screen, which can open the phone's photo picker. */
    var picker: (() -> Unit)? = null

    /** The app's screen, which can ask to show notifications. */
    var asker: (() -> Unit)? = null

    /** The app's screen, which can ask to read the lock screen's picture. */
    var reader: (() -> Unit)? = null

    private var picking: MethodChannel.Result? = null
    private var asking: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    /** False when [call] is not one of its own. */
    fun answer(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            "lock" -> work(result) { status(context, opening = call.arguments == true) }
            "lockBackground" -> work(result) {
                keyed<LockBackground>(call.arguments as? String)?.let { background(context, it) }
            }
            "lockText" -> work(result) {
                val (settings, ayah) = asked(context, call) ?: return@work null
                val language = WidgetStore.of(context).read().language
                LockDrawing(context, language).text(settings, ayah, LockWallpaper.screen(context))
                    .bytes(Bitmap.CompressFormat.PNG, 100)
            }
            "anotherAyah" -> work(result) {
                val shown = WidgetStore.of(context).read().shown
                val after = call.arguments as? String
                Ayahs.of(context).next(if (after == null || after in shown) shown else shown + after, Random).first.ref
            }
            "applyLock" -> work(result) {
                val (settings, ayah) = asked(context, call) ?: return@work null
                val applied = LockWallpaper.lockOf(context)
                    .apply(settings, ayah, agreed = (call.arguments as Map<*, *>)["agreed"] == "true")
                if (applied == LockResult.DONE) AyahWork.refresh(context)
                applied.key
            }
            "stopLock" -> work(result) {
                LockWallpaper.lockOf(context).stop().key.also { AyahWork.refresh(context) }
            }
            "removePhoto" -> work(result) {
                LockWallpaper.lockOf(context).removePhoto()
                true
            }
            "pickPhoto" -> {
                val open = picker
                if (open == null || picking != null) {
                    result.success("cancelled")
                } else {
                    picking = result
                    open()
                }
            }
            "currentPhoto" -> {
                val ask = reader
                when {
                    picking != null -> result.success("cancelled")
                    CurrentPicture.allowed(context) -> takeCurrent(context, result)
                    call.arguments != true || ask == null -> result.success("notAllowed")
                    else -> {
                        picking = result
                        ask()
                    }
                }
            }
            "askNotifications" -> {
                val ask = asker
                val may = NotificationManagerCompat.from(context).areNotificationsEnabled()
                if (may || ask == null || asking != null) {
                    result.success(LockNotification(context).allowed())
                } else {
                    asking = result
                    ask()
                }
            }
            "notificationSettings" -> {
                val settings = LockNotification.settings(context).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                try {
                    context.startActivity(settings)
                } catch (_: ActivityNotFoundException) {
                    // The line on the page says where it is.
                }
                result.success(null)
            }
            else -> return false
        }
        return true
    }

    fun asked(context: Context) {
        asking?.success(LockNotification(context).allowed())
        asking = null
    }

    /** The reader answered, with yes or no. */
    fun askedToRead(context: Context) {
        val result = picking ?: return
        picking = null
        if (CurrentPicture.allowed(context)) takeCurrent(context, result) else result.success("notAllowed")
    }

    private fun takeCurrent(context: Context, result: MethodChannel.Result) {
        val app = context.applicationContext
        work(result) { LockWallpaper.lockOf(app).takeCurrent().key }
    }

    fun picked(context: Context, photo: Uri?, failed: Boolean = false) {
        val result = picking ?: return
        picking = null
        if (photo == null) return result.success(if (failed) "failed" else "cancelled")
        val app = context.applicationContext
        work(result) { if (PhotoPick.keep(app, photo, LockWallpaper.lockOf(app).draft)) "picked" else "failed" }
    }

    private fun asked(context: Context, call: MethodCall): Pair<LockSettings, AyahText>? {
        val sent = call.arguments as? Map<*, *> ?: return null
        val ayah = Ayahs.of(context).find(sent["ref"] as? String) ?: return null
        return LockSettings.read(JSONObject(sent)) to ayah
    }

    private fun status(context: Context, opening: Boolean): String {
        val hasPhoto = LockWallpaper.lockOf(context).seen(opening)
        val state = WidgetStore.of(context).read()
        val screen = LockWallpaper.screen(context)
        return state.lock.toJson()
            .put("ref", state.lock.ayah.takeIf { state.lock.on } ?: state.ayah)
            .put("hasPhoto", hasPhoto)
            .put("canTakeCurrent", CurrentPicture.declared(context))
            .put("aspect", screen.height.toDouble() / screen.width)
            .toString()
    }

    private fun background(context: Context, background: LockBackground): ByteArray? {
        val screen = LockWallpaper.screen(context)
        val size = Size(PREVIEW, PREVIEW * screen.height / screen.width)
        val language = WidgetStore.of(context).read().language
        return LockDrawing(context, language).background(background, LockWallpaper.lockOf(context).shownPhoto(), size)
            ?.bytes(Bitmap.CompressFormat.JPEG, 90)
    }

    private const val PREVIEW = 640

    private fun Bitmap.bytes(format: Bitmap.CompressFormat, quality: Int): ByteArray =
        ByteArrayOutputStream().also { compress(format, quality, it) }.toByteArray().also { recycle() }

    /** Null is an error: what was asked for is not there. */
    private fun work(result: MethodChannel.Result, make: () -> Any?) = AyahWork.background.execute {
        val made = try {
            Result.success(make())
        } catch (e: Exception) {
            Result.failure(e)
        } catch (e: OutOfMemoryError) {
            Result.failure(e)
        }
        main.post {
            made.fold(
                { if (it == null) result.error("unknown", null, null) else result.success(it) },
                { result.error("lock", it.message, null) },
            )
        }
    }
}
