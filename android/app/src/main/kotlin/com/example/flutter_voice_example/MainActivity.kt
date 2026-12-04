package com.example.flutter_voice_example

import android.content.Intent
import android.os.Bundle
import android.util.Log
import com.exolve.fluttervoicesdk.PushProvider
import com.exolve.fluttervoicesdk.communicator.CallClientWrapper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "flutter_voice_example/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openPhoneAccountSettings" -> {
                        try {
                            startActivity(Intent("android.telecom.action.CHANGE_PHONE_ACCOUNTS"))
                            result.success(null)
                        } catch (error: Exception) {
                            Log.w("MainActivity", "Failed to open phone account settings", error)
                            result.error("settings_unavailable", error.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d("MainActivity", "MainActivity: onCreate")
        ExolveMessageService().enableMessageService(this)
        PushProvider.processCallIntent(this, intent)
    }

    override fun onResume() {
        super.onResume()
        Log.d("MainActivity", "MainActivity: onResume")
        CallClientWrapper.setAppInForeground()
    }

    override fun onPause() {
        super.onPause()
        Log.d("MainActivity", "MainActivity: onPause")
        CallClientWrapper.setAppInBackground()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        Log.d("MainActivity", "MainActivity: onNewIntent")
        PushProvider.processCallIntent(this, intent)
    }

}
