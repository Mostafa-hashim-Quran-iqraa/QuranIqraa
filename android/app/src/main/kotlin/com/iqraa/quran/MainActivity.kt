package com.iqraa.quran

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import com.iqraa.quran.widgets.LockBridge
import com.iqraa.quran.widgets.PhotoPick
import com.iqraa.quran.widgets.WidgetBridge
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

/** Shares its engine with the recitation's playback service. */
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WidgetBridge.attach(this, flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WidgetBridge.open(intent)
        LockBridge.picker = ::pickPhoto
    }

    override fun onDestroy() {
        if (LockBridge.picker == ::pickPhoto) LockBridge.picker = null
        super.onDestroy()
    }

    private fun pickPhoto() {
        for (intent in PhotoPick.intents()) {
            try {
                @Suppress("DEPRECATION")
                return startActivityForResult(intent, PHOTO)
            } catch (_: ActivityNotFoundException) {
                // The older one, then.
            }
        }
        LockBridge.picked(this, null, failed = true)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == PHOTO) LockBridge.picked(this, data?.data.takeIf { resultCode == RESULT_OK })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        WidgetBridge.open(intent)
    }

    private companion object {
        const val PHOTO = 94
    }
}
