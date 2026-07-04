package com.sparely.sparely

import android.content.Context
import android.nfc.NfcAdapter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sparely/hce",
        ).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(
                SparelyHceService.PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            when (call.method) {
                "setTapToken" -> {
                    prefs.edit()
                        .putString(
                            SparelyHceService.KEY_TOKEN,
                            call.argument<String>("token"),
                        )
                        .apply()
                    result.success(null)
                }
                "clearTapToken" -> {
                    prefs.edit().remove(SparelyHceService.KEY_TOKEN).apply()
                    result.success(null)
                }
                "isNfcAvailable" -> {
                    val adapter = NfcAdapter.getDefaultAdapter(this)
                    result.success(adapter != null && adapter.isEnabled)
                }
                else -> result.notImplemented()
            }
        }
    }
}
