package com.example.flutter_voice_example

import com.huawei.agconnect.AGConnectOptionsBuilder
import com.huawei.hms.aaid.HmsInstanceId
import com.huawei.hms.push.HmsMessageService
import com.huawei.hms.push.HmsMessaging
import com.huawei.hms.push.RemoteMessage
import android.content.Context
import android.util.Log
import com.exolve.fluttervoicesdk.PushProvider

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

const val EXOLVE_MESSAGE_SERVICE = "EXOLVE_MESSAGE_SERVICE"

class ExolveMessageService : HmsMessageService(), MessageService {

    override fun onMessageReceived(p0: RemoteMessage?) {
        super.onMessageReceived(p0)
        Log.d(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService(markedLog):HMS OnMessageReceived( messageId = ${p0?.messageId})" +
                "messageType - ${p0?.messageType} , data = ${p0?.data}")
        PushProvider.processPushNotification(this, p0?.data.toString())
    }

    override fun onNewToken(token: String?) {
        super.onNewToken(token)
        updateToken(this, token, PushProvider.PushType.HMS)
    }

    override fun enableMessageService(context: Context) {
        val appContext = context.applicationContext
        CoroutineScope(Dispatchers.IO).launch {
            HmsMessaging.getInstance(appContext).turnOnPush().addOnCompleteListener { task ->
                if (task.isSuccessful) {
                    Log.i(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService:HMS enableMessageService is successfully.")
                } else {
                    Log.w(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService:HMS enableMessageService is failed", task.exception)
                }
            }
            fetchToken(appContext)
        }
    }

    override fun requestToken(context: Context) {
        val appContext = context.applicationContext
        CoroutineScope(Dispatchers.IO).launch {
            fetchToken(appContext)
        }
    }

    private fun fetchToken(context: Context) {
        try {
            val appId = AGConnectOptionsBuilder().build(context).getString("client/app_id")
            val token = HmsInstanceId.getInstance(context).getToken(appId, HmsMessaging.DEFAULT_TOKEN_SCOPE)
            updateToken(context, token, PushProvider.PushType.HMS)
        } catch (e: Exception) {
            Log.w(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService:HMS getToken failed", e)
        }
    }

    override fun onTokenError(p0: java.lang.Exception?) {
        super.onTokenError(p0)
        Log.d(EXOLVE_MESSAGE_SERVICE, "ExolveMessageService:HMS tokenError: token  message: ${p0?.message}")
    }

}
