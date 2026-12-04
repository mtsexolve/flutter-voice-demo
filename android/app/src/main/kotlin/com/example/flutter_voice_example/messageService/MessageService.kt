package com.example.flutter_voice_example

import android.content.Context
import android.content.Intent
import android.util.Log
import com.exolve.fluttervoicesdk.PushProvider

const val MESSAGE_SERVICE = "MESSAGE_SERVICE"
const val TOKEN_PREFERENCES_KEY = "flutter.TOKEN_PREFERENCES_KEY"
const val FLUTTER_PREFERENCES = "FlutterSharedPreferences"

interface MessageService {
    fun enableMessageService(context: Context) = requestToken(context)

    fun requestToken(context: Context)

    fun updateToken(context: Context, token: String?, pushType: PushProvider.PushType) {
        if (token.isNullOrEmpty()) return

        val appContext = context.applicationContext
        Log.d(MESSAGE_SERVICE, "store token")
        val preferences = appContext.getSharedPreferences(FLUTTER_PREFERENCES, Context.MODE_PRIVATE)
        preferences.edit().putString(TOKEN_PREFERENCES_KEY, token).apply()

        Log.d(MESSAGE_SERVICE, "broadcast token")
        val intent = Intent("com.exolve.demoapp.pushtoken")
        intent.putExtra("token", token)
        intent.setPackage(appContext.packageName)
        appContext.sendBroadcast(intent)
        PushProvider.setPushToken(appContext, token, pushType)
    }

}
