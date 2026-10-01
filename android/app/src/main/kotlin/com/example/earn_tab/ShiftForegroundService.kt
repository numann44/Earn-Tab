package com.example.earn_tab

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
import java.util.Locale
import java.util.Timer
import java.util.TimerTask

class ShiftForegroundService : Service() {
    private var timer: Timer? = null
    private var startTimeMillis: Long = 0
    private var hourlyRate: Double = 0.0
    private var isTr: Boolean = false
    private var currencySymbol: String = "$"

    companion object {
        const val NOTIFICATION_ID = 888
        const val CHANNEL_ID = "active_shift_timer"
        const val CHANNEL_NAME = "Active Shift Timer"
        const val START_SERVICE = "START_SERVICE"
        const val STOP_SERVICE = "STOP_SERVICE"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        if (action == START_SERVICE) {
            startTimeMillis = intent.getLongExtra("startTimeMillis", System.currentTimeMillis())
            hourlyRate = intent.getDoubleExtra("hourlyRate", 0.0)
            isTr = intent.getBooleanExtra("isTr", false)
            currencySymbol = intent.getStringExtra("currencySymbol") ?: "$"

            startForegroundService()
        } else if (action == STOP_SERVICE) {
            stopForegroundService()
        }
        return START_STICKY
    }

    private fun startForegroundService() {
        createNotificationChannel()

        // Build initial notification
        val notification = buildNotification("00:00:00", 0.0)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_NONE)
            }
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        // Start timer to update notification every second
        timer?.cancel()
        timer = Timer()
        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() {
                val elapsedMillis = System.currentTimeMillis() - startTimeMillis
                val elapsedSeconds = elapsedMillis / 1000

                val hours = elapsedSeconds / 3600
                val minutes = (elapsedSeconds % 3600) / 60
                val seconds = elapsedSeconds % 60

                val timeString = String.format(Locale.US, "%02d:%02d:%02d", hours, minutes, seconds)
                val earned = (hourlyRate / 3600.0) * elapsedSeconds

                updateNotification(timeString, earned)
            }
        }, 1000, 1000)
    }

    private fun updateNotification(timeString: String, earned: Double) {
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val notification = buildNotification(timeString, earned)
        notificationManager.notify(NOTIFICATION_ID, notification)
    }

    private fun buildNotification(timeString: String, earned: Double): Notification {
        val notificationIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this, 0, notificationIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val title = if (isTr) "Aktif Vardiya: $timeString" else "Shift Active: $timeString"
        val earnedFormatted = String.format(Locale.US, "%.2f", earned)
        val body = if (isTr) {
            "Kazanç: $earnedFormatted $currencySymbol | Uygulamaya dönmek için dokunun."
        } else {
            "Earned: $currencySymbol$earnedFormatted | Tap to return to app."
        }

        // Use standard app icon or fallback
        val iconRes = resources.getIdentifier("ic_launcher", "mipmap", packageName)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(if (iconRes != 0) iconRes else android.R.drawable.ic_media_play)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun stopForegroundService() {
        timer?.cancel()
        timer = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows a live timer of your active shift"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
        }
    }

    override fun onDestroy() {
        stopForegroundService()
        super.onDestroy()
    }
}
