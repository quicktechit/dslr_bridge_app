package com.dslrbridge.dslr_bridge

import android.content.Intent
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // PTP over USB (camera plugged into the phone)
        UsbPtpHandler(this, MethodChannel(messenger, "com.dslrbridge/usb_ptp"))

        // Foreground service that keeps the FTP server alive in the background
        MethodChannel(messenger, "com.dslrbridge/platform").setMethodCallHandler { call, result ->
            when (call.method) {
                "startKeepAlive" -> {
                    val intent = Intent(this, KeepAliveService::class.java).apply {
                        putExtra("title", call.argument<String>("title"))
                        putExtra("text", call.argument<String>("text"))
                    }
                    ContextCompat.startForegroundService(this, intent)
                    result.success(null)
                }
                "stopKeepAlive" -> {
                    stopService(Intent(this, KeepAliveService::class.java))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
