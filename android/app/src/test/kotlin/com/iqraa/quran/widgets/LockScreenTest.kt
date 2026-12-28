package com.iqraa.quran.widgets

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class LockScreenTest {
    @get:Rule
    val folder = TemporaryFolder()

    /** The phone's lock wallpaper. Every new one has a number of its own. */
    private class FakePaper : LockPaper {
        var number = 3
        var tellsNumber = true
        var isProven = true
        var breaks = false
        var fails = false
        var isAllowed = true
        val pictures = mutableListOf<LockPicture>()
        val photos = mutableListOf<String?>()
        var cleared = 0

        override fun allowed() = isAllowed

        override fun tells() = isProven

        override fun id() = if (tellsNumber) number else -1

        override fun set(picture: LockPicture): Int {
            if (breaks) throw SecurityException("no")
            if (fails) return 0
            pictures += picture
            photos += picture.photo?.readText()
            return ++number
        }

        override fun clear() {
            cleared++
            number = -1
        }

        /** What is on the lock screen; null when it cannot be read. */
        var there: String? = "theirs"

        override fun read(to: File): Boolean {
            if (breaks) throw SecurityException("no")
            to.writeText(there ?: return false)
            return true
        }

        /** The reader picks another in the phone's settings. */
        fun changedOutside() {
            number += 2
        }
    }

    private class FakeNotice : LockNotice {
        var isAllowed = true
        val shown = mutableListOf<AyahText>()
        var cleared = 0

        override fun allowed() = isAllowed

        override fun show(ayah: AyahText) {
            shown += ayah
        }

        override fun clear() {
            cleared++
        }
    }

    private val notice = FakeNotice()
    private val note = LockSettings(method = LockMethod.NOTIFICATION)
    private val paper = FakePaper()
    private lateinit var store: WidgetStore
    private lateinit var lock: LockScreen
    private val first = AyahText("1:2", "الفاتحة", "Al-Fatihah", "a")
    private val second = AyahText("94:6", "الشرح", "Ash-Sharh", "b")
    private val green = LockSettings(background = LockBackground.GREEN)
    private val photo = LockSettings(background = LockBackground.PHOTO)
    private val state get() = store.read().lock

    @Before
    fun start() {
        store = WidgetStore(folder.root)
        lock = LockScreen(store, paper, notice, folder.root)
    }

    /** The reader said yes to the warning. */
    private fun LockScreen.apply(settings: LockSettings, ayah: AyahText) = apply(settings, ayah, agreed = true)

    private fun pick(text: String) = File(folder.root, "photo-draft.jpg").writeText(text)

    @Test
    fun thePictureOnTheLockScreenIsTaken() {
        assertEquals(CurrentPhoto.PICKED, lock.takeCurrent())
        lock.apply(photo, first)
        assertEquals("theirs", paper.photos.single())
    }

    @Test
    fun onePictureWithAnAyahOnItIsNeverTaken() {
        lock.apply(green, first)
        assertEquals(CurrentPhoto.OURS, lock.takeCurrent())
        assertNull(lock.shownPhoto())
    }

    /** Its photo is kept without the ayah. */
    @Test
    fun ourOwnPhotoIsTakenAsItWas() {
        pick("mine")
        lock.apply(photo, first)
        paper.there = "mine with an ayah"
        assertEquals(CurrentPhoto.PICKED, lock.takeCurrent())
        assertEquals("mine", lock.shownPhoto()!!.readText())
    }

    /** Where the number is not trusted, off leaves our picture there. */
    @Test
    fun oursIsKnownAfterItWentOffAndAfterTheNotification() {
        paper.isProven = false
        lock.apply(green, first)
        lock.stop()
        assertEquals(CurrentPhoto.OURS, lock.takeCurrent())
        lock.apply(green, first)
        lock.apply(note, first)
        assertEquals(CurrentPhoto.OURS, lock.takeCurrent())
        paper.changedOutside()
        assertEquals(CurrentPhoto.PICKED, lock.takeCurrent())
    }

    @Test
    fun aPictureThatCannotBeReadLeavesTheOneThatWasPicked() {
        pick("picked")
        paper.there = null
        assertEquals(CurrentPhoto.FAILED, lock.takeCurrent())
        paper.breaks = true
        assertEquals(CurrentPhoto.FAILED, lock.takeCurrent())
        assertEquals("picked", lock.shownPhoto()!!.readText())
    }

    @Test
    fun nothingIsShownBeforeItIsAsked() {
        lock.turn(second)
        assertTrue(paper.pictures.isEmpty())
        assertFalse(state.on)
    }

    @Test
    fun theButtonShowsTheAyahAndTheScheduleTheNext() {
        assertEquals(LockResult.DONE, lock.apply(green, first))
        assertTrue(state.on)
        assertEquals("1:2", store.read().ayah)
        lock.turn(second)
        assertEquals(listOf(first, second), paper.pictures.map { it.ayah })
        assertTrue(lock.check())
    }

    @Test
    fun aWallpaperChangedOutsideIsNeverWrittenOver() {
        lock.apply(green, first)
        paper.changedOutside()
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        assertFalse(state.on)
        assertTrue(state.changedOutside)
    }

    @Test
    fun openingTheAppNoticesIt() {
        lock.apply(green, first)
        paper.changedOutside()
        assertFalse(lock.check())
        assertFalse(state.on)
        assertEquals(0, paper.cleared)
    }

    @Test
    fun aPhotoNotAppliedIsNotUsed() {
        pick("old")
        lock.apply(photo, first)
        pick("new")
        lock.turn(second)
        assertEquals(listOf<String?>("old", "old"), paper.photos)
        lock.apply(photo, second)
        assertEquals("new", paper.photos.last())
        assertFalse(File(folder.root, "photo-draft.jpg").exists())
    }

    @Test
    fun withoutAPhotoItIsNotSet() {
        assertEquals(LockResult.FAILED, lock.apply(photo, first))
        assertTrue(paper.pictures.isEmpty())
    }

    @Test
    fun offWithAPhotoPutsItBackWithoutTheAyah() {
        pick("mine")
        lock.apply(photo, first)
        assertEquals(StopResult.PHOTO_BACK, lock.stop())
        assertNull(paper.pictures.last().ayah)
        assertEquals("mine", paper.photos.last())
        assertFalse(state.on)
    }

    @Test
    fun offWithOurBackgroundClears() {
        lock.apply(green, first)
        assertEquals(StopResult.REMOVED, lock.stop())
        assertEquals(1, paper.cleared)
        assertFalse(state.on)
    }

    @Test
    fun offAfterAnOutsideChangeTouchesNothing() {
        lock.apply(green, first)
        paper.changedOutside()
        assertEquals(StopResult.NOT_OURS, lock.stop())
        assertEquals(1, paper.pictures.size)
        assertEquals(0, paper.cleared)
        assertFalse(state.on)
    }

    @Test
    fun anIdThatDoesNotMatchAtOnceMeansFixedOnly() {
        paper.tellsNumber = false
        assertEquals(LockResult.DONE, lock.apply(green, first))
        assertTrue(state.fixedOnly)
        // The widget's ayah goes on changing.
        assertEquals(Change.DAILY, store.read().change)
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        // It cannot tell whose picture is there, so it is not taken away.
        assertEquals(StopResult.NOT_OURS, lock.stop())
        assertEquals(0, paper.cleared)
    }

    @Test
    fun aFailedSetLeavesTheOldState() {
        lock.apply(green, first)
        val before = store.read()
        paper.fails = true
        pick("new")
        assertEquals(LockResult.FAILED, lock.apply(photo, second))
        assertEquals(before, store.read())
        assertTrue(File(folder.root, "photo-draft.jpg").exists())
        lock.turn(second)
        assertTrue(lock.check())
    }

    @Test
    fun aPhoneThatForbidsItSaysSo() {
        paper.isAllowed = false
        assertEquals(LockResult.NOT_ALLOWED, lock.apply(green, first))
        assertFalse(state.on)
    }

    @Test
    fun aWallpaperThatIsNotOursGoesOnlyWhenAgreed() {
        assertEquals(LockResult.NOT_OURS, lock.apply(green, first, agreed = false))
        lock.apply(green, first)
        assertEquals(LockResult.DONE, lock.apply(green, second, agreed = false))
        // The reader changes it while the page is open, and comes back to the button.
        paper.changedOutside()
        assertEquals(LockResult.NOT_OURS, lock.apply(green, first, agreed = false))
        assertEquals(2, paper.pictures.size)
        lock.apply(note, first)
        assertEquals(LockResult.NOT_OURS, lock.apply(green, first, agreed = false))
    }

    /** Its number may stay the same when its own themes change the picture. */
    @Test
    fun aPhoneThatWasNotTriedIsFixedAndAlwaysAsks() {
        paper.isProven = false
        assertEquals(LockResult.DONE, lock.apply(green, first))
        assertTrue(state.fixedOnly)
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        assertEquals(LockResult.NOT_OURS, lock.apply(green, second, agreed = false))
    }

    @Test
    fun aSystemThatThrowsBreaksNothing() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(green, first)
        store.change { it.copy(ayah = "94:6") }
        paper.breaks = true
        lock.follow(ayahs)
        assertTrue(state.on)
        assertEquals(LockResult.FAILED, lock.apply(green, second))
        paper.breaks = false
        lock.follow(ayahs)
        assertEquals("94:6", state.ayah)
    }

    @Test
    fun theDraftIsForgottenOnlyWhenThePageOpens() {
        pick("new")
        lock.seen(opening = false)
        assertTrue(File(folder.root, "photo-draft.jpg").exists())
        lock.seen(opening = true)
        assertFalse(File(folder.root, "photo-draft.jpg").exists())
    }

    @Test
    fun itFollowsTheAyahOfNow() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(green, first)
        lock.follow(ayahs)
        assertEquals(1, paper.pictures.size)
        store.change { it.copy(ayah = "94:6") }
        paper.fails = true
        lock.follow(ayahs)
        // It is tried again.
        paper.fails = false
        lock.follow(ayahs)
        lock.follow(ayahs)
        assertEquals(listOf(first, second), paper.pictures.map { it.ayah })
    }

    @Test
    fun thePageForgetsAPhotoThatWasNotApplied() {
        pick("draft")
        assertFalse(lock.seen(opening = true))
        assertNull(lock.shownPhoto())
        pick("mine")
        lock.apply(photo, first)
        assertTrue(lock.seen(opening = true))
        assertEquals("mine", lock.shownPhoto()!!.readText())
    }

    @Test
    fun theNotificationLeavesTheWallpaperAlone() {
        assertEquals(LockResult.DONE, lock.apply(note, first))
        lock.turn(second)
        assertEquals(listOf(first, second), notice.shown)
        assertTrue(lock.check())
        assertEquals(StopResult.HIDDEN, lock.stop())
        assertEquals(1, notice.cleared)
        assertTrue(paper.pictures.isEmpty())
        assertEquals(0, paper.cleared)
        assertFalse(state.on)
    }

    @Test
    fun aRefusedNotificationIsNotOn() {
        notice.isAllowed = false
        assertEquals(LockResult.NOT_ALLOWED, lock.apply(note, first))
        assertFalse(state.on)
        assertTrue(notice.shown.isEmpty())
    }

    @Test
    fun aNotificationForbiddenLaterGoesOff() {
        lock.apply(note, first)
        notice.isAllowed = false
        lock.turn(second)
        assertEquals(listOf(first), notice.shown)
        assertFalse(state.on)
        assertTrue(state.changedOutside)
    }

    @Test
    fun fromTheWallpaperToTheNotificationGivesThePhotoBack() {
        pick("mine")
        lock.apply(photo, first)
        lock.apply(note, second)
        assertNull(paper.pictures.last().ayah)
        assertEquals(listOf(second), notice.shown)
        assertTrue(state.on)
    }

    @Test
    fun fromTheNotificationToTheWallpaperTakesItAway() {
        lock.apply(note, first)
        lock.apply(green, first)
        assertEquals(1, notice.cleared)
        assertTrue(lock.check())
        assertEquals(LockMethod.WALLPAPER, state.settings.method)
    }

    /** The system drops notifications when the phone restarts or the app is updated. */
    @Test
    fun afterARestartTheNotificationIsThereAgain() {
        val ayahs = Ayahs(listOf(first, second))
        lock.restarted(ayahs)
        assertTrue(notice.shown.isEmpty())
        lock.apply(note, first)
        lock.restarted(ayahs)
        assertEquals(listOf(first, first), notice.shown)
        lock.apply(green, first)
        lock.restarted(ayahs)
        assertEquals(1, paper.pictures.size)
    }

    @Test
    fun aRemovedPhotoIsDeleted() {
        pick("mine")
        lock.apply(photo, first)
        pick("another")
        lock.removePhoto()
        assertEquals(listOf("state.json"), folder.root.list()!!.toList())
    }

    @Test
    fun theStateIsKept() {
        lock.apply(green.copy(frame = LockFrame(0.1f, 0.5f, 0.8f, 0.2f), size = AyahSize.LARGE), first)
        assertEquals(store.read(), WidgetStore(folder.root).read())
        assertEquals(AyahSize.LARGE, state.settings.size)
        assertEquals(0.8f, state.settings.frame.width)
    }

    @Test
    fun aFrameIsKeptInsideTheScreen() {
        val frame = LockFrame(-1f, 0.95f, 0.1f, 3f).inside()
        assertTrue(frame.left >= 0.02f && frame.top >= 0.02f)
        assertTrue(frame.left + frame.width <= 0.981f && frame.top + frame.height <= 0.981f)
        assertTrue(frame.width >= 0.5f && frame.height >= 0.14f)
    }
}
