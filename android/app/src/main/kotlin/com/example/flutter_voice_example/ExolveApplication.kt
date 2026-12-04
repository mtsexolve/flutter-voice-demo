package com.example.flutter_voice_example

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.app.FlutterApplication
import com.exolve.fluttervoicesdk.call.CallListener
import com.example.flutter_voice_example.MissedCallNotification
import com.exolve.voicesdk.Communicator

const val EXOLVE_APPLICATION = "EXOLVE_APPLICATION"
class ExolveApplication : FlutterApplication() {

    lateinit var missedCallNotification : MissedCallNotification

    override fun onCreate() {
        super.onCreate()
        Log.d(EXOLVE_APPLICATION, "ExolveApplication: OnCreate")

        missedCallNotification = MissedCallNotification(applicationContext)
        CallListener.getInstance().setMissedCallCallback { number ->
            missedCallNotification.showMissedCallNotification(number)
        }

        ContextCompat.registerReceiver(
            this,
            object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    ExolveMessageService().requestToken(context)
                }
            },
            IntentFilter(Communicator.ACTION_TOKEN_REQUEST),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }
}
