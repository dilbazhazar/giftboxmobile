package com.dropgiftbox

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    /**
     * FCM will not create this channel for us. It looks for the id the server
     * names, and when the device has no such channel it falls back to one of
     * its own, labelled "Miscellaneous". The notification still arrives — it
     * just lands somewhere the user cannot reasonably turn off or tune.
     *
     * Doing it here is enough: a device is only ever pushed to after it has
     * registered a token, and it can only register one after this activity
     * has run at least once.
     */
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.notification_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = getString(R.string.notification_channel_description)
        }

        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }

    private companion object {
        /** Must match the channel id in FirebasePushSender.cs. */
        const val CHANNEL_ID = "giftbox_default"
    }
}
