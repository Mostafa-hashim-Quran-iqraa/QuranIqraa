package com.iqraa.quran

import android.os.PowerManager
import android.util.Log

/**
 * The player's service stays in the notifications while the recitation is paused, and audio_service keeps the phone
 * awake as long as it does. This lets the phone sleep; the service wakes it again when it plays.
 */
object PlayerRest {
    /** The names are kept in proguard-rules.pro. False when nothing was there to let go. */
    fun sleep(): Boolean {
        try {
            val service = Class.forName("com.ryanheise.audioservice.AudioService")
            fun field(name: String) = service.getDeclaredField(name).apply { isAccessible = true }
            val lock = field("wakeLock").get(field("instance").get(null) ?: return false) as? PowerManager.WakeLock
            if (lock?.isHeld != true) return false
            lock.release()
            return true
        } catch (e: ReflectiveOperationException) {
            Log.w("Iqraa", "The player keeps the phone awake", e)
            return false
        }
    }
}
