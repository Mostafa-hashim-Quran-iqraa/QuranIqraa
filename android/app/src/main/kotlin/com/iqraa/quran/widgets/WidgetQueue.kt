package com.iqraa.quran.widgets

/**
 * What the widgets were pressed for, until the app can take it. Only the last press waits: play, pressed again
 * because nothing was heard yet, is not a pause.
 */
class WidgetQueue(private val send: (method: String, arguments: Map<String, Any?>, done: () -> Unit) -> Unit) {
    private class Press(val command: Map<String, Any?>, val done: () -> Unit)

    private var isReady = false
    private var press: Press? = null
    private var place: Map<String, Any?>? = null

    fun press(command: Map<String, Any?>, done: () -> Unit) {
        if (isReady) return send("press", command, done)
        press?.done?.invoke()
        press = Press(command, done)
    }

    fun open(place: Map<String, Any?>) {
        if (isReady) send("open", place) {} else this.place = place
    }

    fun ready() {
        isReady = true
        press?.let { send("press", it.command, it.done) }
        place?.let { send("open", it) {} }
        press = null
        place = null
    }

    /** The app starts again, in another engine. */
    fun restart() {
        isReady = false
    }
}
