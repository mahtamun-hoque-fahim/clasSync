package com.classync.classync

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/**
 * In-app update: downloads a release APK from GitHub into the cache and hands
 * it to Android's package installer, which asks the user to confirm. Android
 * never lets a sideloaded app replace itself silently.
 */
object AppUpdate {
    fun version(activity: Activity): String =
        activity.packageManager.getPackageInfo(activity.packageName, 0).versionName ?: "0"

    /** Downloads [url] and opens the installer; replies "installing",
     *  "needs_permission" (the install-unknown-apps screen was opened), or an
     *  error. */
    fun install(activity: Activity, url: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !activity.packageManager.canRequestPackageInstalls()
        ) {
            activity.startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES)
                    .setData(Uri.parse("package:${activity.packageName}"))
            )
            result.success("needs_permission")
            return
        }
        val main = Handler(Looper.getMainLooper())
        Thread {
            try {
                val dir = File(activity.cacheDir, "updates").apply { mkdirs() }
                val apk = File(dir, "ClasSync.apk")
                // GitHub answers with a redirect to its asset host; both are
                // https, so HttpURLConnection follows it on its own.
                val conn = URL(url).openConnection() as HttpURLConnection
                conn.connectTimeout = 15_000
                conn.readTimeout = 60_000
                if (conn.responseCode != 200) error("HTTP ${conn.responseCode}")
                conn.inputStream.use { input -> apk.outputStream().use { input.copyTo(it) } }
                val uri = FileProvider.getUriForFile(
                    activity, "${activity.packageName}.updates", apk
                )
                main.post {
                    activity.startActivity(
                        Intent(Intent.ACTION_VIEW)
                            .setDataAndType(uri, "application/vnd.android.package-archive")
                            .addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_ACTIVITY_NEW_TASK
                            )
                    )
                    result.success("installing")
                }
            } catch (e: Exception) {
                main.post { result.error("download_failed", e.message, null) }
            }
        }.start()
    }
}
