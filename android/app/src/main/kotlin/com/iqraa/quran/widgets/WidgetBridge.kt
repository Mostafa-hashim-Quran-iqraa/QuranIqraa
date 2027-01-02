package com.iqraa.quran.widgets

import android.content.Context
import android.content.Intent
import com.iqraa.quran.PlayerRest
import com.iqraa.quran.adhkar.AdhkarReminder
import com.iqraa.quran.adhkar.DayPart
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONException
import org.json.JSONObject

/** Between the widgets and `lib/home/android_widgets.dart`. On the main thread only. */
object WidgetBridge {
    const val OPEN = "com.iqraa.quran.OPEN"

    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private val queue = WidgetQueue { method, arguments, done -> call(method, arguments) { done() } }

    /** The app's engine may be started by its screen, by a widget or by the headset's button. */
    fun attach(context: Context, engine: FlutterEngine) {
        if (this.engine === engine) return
        this.engine = engine
        queue.restart()
        val app = context.applicationContext
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "com.iqraa.quran/widgets").apply {
            setMethodCallHandler { call, result -> answer(app, call, result) }
        }
        // Some phones drop the alarms of an app that they close.
        AdhkarReminder(app).plan()
        // Flutter keeps it until the app listens, and then it is answered.
        call("hello", null) { listens -> if (listens && this.engine === engine) queue.ready() }
    }

    /** Works without the app's screen. [done] is called when it is heard, or cannot be. */
    fun press(context: Context, command: Map<String, Any?>, done: () -> Unit) {
        attach(context, AudioServicePlugin.getFlutterEngine(context.applicationContext))
        queue.press(command, done)
    }

    /** What [intent] opened the app for. It is taken once: the screen may be made again with the same intent. */
    fun open(intent: Intent) {
        if (intent.action != OPEN || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val kind = intent.getStringExtra("kind") ?: return
        intent.action = Intent.ACTION_MAIN
        queue.open(mapOf("kind" to kind, "ref" to intent.getStringExtra("ref"), "page" to intent.getIntExtra("page", 0)))
    }

    private fun answer(context: Context, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "show" -> {
                try {
                    show(context, JSONObject(call.arguments as String))
                    result.success(null)
                } catch (e: JSONException) {
                    result.error("json", e.message, null)
                }
            }
            "settings" -> result.success(settings(context))
            "style" -> {
                val kind = keyed<WidgetKind>(call.argument("kind"))
                val style = keyed<WidgetStyle>(call.argument("style"))
                if (kind == null || style == null) return result.error("unknown", null, null)
                WidgetStore.of(context).change { it.copy(styles = it.styles + (kind to style)) }
                HomeWidgets.draw(context, kind)
                result.success(null)
            }
            "change" -> {
                val change = keyed<Change>(call.arguments as? String) ?: return result.error("unknown", null, null)
                WidgetStore.of(context).change {
                    if (it.change == change) it else it.copy(change = change, nextAt = null)
                }
                AyahWork.refresh(context)
                result.success(null)
            }
            "add" -> {
                val kind = keyed<WidgetKind>(call.arguments as? String) ?: return result.error("unknown", null, null)
                result.success(HomeWidgets.add(context, kind))
            }
            "preview" -> {
                val kind = keyed<WidgetKind>(call.argument("kind"))
                val style = keyed<WidgetStyle>(call.argument("style"))
                if (kind == null || style == null) return result.error("unknown", null, null)
                result.success(HomeWidgets.preview(context, kind, style))
            }
            "adhkar" -> result.success(AdhkarReminder(context).status())
            "setAdhkar" -> {
                val part = DayPart.of(call.argument("part")) ?: return result.error("unknown", null, null)
                AdhkarReminder(context).set(part, call.argument<Int>("minutes"))
                result.success(null)
            }
            else -> if (!LockBridge.answer(context, call, result)) result.notImplemented()
        }
    }

    private fun settings(context: Context): String {
        val state = WidgetStore.of(context).read()
        val styles = JSONObject()
        for (kind in WidgetKind.entries) styles.put(kind.key, state.style(kind).key)
        return JSONObject()
            .put("styles", styles)
            .put("change", state.change.key)
            .put("canPin", HomeWidgets.canAdd(context))
            .toString()
    }

    private fun show(context: Context, json: JSONObject) {
        if (json.optJSONObject("player")?.optBoolean("playing") == false) PlayerRest.sleep()
        WidgetStore.of(context).change {
            it.copy(
                language = if (json.text("language") == "en") "en" else "ar",
                ready = true,
                player = WidgetState.player(json.optJSONObject("player"), it.player),
                reading = json.optJSONObject("reading")?.let(WidgetState::readReading) ?: it.reading,
            )
        }
        AyahWork.refresh(context)
    }

    private fun call(method: String, arguments: Any?, done: (listens: Boolean) -> Unit) {
        channel?.invokeMethod(method, arguments, object : MethodChannel.Result {
            override fun success(result: Any?) = done(true)
            override fun error(code: String, message: String?, details: Any?) = done(true)
            override fun notImplemented() = done(false)
        }) ?: done(false)
    }
}
