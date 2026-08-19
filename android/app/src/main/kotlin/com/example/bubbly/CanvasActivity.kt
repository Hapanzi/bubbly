package com.example.bubbly

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

class CanvasActivity : FlutterActivity() {

    companion object {
        var isOpen = false
        private var instance: WeakReference<CanvasActivity>? = null

        fun sendToBackground() {
            instance?.get()?.moveTaskToBack(true)
        }
    }

    override fun getInitialRoute() = "/canvas"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.bubbly/app")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "stopBubbleService" -> {
                        stopService(Intent(this, BubbleService::class.java))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        isOpen = true
        instance = WeakReference(this)
    }

    override fun onPause() {
        super.onPause()
        isOpen = false
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
    }
}
