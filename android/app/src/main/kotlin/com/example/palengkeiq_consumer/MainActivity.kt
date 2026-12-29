package com.example.palengkeiq_consumer

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.palengkeiq.consumer/local_config",
        ).setMethodCallHandler { call, result ->
            if (call.method == "googleWebClientId") {
                result.success(BuildConfig.GOOGLE_WEB_CLIENT_ID)
            } else {
                result.notImplemented()
            }
        }
    }
}
