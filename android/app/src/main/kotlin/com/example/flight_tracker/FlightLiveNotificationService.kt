package com.example.flight_tracker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.drawable.Icon
import android.os.Build
import android.os.IBinder

/**
 * Android Foreground Service displaying a persistent, low-noise Flighty-style
 * ongoing telemetry notification card on the lock screen and notification shade (M11).
 */
class FlightLiveNotificationService : Service() {

    companion object {
        const val CHANNEL_ID = "flight_tracker_live_telemetry"
        const val NOTIFICATION_ID = 4101

        const val ACTION_START_OR_UPDATE = "com.example.flight_tracker.action.LIVE_UPDATE"
        const val ACTION_STOP = "com.example.flight_tracker.action.LIVE_STOP"

        const val EXTRA_DESIGNATOR = "designator"
        const val EXTRA_ROUTE = "routeLabel"
        const val EXTRA_PILL = "pillLabel"
        const val EXTRA_PRIMARY = "primary"
        const val EXTRA_SECONDARY = "secondary"
        const val EXTRA_TERTIARY = "tertiary"
        const val EXTRA_PROGRESS = "progressFraction"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        ensureChannel()

        val designator = intent?.getStringExtra(EXTRA_DESIGNATOR).orEmpty()
        val route = intent?.getStringExtra(EXTRA_ROUTE).orEmpty()
        val pill = intent?.getStringExtra(EXTRA_PILL).orEmpty()
        val primary = intent?.getStringExtra(EXTRA_PRIMARY).orEmpty()
        val secondary = intent?.getStringExtra(EXTRA_SECONDARY).orEmpty()
        val tertiary = intent?.getStringExtra(EXTRA_TERTIARY).orEmpty()
        val progress = intent?.getDoubleExtra(EXTRA_PROGRESS, 0.0) ?: 0.0

        val title = listOf(designator, route)
            .filter { it.isNotBlank() }
            .joinToString(" · ")
            .ifBlank { "Flight Tracker" }

        val summaryLine = listOf(pill, primary, secondary)
            .filter { it.isNotBlank() }
            .joinToString(" · ")

        val expandedBody = listOf(pill, primary, secondary, tertiary)
            .filter { it.isNotBlank() }
            .joinToString("\n")

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            this.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val stopIntent = Intent(this, FlightLiveNotificationService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val progressUnits = (progress.coerceIn(0.0, 1.0) * 1000.0).toInt()
        val stopAction = Notification.Action.Builder(
            null as Icon?,
            "Stop",
            stopPendingIntent,
        ).build()

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(summaryLine)
            .setSubText(pill)
            .setStyle(Notification.BigTextStyle().bigText(expandedBody))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_PROGRESS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setProgress(1000, progressUnits, false)
            .setContentIntent(contentPendingIntent)
            .addAction(stopAction)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        return START_STICKY
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Live Flight Telemetry",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Ongoing flight countdown, gate, and dead-reckoning progress."
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }
}
