package com.iqraa.quran.adhkar

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.edit
import com.iqraa.quran.MainActivity
import com.iqraa.quran.R
import com.iqraa.quran.widgets.WidgetBridge
import com.iqraa.quran.widgets.WidgetStore
import com.iqraa.quran.widgets.WidgetTexts
import java.time.ZonedDateTime
import org.json.JSONObject

/** Reminds of the morning's and the evening's adhkar, each at a time of the reader's. */
class AdhkarReminder(private val context: Context) {
    private val kept = context.getSharedPreferences("adhkar", Context.MODE_PRIVATE)
    private val notifications = NotificationManagerCompat.from(context)
    private val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

    private fun minutes(part: DayPart): Int? = kept.getInt(part.key, -1).takeIf { it in 0 until DAY }

    /** As `android_widgets.dart` reads it. */
    fun status(): String = JSONObject().put("allowed", allowed()).also {
        for (part in DayPart.entries) it.put(part.key, minutes(part))
    }.toString()

    /** Null turns it off. */
    fun set(part: DayPart, minutes: Int?) {
        kept.edit {
            if (minutes == null) remove(part.key) else putInt(part.key, minutes)
            putLong(last(part), System.currentTimeMillis())
        }
        plan(part)
    }

    /** The alarms are lost when the phone restarts, and wrong when its clock or its zone changes. */
    fun plan() = DayPart.entries.forEach(::plan)

    private fun plan(part: DayPart) {
        val minutes = minutes(part)
        for (way in Way.entries) alarm(part, way, 0).let(alarms::cancel)
        if (minutes == null) return
        val at = AdhkarTimes.next(ZonedDateTime.now(), minutes, kept.getLong(last(part), 0)).toInstant().toEpochMilli()
        val now = System.currentTimeMillis()
        // Neither needs the permission for exact alarms. The first is for a phone that is awake, and the other comes
        // while it sleeps too. What comes second shows nothing.
        alarms.setWindow(
            AlarmManager.RTC_WAKEUP, AdhkarTimes.alarm(now, at), AdhkarTimes.WINDOW, alarm(part, Way.WINDOW, at),
        )
        alarms.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP, AdhkarTimes.sleepingAlarm(now, at), alarm(part, Way.IDLE, at),
        )
    }

    /** The alarm that was set for [at] came. */
    fun remind(part: DayPart, at: Long) {
        val now = System.currentTimeMillis()
        if (minutes(part) != null && !AdhkarTimes.isEarly(now, at) &&
            AdhkarTimes.isDue(now, at, kept.getLong(last(part), 0))
        ) {
            // Before it is shown, so that it does not come twice.
            kept.edit(commit = true) { putLong(last(part), at) }
            show(part)
        }
        plan(part)
    }

    private fun allowed(): Boolean = notifications.areNotificationsEnabled() &&
        (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            notifications.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE)

    // allowed() is asked before.
    @SuppressLint("MissingPermission")
    private fun show(part: DayPart) {
        if (!allowed()) return
        val texts = WidgetTexts(WidgetStore.of(context).read().language)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            notifications.createNotificationChannel(
                NotificationChannel(CHANNEL, texts.adhkarChannel, NotificationManager.IMPORTANCE_DEFAULT),
            )
        }
        // The app opens the adhkar of the time it is pressed at.
        val open = Intent(context, MainActivity::class.java)
            .setAction(WidgetBridge.OPEN)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra("kind", "adhkar")
        val notification = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(GREEN)
            .setContentTitle(texts.adhkar(part))
            .setContentText(texts.adhkarHint)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(PendingIntent.getActivity(context, ID, open, FLAGS))
            .build()
        notifications.notify(ID, notification)
    }

    private fun alarm(part: DayPart, way: Way, at: Long): PendingIntent = PendingIntent.getBroadcast(
        context,
        ID + part.ordinal * 2 + way.ordinal,
        Intent(context, AdhkarAlarm::class.java).setAction(AdhkarAlarm.REMIND)
            .putExtra(AdhkarAlarm.PART, part.key).putExtra(AdhkarAlarm.AT, at),
        FLAGS,
    )

    private enum class Way { WINDOW, IDLE }

    companion object {
        private const val CHANNEL = "adhkar"
        private const val ID = 947
        private const val GREEN = 0xFF0B6B50.toInt()
        private const val DAY = 24 * 60
        private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        private fun last(part: DayPart) = "${part.key}_last"
    }
}

/** The reminder's alarms, and what undoes them. */
class AdhkarAlarm : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val reminder = AdhkarReminder(context.applicationContext)
        when (intent.action) {
            REMIND -> {
                val part = DayPart.of(intent.getStringExtra(PART)) ?: return
                reminder.remind(part, intent.getLongExtra(AT, 0))
            }
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> reminder.plan()
        }
    }

    companion object {
        const val REMIND = "com.iqraa.quran.REMIND"
        const val PART = "part"
        const val AT = "at"
    }
}
