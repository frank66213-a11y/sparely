package com.sparely.sparely

import android.content.Context
import android.nfc.cardemulation.HostApduService
import android.os.Bundle

/**
 * Answers NFC readers that select Sparely's AID with the current tap
 * token. The token is written to SharedPreferences by the Flutter
 * side (MainActivity's method channel) while the Tap to Pay screen is
 * open, and cleared when it closes — so the phone only identifies
 * itself while the customer is deliberately presenting it.
 */
class SparelyHceService : HostApduService() {

    companion object {
        const val PREFS_NAME = "sparely_hce"
        const val KEY_TOKEN = "tap_token"

        private val STATUS_OK = byteArrayOf(0x90.toByte(), 0x00)
        private val STATUS_NOT_FOUND = byteArrayOf(0x6A.toByte(), 0x82.toByte())

        private const val SELECT_CLA = 0x00.toByte()
        private const val SELECT_INS = 0xA4.toByte()
    }

    override fun processCommandApdu(commandApdu: ByteArray?, extras: Bundle?): ByteArray {
        if (commandApdu == null || commandApdu.size < 2) return STATUS_NOT_FOUND

        // The reader opens the conversation with SELECT AID; anything
        // else is outside our tiny protocol.
        if (commandApdu[0] == SELECT_CLA && commandApdu[1] == SELECT_INS) {
            val token = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_TOKEN, null)
                ?: return STATUS_NOT_FOUND
            return token.toByteArray(Charsets.UTF_8) + STATUS_OK
        }
        return STATUS_NOT_FOUND
    }

    override fun onDeactivated(reason: Int) = Unit
}
