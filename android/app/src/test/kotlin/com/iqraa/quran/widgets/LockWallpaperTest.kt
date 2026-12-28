package com.iqraa.quran.widgets

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LockWallpaperTest {
    /** On these the ayah of the wallpaper changes by itself. Only a maker whose phone was tried is one of them. */
    @Test
    fun onlyTriedMakersTellOfAnotherWallpaper() {
        assertTrue(LockWallpaper.tells("Google"))
        assertTrue(LockWallpaper.tells("samsung"))
        assertFalse(LockWallpaper.tells("HONOR"))
        assertFalse(LockWallpaper.tells("Xiaomi"))
    }
}
