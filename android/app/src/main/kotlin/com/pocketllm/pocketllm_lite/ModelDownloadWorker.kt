package com.pocketllm.pocketllm_lite

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.ServiceInfo
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.work.ForegroundInfo
import androidx.work.Worker
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/**
 * Downloads one file to a path so the transfer survives the app being closed
 * or killed. WorkManager keeps the job and re-runs it, and a foreground
 * notification keeps it running while the user is elsewhere.
 *
 * It only moves bytes. Dart checks the exact size, the SHA-256 and the GGUF
 * header afterwards and only then moves the file into place, so a damaged or
 * truncated download is never installed.
 *
 * Network rules enforced here: HTTPS only (including every redirect hop), at
 * most five redirects, no credentials. The host of every hop is returned so
 * Dart can record them in the network audit log.
 */
class ModelDownloadWorker(
    private val appContext: Context,
    params: WorkerParameters,
) : Worker(appContext, params) {

    override fun doWork(): Result {
        val url = inputData.getString(KEY_URL) ?: return fail("Missing download address")
        val path = inputData.getString(KEY_PATH) ?: return fail("Missing destination")
        val expected = inputData.getLong(KEY_EXPECTED_SIZE, -1L)
        val title = inputData.getString(KEY_TITLE) ?: "Downloading model"
        if (!url.startsWith("https://")) return fail("Only HTTPS downloads are allowed")

        val file = File(path)
        file.parentFile?.mkdirs()
        setForegroundAsync(foreground(title, 0, true))
        val hops = ArrayList<String>()
        try {
            var existing = if (file.exists()) file.length() else 0L
            if (expected > 0 && existing == expected) {
                // Already downloaded completely in an earlier attempt; let Dart
                // verify checksum/header and finalize without hitting HTTP 416.
                return Result.success(
                    workDataOf(KEY_BYTES to existing, KEY_HOPS to hops.toTypedArray()),
                )
            }
            if (expected > 0 && existing > expected) {
                file.delete()
                existing = 0L
            }
            var connection = open(url, existing, hops)
            var code = connection.responseCode
            if (existing > 0 && code == 416) {
                // Range Not Satisfiable: either the partial file already holds
                // the exact full remote length, or the remote file shrank/changed.
                val contentRange = connection.getHeaderField("Content-Range")
                val remoteTotal = parseContentRangeTotal(contentRange)
                connection.disconnect()
                if (remoteTotal != null && remoteTotal > 0 && existing == remoteTotal) {
                    return Result.success(
                        workDataOf(KEY_BYTES to existing, KEY_HOPS to hops.toTypedArray()),
                    )
                }
                file.delete()
                existing = 0L
                connection = open(url, 0L, hops)
                code = connection.responseCode
            }
            val resumed = existing > 0 && code == HttpURLConnection.HTTP_PARTIAL
            if (!resumed) {
                if (code != HttpURLConnection.HTTP_OK) {
                    connection.disconnect()
                    return if (code in 500..599) Result.retry() else fail("Server returned HTTP $code")
                }
                // Full body: either a fresh download or the server ignored the
                // range. Never append a full body to a fragment.
                existing = 0L
            }
            val remaining = connection.contentLengthLong
            val total = when {
                expected > 0 -> expected
                remaining > 0 -> existing + remaining
                else -> -1L
            }
            var written = existing
            var lastReport = 0L
            connection.inputStream.use { input ->
                FileOutputStream(file, resumed).use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        if (isStopped) {
                            connection.disconnect()
                            return Result.failure(workDataOf(KEY_ERROR to "Cancelled"))
                        }
                        val read = input.read(buffer)
                        if (read < 0) break
                        output.write(buffer, 0, read)
                        written += read
                        val now = System.currentTimeMillis()
                        if (now - lastReport > 700) {
                            lastReport = now
                            setProgressAsync(workDataOf(KEY_BYTES to written, KEY_TOTAL to total))
                            val percent = if (total > 0) (written * 100 / total).toInt() else -1
                            setForegroundAsync(foreground(title, percent, total <= 0))
                        }
                    }
                }
            }
            connection.disconnect()
            return Result.success(
                workDataOf(KEY_BYTES to written, KEY_HOPS to hops.toTypedArray()),
            )
        } catch (e: IOException) {
            // Network drops are normal on a phone. WorkManager retries with
            // backoff and the next attempt resumes from the saved bytes.
            return if (runAttemptCount < MAX_ATTEMPTS) {
                Result.retry()
            } else {
                fail(e.localizedMessage ?: "Network error")
            }
        } catch (e: SecurityException) {
            return fail(e.localizedMessage ?: "Blocked")
        }
    }

    private fun fail(message: String) = Result.failure(workDataOf(KEY_ERROR to message))

    /** Extracts the total byte length from a `Content-Range: bytes */<total>` header. */
    private fun parseContentRangeTotal(header: String?): Long? {
        if (header.isNullOrBlank()) return null
        val slash = header.lastIndexOf('/')
        if (slash < 0 || slash + 1 >= header.length) return null
        return header.substring(slash + 1).trim().toLongOrNull()
    }

    /** Opens [start] and follows up to five HTTPS redirects, recording each host. */
    private fun open(start: String, existing: Long, hops: MutableList<String>): HttpURLConnection {
        var current = start
        repeat(MAX_REDIRECTS + 1) {
            val url = URL(current)
            if (url.protocol != "https") throw SecurityException("Redirect to a non-HTTPS address was refused")
            hops.add(url.host)
            val connection = url.openConnection() as HttpURLConnection
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 30_000
            connection.readTimeout = 60_000
            connection.setRequestProperty("User-Agent", "Blorple")
            if (existing > 0) connection.setRequestProperty("Range", "bytes=$existing-")
            val code = connection.responseCode
            if (code in intArrayOf(301, 302, 303, 307, 308)) {
                val location = connection.getHeaderField("Location")
                connection.disconnect()
                if (location.isNullOrBlank()) throw IOException("Redirect without a location")
                current = URL(url, location).toString()
                return@repeat
            }
            return connection
        }
        throw IOException("Too many redirects")
    }

    private fun foreground(title: String, percent: Int, indeterminate: Boolean): ForegroundInfo {
        val manager = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            manager.getNotificationChannel(CHANNEL_ID) == null
        ) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Model downloads", NotificationManager.IMPORTANCE_LOW),
            )
        }
        val builder = NotificationCompat.Builder(appContext, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(if (percent >= 0) "$percent%" else "Downloading")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (indeterminate || percent < 0) builder.setProgress(0, 0, true) else builder.setProgress(100, percent, false)
        val notification: Notification = builder.build()
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ForegroundInfo(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            ForegroundInfo(NOTIFICATION_ID, notification)
        }
    }

    companion object {
        const val KEY_URL = "url"
        const val KEY_PATH = "path"
        const val KEY_EXPECTED_SIZE = "expectedSize"
        const val KEY_TITLE = "title"
        const val KEY_BYTES = "bytes"
        const val KEY_TOTAL = "total"
        const val KEY_HOPS = "hops"
        const val KEY_ERROR = "error"
        private const val CHANNEL_ID = "pocketllm_model_downloads"
        private const val NOTIFICATION_ID = 4102
        private const val MAX_REDIRECTS = 5
        private const val MAX_ATTEMPTS = 8
    }
}
