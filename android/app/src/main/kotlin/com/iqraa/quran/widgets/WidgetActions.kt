package com.iqraa.quran.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import java.time.ZonedDateTime
import kotlin.random.Random

/** The widgets' buttons that do not open the app. */
class WidgetActions : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val kind = intent.getStringExtra("kind") ?: return
        if (kind == "another") return another(context)
        val pending = goAsync()
        val main = Handler(Looper.getMainLooper())
        var waits = true
        fun end() {
            if (waits) pending.finish()
            waits = false
        }
        main.postDelayed({
            // Nothing was heard, so the button is "play" again.
            if (waits) {
                WidgetStore.of(context).change { it.copy(player = it.player?.copy(playing = false)) }
                HomeWidgets.draw(context, WidgetKind.PLAYER)
            }
            end()
        }, PATIENCE)
        WidgetBridge.press(context, mapOf("kind" to kind, "ref" to intent.getStringExtra("ref")), ::end)
    }

    /** In this widget only, until the next change. */
    private fun another(context: Context) {
        val ayahs = Ayahs.of(context)
        WidgetStore.of(context).change {
            val state = it.turned(ZonedDateTime.now(), ayahs, Random)
            val (ayah, shown) = ayahs.next(state.shown, Random)
            state.copy(widgetAyah = ayah.ref, shown = shown)
        }
        HomeWidgets.draw(context, WidgetKind.AYAH)
    }

    private companion object {
        /** The system gives a receiver ten seconds. */
        const val PATIENCE = 9000L
    }
}
