package com.sparely.sparely

import android.app.Activity
import android.content.Context
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.IsoDep
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Sparely's HCE AID (F0 = proprietary, then ASCII "SPARELY").
 * Must match apduservice.xml's aid-filter exactly.
 */
private val SPARELY_AID = byteArrayOf(
    0xF0.toByte(), 0x53, 0x50, 0x41, 0x52, 0x45, 0x4C, 0x59,
)

private fun buildSelectApdu(aid: ByteArray): ByteArray {
    return byteArrayOf(0x00, 0xA4.toByte(), 0x04, 0x00, aid.size.toByte()) + aid
}

class MainActivity : FlutterActivity(), NfcAdapter.ReaderCallback {

    private var readerChannel: MethodChannel? = null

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

        // Reader mode: this device acts as the register, reading a
        // nearby phone's tap token. Dev/test tool only — Phase 6
        // builds the real POS on top of this same mechanism.
        readerChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sparely/nfc_reader",
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                val adapter = NfcAdapter.getDefaultAdapter(this)
                when (call.method) {
                    "isNfcAvailable" -> {
                        result.success(adapter != null && adapter.isEnabled)
                    }
                    "startReading" -> {
                        if (adapter == null) {
                            result.error("NO_NFC", "No NFC adapter on this device.", null)
                        } else {
                            val flags = NfcAdapter.FLAG_READER_NFC_A or
                                NfcAdapter.FLAG_READER_NFC_B or
                                NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK
                            adapter.enableReaderMode(this, this, flags, Bundle())
                            result.success(null)
                        }
                    }
                    "stopReading" -> {
                        adapter?.disableReaderMode(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    /** Runs on a binder thread, not the UI thread. */
    override fun onTagDiscovered(tag: Tag?) {
        val isoDep = tag?.let { IsoDep.get(it) } ?: return
        try {
            isoDep.connect()
            isoDep.timeout = 3000
            val response = isoDep.transceive(buildSelectApdu(SPARELY_AID))
            if (response.size < 2) return
            val status = response.copyOfRange(response.size - 2, response.size)
            if (status[0] != 0x90.toByte() || status[1] != 0x00.toByte()) return
            val token = String(response.copyOfRange(0, response.size - 2), Charsets.UTF_8)
            runOnUiThread {
                readerChannel?.invokeMethod("onTagRead", mapOf("token" to token))
            }
        } catch (_: Exception) {
            // Tag moved away mid-exchange, or it wasn't a Sparely
            // phone; nothing to report.
        } finally {
            try {
                isoDep.close()
            } catch (_: Exception) {
                // Already closed.
            }
        }
    }

    override fun onPause() {
        super.onPause()
        NfcAdapter.getDefaultAdapter(this)?.disableReaderMode(this as Activity)
    }
}
