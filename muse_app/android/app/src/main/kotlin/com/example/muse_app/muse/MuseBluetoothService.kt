package com.example.muse_app.muse

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.example.muse_app.MainActivity
import com.example.muse_app.R
import com.example.muse_app.utils.DuxMuseLogger as MuseLogger

class MuseBluetoothService : Service() {
    
    companion object {
        private const val TAG = "MuseBluetoothService"
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_ID = "muse_bluetooth"
        
        fun startService(context: Context) {
            context.startForegroundService(Intent(context, MuseBluetoothService::class.java))
        }
        
        fun stopService(context: Context) {
            context.stopService(Intent(context, MuseBluetoothService::class.java))
        }
    }
    
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForeground(NOTIFICATION_ID, createNotification())
        return START_STICKY
    }
    
    override fun onBind(intent: Intent?): IBinder? = null
    
    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Muse Bluetooth",
            NotificationManager.IMPORTANCE_LOW
        )
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
            .createNotificationChannel(channel)
    }
    
    private fun createNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Muse Connected")
            .setContentText("Maintaining Bluetooth connection")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }
}
