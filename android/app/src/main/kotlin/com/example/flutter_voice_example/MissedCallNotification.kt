package com.example.flutter_voice_example

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.ContactsContract.PhoneLookup
import android.util.Log
import java.util.concurrent.Executors



class MissedCallNotification(private val context: Context) {

    private val missedCallsChannelId = "missed_calls_channel"
    private val notificationExecutor = Executors.newSingleThreadExecutor()

    private val intent  = Intent(context, MainActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK
    }

    private val pendingIntent = PendingIntent.getActivity(
        context,
        0,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    init {
        createNotificationChannel()
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            missedCallsChannelId,
            "Missed Calls",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Show notifications about missed calls"
        }
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.createNotificationChannel(channel)
    }

    fun showMissedCallNotification(number: String) = notificationExecutor.execute {
        val caller = lookupContactName(number) ?: number
        val notification = Notification.Builder(context, missedCallsChannelId)
            .setSmallIcon(android.R.drawable.sym_call_missed)
            .setContentText(String.format("Missed call from %s", caller))
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) Notification.CATEGORY_MISSED_CALL else Notification.CATEGORY_CALL)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .build()

        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.notify(1, notification)
    }

    private fun lookupContactName(number: String): String? {
        if (number.isBlank() || context.checkSelfPermission(Manifest.permission.READ_CONTACTS) != PackageManager.PERMISSION_GRANTED) {
            return null
        }

        val uri = PhoneLookup.CONTENT_FILTER_URI.buildUpon().appendPath(number).build()
        return try {
            context.contentResolver.query(uri, arrayOf(PhoneLookup.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0)?.trim()?.takeIf { it.isNotEmpty() } else null
            }
        } catch (error: RuntimeException) {
            Log.w("MissedCallNotification", "Contact lookup failed: ${error.javaClass.simpleName}")
            null
        }
    }
}
