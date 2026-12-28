package com.iqraa.quran.widgets

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings

/** What the phone asks for before it shows an app the picture on its lock screen. */
object CurrentPicture {
    /** Asked for in a dialog. From Android 13 it is not enough. */
    val permission =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) Manifest.permission.READ_MEDIA_IMAGES
        else Manifest.permission.READ_EXTERNAL_STORAGE

    /** False once the manifest has them no more: then the app does not offer it. */
    fun declared(context: Context): Boolean {
        val asked = context.packageManager
            .getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions.orEmpty()
        return permission in asked &&
            (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || Manifest.permission.MANAGE_EXTERNAL_STORAGE in asked)
    }

    fun allowed(context: Context) = permitted(context) && allFiles()

    fun permitted(context: Context) = context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun allFiles() =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || Environment.isExternalStorageManager()

    /** The phone's page for "all files", which has no dialog; none when it is not needed. */
    fun settings(context: Context): List<Intent> =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || allFiles()) emptyList()
        else listOf(
            Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:${context.packageName}")),
            Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION),
        )
}
