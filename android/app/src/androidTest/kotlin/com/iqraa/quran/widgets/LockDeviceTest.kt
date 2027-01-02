package com.iqraa.quran.widgets

import android.app.NotificationManager
import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Build
import android.util.Size
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.work.WorkInfo
import androidx.work.WorkManager
import java.io.File
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The real wallpaper and notification. It takes the lock wallpaper away, so it runs on an emulator, or where the
 * phone's owner agreed: `-e lockWallpaper agreed`. The home screen's is changed on an emulator only.
 */
@RunWith(AndroidJUnit4::class)
class LockDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val wallpapers = WallpaperManager.getInstance(context)
    private val folder = File(context.cacheDir, "lock-test")
    private val ayahs = Ayahs.of(context)
    private val first = ayahs.find("94:6")!!
    private val long = ayahs.all.maxBy { it.text.length }
    private val emulator = Build.HARDWARE == "ranchu"
    private lateinit var store: WidgetStore
    private lateinit var lock: LockScreen

    @Before
    fun start() {
        assumeTrue(emulator || InstrumentationRegistry.getArguments().getString("lockWallpaper") == "agreed")
        folder.deleteRecursively()
        store = WidgetStore(folder)
        lock = LockScreen(store, LockWallpaper(context), LockNotification(context), folder)
        shell("pm grant ${context.packageName} android.permission.POST_NOTIFICATIONS")
    }

    @After
    fun end() {
        if (emulator) wallpapers.clear(WallpaperManager.FLAG_LOCK)
        folder.deleteRecursively()
    }

    private fun shell(command: String) =
        instrumentation.uiAutomation.executeShellCommand(command).use { android.os.ParcelFileDescriptor.AutoCloseInputStream(it).readBytes() }

    private fun LockScreen.apply(settings: LockSettings, ayah: AyahText) = apply(settings, ayah, agreed = true)

    private fun photo(): Bitmap = Bitmap.createBitmap(900, 700, Bitmap.Config.ARGB_8888).also {
        Canvas(it).drawColor(0xFF7A6A5A.toInt())
    }

    @Test
    fun theWallpaperIsOursUntilAnotherIsSet() {
        assertEquals(LockResult.DONE, lock.apply(LockSettings(), first))
        assertFalse(store.read().lock.fixedOnly)
        assertTrue(lock.check())
        lock.turn(long)
        assertTrue(lock.check())
        val another = wallpapers.setBitmap(photo(), null, false, WallpaperManager.FLAG_LOCK)
        lock.turn(first)
        assertEquals(another, wallpapers.getWallpaperId(WallpaperManager.FLAG_LOCK))
        assertFalse(store.read().lock.on)
    }

    @Test
    fun theNumberIsKnownBeforeThePictureIsWritten() {
        val numbers = mutableListOf<Int>()
        val id = LockWallpaper(context).set(LockPicture(LockSettings(), null, first)) { numbers += it }
        assertEquals(listOf(id), numbers)
        assertEquals(id, wallpapers.getWallpaperId(WallpaperManager.FLAG_LOCK))
    }

    /** They used to cancel the work while it wrote the wallpaper, and the phone then froze the app. */
    @Test
    fun updatesOfTheWidgetsDoNotStopIt() {
        val real = WidgetStore.of(context)
        val before = real.read()
        val work = WorkManager.getInstance(context)
        try {
            AyahWork.background.submit { LockWallpaper.lockOf(context).apply(LockSettings(), first) }.get()
            real.change { it.copy(ayah = long.ref) }
            AyahWork.refresh(context)
            val asked = work.getWorkInfosForUniqueWork(LockWork.NAME).get().map { it.id }
            repeat(15) {
                AyahWork.refresh(context)
                Thread.sleep(100)
            }
            val ends = asked.map { id ->
                generateSequence { work.getWorkInfoById(id).get()?.state.also { Thread.sleep(200) } }
                    .take(100).firstOrNull { it.isFinished }
            }
            assertTrue(ends.isNotEmpty() && ends.all { it == WorkInfo.State.SUCCEEDED })
            assertEquals(real.read().ayah, real.read().lock.ayah)
            assertTrue(LockWallpaper.lockOf(context).check())
        } finally {
            work.cancelUniqueWork(LockWork.NAME)
            real.change { before }
        }
    }

    @Test
    fun anotherHomeWallpaperIsNotAnotherLockWallpaper() {
        assumeTrue(emulator)
        lock.apply(LockSettings(), first)
        wallpapers.setBitmap(photo(), null, false, WallpaperManager.FLAG_SYSTEM)
        assertTrue(lock.check())
        wallpapers.clear(WallpaperManager.FLAG_SYSTEM)
    }

    @Test
    fun offTakesOursAway() {
        lock.apply(LockSettings(), first)
        assertEquals(StopResult.REMOVED, lock.stop())
        assertEquals(-1, wallpapers.getWallpaperId(WallpaperManager.FLAG_LOCK))
    }

    @Test
    fun theNotificationIsSilentAndSeenOnTheLockScreen() {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        assertEquals(LockResult.DONE, lock.notify(long))
        val shown = (0..20).firstNotNullOfOrNull {
            Thread.sleep(100)
            manager.activeNotifications.firstOrNull { it.notification.channelId == LockNotification.CHANNEL }
        }
        assertNotNull(shown)
        assertEquals(android.app.Notification.VISIBILITY_PUBLIC, shown!!.notification.visibility)
        assertEquals(NotificationManager.IMPORTANCE_DEFAULT, manager.getNotificationChannel(LockNotification.CHANNEL).importance)
        assertNull(manager.getNotificationChannel(LockNotification.CHANNEL).sound)
        assertFalse(manager.getNotificationChannel(LockNotification.CHANNEL).shouldVibrate())
        lock.hide()
        Thread.sleep(500)
        assertNull(manager.activeNotifications.firstOrNull { it.notification.channelId == LockNotification.CHANNEL })
    }

    /** To be looked at, beside docs/superpowers/specs/widgets/lock.png. */
    @Test
    fun aSheetOfTheLockScreens() {
        val size = Size(1080, 2400)
        val file = File(folder, "photo.jpg").apply {
            parentFile!!.mkdirs()
            outputStream().use { photo().compress(Bitmap.CompressFormat.JPEG, 90, it) }
        }
        val pictures = listOf(
            LockSettings() to first,
            LockSettings() to long,
            LockSettings(crop = LockCrop(zoom = 2f, x = 0.3f), size = AyahSize.LARGE) to first,
            LockSettings(background = LockSettings.PHOTO, size = AyahSize.LARGEST) to first,
        ).map { (settings, ayah) -> LockDrawing(context, "ar").whole(LockPicture(settings, file, ayah), size)!! }
        val sheet = Bitmap.createBitmap(size.width * pictures.size, size.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(sheet)
        canvas.drawColor(Color.BLACK)
        pictures.forEachIndexed { at, picture -> canvas.drawBitmap(picture, at * size.width.toFloat(), 0f, null) }
        File(context.getExternalFilesDir(null), "lock.png").outputStream().use {
            Bitmap.createScaledBitmap(sheet, sheet.width / 2, sheet.height / 2, true).compress(Bitmap.CompressFormat.PNG, 100, it)
        }
    }
}
