package com.iqraa.quran

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.View
import com.iqraa.quran.widgets.CurrentPicture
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
        LockBridge.asker = ::askNotifications
        LockBridge.reader = ::askToRead
    }

    /**
     * Flutter hears the keys only while its view has Android's focus. On a Galaxy S25 nothing had it, and the volume
     * keys changed the volume in place of turning the page. What Flutter does not take goes on to the phone.
     */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP || event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            findViewById<View>(FLUTTER_VIEW_ID)?.run { if (!hasFocus()) requestFocus() }
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onDestroy() {
        // A new screen may have come before this one went.
        if (LockBridge.picker == ::pickPhoto) {
            LockBridge.picker = null
            LockBridge.asker = null
            LockBridge.reader = null
        }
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

    /** The dialog, then the phone's page for all files where it takes that too. */
    private fun askToRead() {
        if (CurrentPicture.permitted(this)) openAllFiles()
        else requestPermissions(arrayOf(CurrentPicture.permission), READ)
    }

    private fun openAllFiles() {
        for (intent in CurrentPicture.settings(this)) {
            try {
                @Suppress("DEPRECATION")
                return startActivityForResult(intent, ALL_FILES)
            } catch (_: ActivityNotFoundException) {
                // The page with every app, then.
            }
        }
        LockBridge.askedToRead(this)
    }

    private fun askNotifications() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATIONS)
        } else {
            LockBridge.asked(this)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == NOTIFICATIONS) LockBridge.asked(this)
        if (requestCode == READ) if (CurrentPicture.permitted(this)) openAllFiles() else LockBridge.askedToRead(this)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == ALL_FILES) LockBridge.askedToRead(this)
        if (requestCode == PHOTO) LockBridge.picked(this, data?.data.takeIf { resultCode == RESULT_OK })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        WidgetBridge.open(intent)
    }

    private companion object {
        const val PHOTO = 94
        const val NOTIFICATIONS = 95
        const val READ = 96
        const val ALL_FILES = 97
    }
}
