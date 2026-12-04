package com.example.flutter_voice_example

import android.content.Context
import android.util.Log
import com.exolve.fluttervoicesdk.PushProvider
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
const val EXOLVE_MESSAGE_SERVICE = "EXOLVE_MESSAGE_SERVICE"
class ExolveMessageService : FirebaseMessagingService(), MessageService {

    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)
        Log.d(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService(markedLog):FCM OnMessageReceived( messageId = ${message.messageId})" +
                "sender - ${message.senderId} , data = ${message.data}")
        PushProvider.processPushNotification(this, message.data.toString())
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        updateToken(this, token, PushProvider.PushType.FIREBASE)
    }

    override fun requestToken(context: Context) {
        val appContext = context.applicationContext
        FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
            if (!task.isSuccessful) {
                Log.w(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService:FCM: registration token failed", task.exception)
                return@addOnCompleteListener
            }
            updateToken(appContext, task.result, PushProvider.PushType.FIREBASE)
        }
    }

}
