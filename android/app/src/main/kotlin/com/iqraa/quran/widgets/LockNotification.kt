package com.iqraa.quran.widgets

import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color
import android.os.Build
import android.provider.Settings
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.iqraa.quran.MainActivity
import com.iqraa.quran.R

/** The ayah in a notification without a sound, for who keeps their wallpaper. */
class LockNotification(private val context: Context) : LockNotice {
    private val manager = NotificationManagerCompat.from(context)

    /** The app's notifications, and this kind of them. */
    override fun allowed(): Boolean = manager.areNotificationsEnabled() &&
        (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE)

    // allowed() was asked before.
    @SuppressLint("MissingPermission")
    override fun show(ayah: AyahText) {
        val texts = WidgetTexts(WidgetStore.of(context).read().language)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                // A phone may hide those of low importance from its lock screen. This one is silent all the same.
                NotificationChannel(CHANNEL, texts.lockChannel, NotificationManager.IMPORTANCE_DEFAULT).apply {
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = NotificationCompat.VISIBILITY_PUBLIC
                    setShowBadge(false)
                },
            )
        }
        val place = texts.ayahPlace(ayah.ar, ayah.en, ayah.ref)
        val open = Intent(context, MainActivity::class.java)
            .setAction(WidgetBridge.OPEN)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("kind", "ayah")
            .putExtra("ref", ayah.ref)
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(GREEN)
            // For the readers of notifications: a watch, or a screen reader.
            .setContentTitle(place)
            .setContentText(ayah.text)
            .setCustomContentView(view(R.layout.notification_ayah, ayah, place, CLOSED, maxLines = 1))
            .setCustomBigContentView(opened(ayah, place))
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setContentIntent(
                PendingIntent.getActivity(
                    context, ID, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
            .build()
        manager.notify(ID, notification)
    }

    override fun clear() = manager.cancel(ID)

    fun opened(ayah: AyahText, place: String): RemoteViews =
        view(R.layout.notification_ayah_open, ayah, place, OPEN)

    /** [height] in dp. The layout gives the color, which follows the phone's dark mode. */
    fun view(layout: Int, ayah: AyahText, place: String, height: Int, maxLines: Int = Int.MAX_VALUE): RemoteViews {
        val metrics = context.resources.displayMetrics
        val density = metrics.density
        // The system keeps a place at both sides.
        val width = (minOf(metrics.widthPixels, metrics.heightPixels) - 104 * density).toInt()
        val closed = maxLines == 1
        val size = (if (closed) LETTERS else OPEN_LETTERS) * density
        val painted = AyahPainter(context).paint(
            ayah.text, width, (height * density).toInt(), size, Color.WHITE,
            min = if (closed) size * 0.8f else null,
            maxLines = maxLines,
        )
        return RemoteViews(context.packageName, layout).apply {
            setImageViewBitmap(R.id.widget_ayah, if (closed) painted.bitmap else painted.withoutRoom())
            setContentDescription(R.id.widget_ayah, ayah.text)
            if (layout == R.layout.notification_ayah_open) setTextViewText(R.id.widget_place, place)
        }
    }

    /** The ayah stands in the middle. What is over and under it goes, but for a little that its marks reach into. */
    private fun Painted.withoutRoom(): Bitmap {
        val over = (bitmap.height - bottom - size * 0.2f).toInt().coerceAtLeast(0)
        return Bitmap.createBitmap(bitmap, 0, over, bitmap.width, bitmap.height - 2 * over)
    }

    companion object {
        const val CHANNEL = "ayah_lock"
        private const val ID = 946
        private const val GREEN = 0xFF0B6B50.toInt()
        private const val CLOSED = 40
        private const val OPEN = 132
        private const val LETTERS = 21f
        private const val OPEN_LETTERS = 18f

        fun settings(context: Context): Intent =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                    .setData(android.net.Uri.fromParts("package", context.packageName, null))
            }
    }
}

/** The system drops the notifications when the phone restarts and when the app is updated. */
class Restarted : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val pending = goAsync()
        val app = context.applicationContext
        AyahWork.background.execute {
            try {
                AyahWork.refresh(app)
                AyahWork.lockScreen(app) {
                    follow(it)
                    restarted(it)
                }
            } finally {
                pending.finish()
            }
        }
    }
}
