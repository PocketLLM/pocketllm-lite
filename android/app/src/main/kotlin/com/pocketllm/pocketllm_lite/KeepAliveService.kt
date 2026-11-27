package com.pocketllm.pocketllm_lite

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * Keeps the app process alive while a model download or a long generation is
 * running, so Android does not kill it when the user switches to another app.
 *
 * It does no work itself. Dart keeps doing the download or inference; this
 * service only holds the foreground notification that makes the process a
 * high-priority one. The notification shows what is running and has a Stop
 * action only through the app, never a hidden one.
 */
class KeepAliveService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "PocketLLM Lite"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: "Working in the background"
        val progress = intent?.getIntExtra(EXTRA_PROGRESS, -1) ?: -1
        val kind = intent?.getStringExtra(EXTRA_KIND) ?: KIND_DOWNLOAD
        ensureChannel()
        val notification = buildNotification(title, text, progress)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // A reply is short work with no data transfer, so on Android 14 and
            // newer it uses the short-service type (no extra permission, ends
            // after about three minutes). Downloads use the data-sync type.
            val type = if (kind == KIND_REPLY && Build.VERSION.SDK_INT >= 34) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE
            } else {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            }
            startForeground(NOTIFICATION_ID, notification, type)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        // If the process is killed there is nothing to resume here. Dart
        // resumes downloads itself when the user retries.
        return START_NOT_STICKY
    }

    private fun buildNotification(title: String, text: String, progress: Int): Notification {
        val openApp = packageManager.getLaunchIntentForPackage(packageName)
        val pending = PendingIntent.getActivity(
            this,
            0,
            openApp,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(pending)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        if (progress in 0..100) {
            builder.setProgress(100, progress, false)
        } else {
            builder.setProgress(0, 0, true)
        }
        return builder.build()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Downloads and long tasks",
            NotificationManager.IMPORTANCE_LOW,
        )
        channel.description = "Shown while a model downloads or a long reply is generated."
        manager.createNotificationChannel(channel)
    }

    @Suppress("DEPRECATION")
    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            stopForeground(true)
        }
    }

    companion object {
        const val ACTION_STOP = "com.pocketllm.pocketllm_lite.KEEP_ALIVE_STOP"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        const val EXTRA_PROGRESS = "progress"
        const val EXTRA_KIND = "kind"
        const val KIND_DOWNLOAD = "download"
        const val KIND_REPLY = "reply"
        private const val CHANNEL_ID = "pocketllm_keep_alive"
        private const val NOTIFICATION_ID = 4101

        fun start(context: Context, title: String, text: String, progress: Int, kind: String) {
            val intent = Intent(context, KeepAliveService::class.java)
                .putExtra(EXTRA_KIND, kind)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text)
                .putExtra(EXTRA_PROGRESS, progress)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, KeepAliveService::class.java))
        }
    }
}
