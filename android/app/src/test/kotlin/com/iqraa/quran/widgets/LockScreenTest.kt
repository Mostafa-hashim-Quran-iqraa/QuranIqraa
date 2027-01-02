package com.iqraa.quran.widgets

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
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

        /** The phone ends the app while the picture is written. The system took it already, with a new number. */
        var ends = false

        override fun set(picture: LockPicture, started: (Int) -> Unit): Int {
            if (breaks) throw SecurityException("no")
            if (fails) return 0
            pictures += picture
            photos += picture.photo?.readText()
            started(++number)
            if (ends) throw Ended()
            return number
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

    private class Ended : Error()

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
    private val paper = FakePaper()
    private lateinit var store: WidgetStore
    private lateinit var lock: LockScreen
    private val first = AyahText("1:2", "الفاتحة", "Al-Fatihah", "a")
    private val second = AyahText("94:6", "الشرح", "Ash-Sharh", "b")
    private val ours = LockSettings()
    private val photo = LockSettings(background = LockSettings.PHOTO)
    private val state get() = store.read().lock
    private val noticed get() = store.read().notice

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
        lock.apply(ours, first)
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
        lock.apply(ours, first)
        lock.stop()
        assertEquals(CurrentPhoto.OURS, lock.takeCurrent())
        lock.apply(ours, first)
        lock.notify(first)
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
        assertEquals(LockResult.DONE, lock.apply(ours, first))
        assertTrue(state.on)
        assertEquals("1:2", store.read().ayah)
        lock.turn(second)
        assertEquals(listOf(first, second), paper.pictures.map { it.ayah })
        assertTrue(lock.check())
    }

    /** The app runs again later: what it kept is all that it knows. */
    private fun ended(work: () -> Unit) {
        paper.ends = true
        assertThrows(Ended::class.java) { work() }
        paper.ends = false
        lock = LockScreen(store, paper, notice, folder.root)
    }

    @Test
    fun anAyahThatWasCutOffIsOursAndIsSetAgain() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(ours, first)
        store.change { it.copy(ayah = "94:6") }
        ended { lock.follow(ayahs) }
        assertTrue(store.read().lockBehind)
        assertTrue(lock.check())
        lock.follow(ayahs)
        assertEquals(listOf(first, second, second), paper.pictures.map { it.ayah })
        assertTrue(state.on)
        assertFalse(store.read().lockBehind)
    }

    @Test
    fun aButtonThatWasCutOffStaysOnWithItsPhoto() {
        val ayahs = Ayahs(listOf(first, second))
        pick("old")
        lock.apply(photo, first)
        pick("new")
        ended { lock.apply(photo, second) }
        assertTrue(lock.check())
        lock.follow(ayahs)
        assertEquals("new", paper.photos.last())
        assertEquals(second, paper.pictures.last().ayah)
    }

    @Test
    fun offThatWasCutOffStaysOff() {
        pick("mine")
        lock.apply(photo, first)
        ended { lock.stop() }
        assertFalse(state.on)
        assertFalse(state.changedOutside)
    }

    /** Only then is there something to do: each work that is asked for may bring the widgets' update, and that asks again. */
    @Test
    fun itIsBehindOnlyWhenTheAyahOfNowIsNotThere() {
        store.change { it.copy(ayah = "94:6") }
        assertFalse(store.read().lockBehind)
        lock.notify(first)
        assertFalse(store.read().lockBehind)
        store.change { it.copy(ayah = "94:6") }
        assertTrue(store.read().lockBehind)
        lock.hide()
        paper.isProven = false
        lock.apply(ours, first)
        store.change { it.copy(ayah = "94:6") }
        assertFalse(store.read().lockBehind)
    }

    @Test
    fun aWallpaperChangedOutsideIsNeverWrittenOver() {
        lock.apply(ours, first)
        paper.changedOutside()
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        assertFalse(state.on)
        assertTrue(state.changedOutside)
    }

    @Test
    fun openingTheAppNoticesIt() {
        lock.apply(ours, first)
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
        lock.apply(ours, first)
        assertEquals(StopResult.REMOVED, lock.stop())
        assertEquals(1, paper.cleared)
        assertFalse(state.on)
    }

    @Test
    fun offAfterAnOutsideChangeTouchesNothing() {
        lock.apply(ours, first)
        paper.changedOutside()
        assertEquals(StopResult.NOT_OURS, lock.stop())
        assertEquals(1, paper.pictures.size)
        assertEquals(0, paper.cleared)
        assertFalse(state.on)
    }

    @Test
    fun anIdThatDoesNotMatchAtOnceMeansFixedOnly() {
        paper.tellsNumber = false
        assertEquals(LockResult.DONE, lock.apply(ours, first))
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
        lock.apply(ours, first)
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
        assertEquals(LockResult.NOT_ALLOWED, lock.apply(ours, first))
        assertFalse(state.on)
    }

    @Test
    fun aWallpaperThatIsNotOursGoesOnlyWhenAgreed() {
        assertEquals(LockResult.NOT_OURS, lock.apply(ours, first, agreed = false))
        lock.apply(ours, first)
        assertEquals(LockResult.DONE, lock.apply(ours, second, agreed = false))
        // The reader changes it while the page is open, and comes back to the button.
        paper.changedOutside()
        assertEquals(LockResult.NOT_OURS, lock.apply(ours, first, agreed = false))
        assertEquals(2, paper.pictures.size)
    }

    /** Its number may stay the same when its own themes change the picture. */
    @Test
    fun aPhoneThatWasNotTriedIsFixedAndAlwaysAsks() {
        paper.isProven = false
        assertEquals(LockResult.DONE, lock.apply(ours, first))
        assertTrue(state.fixedOnly)
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        assertEquals(LockResult.NOT_OURS, lock.apply(ours, second, agreed = false))
    }

    @Test
    fun aSystemThatThrowsBreaksNothing() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(ours, first)
        store.change { it.copy(ayah = "94:6") }
        paper.breaks = true
        lock.follow(ayahs)
        assertTrue(state.on)
        assertEquals(LockResult.FAILED, lock.apply(ours, second))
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
        lock.apply(ours, first)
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
        assertEquals(LockResult.DONE, lock.notify(first))
        lock.turn(second)
        assertEquals(listOf(first, second), notice.shown)
        assertFalse(state.on)
        lock.hide()
        assertEquals(1, notice.cleared)
        assertFalse(noticed.on)
        lock.turn(first)
        assertEquals(2, notice.shown.size)
        assertTrue(paper.pictures.isEmpty())
        assertEquals(0, paper.cleared)
    }

    @Test
    fun bothAreOnAtOnceAndChangeTogether() {
        pick("mine")
        lock.apply(photo, first)
        lock.notify(first)
        assertTrue(state.on && noticed.on)
        lock.turn(second)
        assertEquals(listOf(first, second), paper.pictures.map { it.ayah })
        assertEquals(listOf(first, second), notice.shown)
        // The page's button changes both to the ayah that it shows.
        lock.apply(photo, first)
        assertEquals(first, notice.shown.last())
        assertEquals(0, notice.cleared)
    }

    @Test
    fun eachGoesOffAlone() {
        lock.apply(ours, first)
        lock.notify(first)
        lock.hide()
        assertTrue(lock.check())
        lock.notify(first)
        lock.stop()
        assertFalse(state.on)
        assertTrue(noticed.on)
        lock.turn(second)
        assertEquals(second, notice.shown.last())
        assertEquals(1, paper.pictures.size)
    }

    /** The phone that does not tell of another wallpaper keeps its ayah, and its notification changes. */
    @Test
    fun theNotificationChangesOverAFixedWallpaper() {
        paper.isProven = false
        lock.apply(ours, first)
        lock.notify(first)
        lock.turn(second)
        assertEquals(1, paper.pictures.size)
        assertEquals(second, notice.shown.last())
    }

    @Test
    fun aWallpaperThatFailsIsTriedAgainAndTheNotificationIsNotShownAgain() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(ours, first)
        lock.notify(first)
        store.change { it.copy(ayah = "94:6") }
        paper.fails = true
        lock.follow(ayahs)
        paper.fails = false
        lock.follow(ayahs)
        assertEquals(listOf(first, second), paper.pictures.map { it.ayah })
        assertEquals(listOf(first, second), notice.shown)
    }

    @Test
    fun aRefusedNotificationIsNotOn() {
        notice.isAllowed = false
        assertEquals(LockResult.NOT_ALLOWED, lock.notify(first))
        assertFalse(noticed.on)
        assertTrue(notice.shown.isEmpty())
    }

    @Test
    fun aNotificationForbiddenLaterGoesOffAlone() {
        lock.apply(ours, first)
        lock.notify(first)
        notice.isAllowed = false
        lock.turn(second)
        assertEquals(listOf(first), notice.shown)
        assertFalse(noticed.on)
        assertTrue(noticed.forbidden)
        assertTrue(state.on)
        assertFalse(state.changedOutside)
        notice.isAllowed = true
        lock.notify(first)
        assertFalse(noticed.forbidden)
    }

    /** The system drops notifications when the phone restarts or the app is updated. */
    @Test
    fun afterARestartTheNotificationIsThereAgain() {
        val ayahs = Ayahs(listOf(first, second))
        lock.apply(ours, first)
        lock.restarted(ayahs)
        assertTrue(notice.shown.isEmpty())
        lock.notify(first)
        lock.restarted(ayahs)
        assertEquals(listOf(first, first), notice.shown)
        assertEquals(1, paper.pictures.size)
    }

    private fun kept(lock: String) = File(folder.root, "state.json").writeText("""{"lock":$lock}""")

    /** As 1.4.1 wrote it: one of the two, and the background was plain. */
    @Test
    fun theNotificationOfTheVersionBeforeStaysOn() {
        kept("""{"on":true,"settings":{"method":"notification","background":"green"},"paperId":7,"ayah":"1:2"}""")
        assertEquals(NoticeState(on = true, ayah = "1:2"), noticed)
        assertFalse(state.on)
        assertEquals(7, state.paperId)
        lock.turn(second)
        assertEquals(listOf(second), notice.shown)
        assertTrue(paper.pictures.isEmpty())
        lock.hide()
        assertFalse(noticed.on)
    }

    @Test
    fun theWallpaperOfTheVersionBeforeStaysOn() {
        kept("""{"on":true,"settings":{"method":"wallpaper","background":"cream","size":"large"},"paperId":3,"ayah":"1:2"}""")
        assertTrue(lock.check())
        assertEquals(NoticeState(), noticed)
        assertEquals(AyahSize.LARGE, state.settings.size)
        // The plain ones are gone.
        assertEquals(LockSettings.FIRST, state.settings.background)
        kept("""{"on":true,"settings":{"method":"wallpaper","background":"photo"},"paperId":3}""")
        assertEquals(LockSettings.PHOTO, state.settings.background)
    }

    @Test
    fun aForbiddenNotificationOfTheVersionBeforeSaysSo() {
        kept("""{"on":false,"settings":{"method":"notification"},"changedOutside":true}""")
        assertTrue(noticed.forbidden)
        assertFalse(state.changedOutside)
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
        val crop = LockCrop(zoom = 2.3f, x = 0.31f, y = 0.7f)
        lock.apply(ours.copy(frame = LockFrame(0.1f, 0.5f, 0.8f, 0.2f), size = AyahSize.LARGE, crop = crop), first)
        lock.notify(second)
        assertEquals(store.read(), WidgetStore(folder.root).read())
        assertEquals(AyahSize.LARGE, state.settings.size)
        assertEquals(0.8f, state.settings.frame.width)
        assertEquals(crop, state.settings.crop)
        assertEquals("94:6", noticed.ayah)
    }

    @Test
    fun aPictureCoversTheScreenFromItsMiddle() {
        // Wide: its height fits, and its sides go.
        assertEquals(LockCrop.Place(2f, -1500f, 0f), LockCrop().place(2000, 1000, 1000, 2000))
        assertEquals(LockCrop.Place(1f, 0f, -500f), LockCrop().place(1000, 3000, 1000, 2000))
    }

    @Test
    fun itGrowsAroundItsPointAndLeavesNoGap() {
        assertEquals(LockCrop.Place(2f, -500f, -1000f), LockCrop(zoom = 2f).place(1000, 2000, 1000, 2000))
        assertEquals(LockCrop.Place(2f, 0f, -2000f), LockCrop(zoom = 2f, x = -1f, y = 9f).place(1000, 2000, 1000, 2000))
        assertEquals(1f, LockCrop(zoom = 0.2f).place(1000, 2000, 1000, 2000).scale)
        assertEquals(LockCrop.MOST, LockCrop(zoom = 90f).place(1000, 2000, 1000, 2000).scale)
    }

    @Test
    fun aFrameIsKeptInsideTheScreen() {
        val frame = LockFrame(-1f, 0.95f, 0.1f, 3f).inside()
        assertTrue(frame.left >= 0.02f && frame.top >= 0.02f)
        assertTrue(frame.left + frame.width <= 0.981f && frame.top + frame.height <= 0.981f)
        assertTrue(frame.width >= 0.5f && frame.height >= 0.14f)
    }
}
