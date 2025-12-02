package com.medicalscribe

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager
import io.flutter.embedding.engine.FlutterEngine

class CallReceiver : BroadcastReceiver() {
    companion object {
        var onCallStateChanged: ((String) -> Unit)? = null
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == TelephonyManager.ACTION_PHONE_STATE_CHANGED) {
            val state = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
            when (state) {
                TelephonyManager.EXTRA_STATE_IDLE -> {
                    onCallStateChanged?.invoke("disconnected")
                }
                TelephonyManager.EXTRA_STATE_RINGING -> {
                    onCallStateChanged?.invoke("incoming")
                }
                TelephonyManager.EXTRA_STATE_OFFHOOK -> {
                    onCallStateChanged?.invoke("connected")
                }
            }
        }
    }
}
