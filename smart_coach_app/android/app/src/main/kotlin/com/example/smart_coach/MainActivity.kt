package com.example.smart_coach

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "emergency_channel"

    private var pressCount = 0
    private var lastPressTime = 0L

    private lateinit var channel: MethodChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {

        if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {

            val currentTime = System.currentTimeMillis()

            if (currentTime - lastPressTime < 2000) {
                pressCount++
            } else {
                pressCount = 1
            }

            lastPressTime = currentTime

            if (pressCount == 3) {
                triggerEmergency()
                pressCount = 0
            }
        }

        return super.onKeyDown(keyCode, event)
    }

    private fun triggerEmergency() {
        runOnUiThread {
            channel.invokeMethod("trigger_alert", null)
        }
    }
}