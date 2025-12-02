package com.example.medical_transcription_app

import android.Manifest
import android.content.Context
import android.content.IntentFilter
import android.media.MediaRecorder
import android.os.Build
import android.telephony.TelephonyManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val CALLS_CHANNEL = "com.medicalscribe/calls"
    private val RECORDING_CHANNEL = "com.medicalscribe/recording"
    private var callReceiver: CallReceiver? = null
    private var mediaRecorder: MediaRecorder? = null
    private val audioBuffer = mutableListOf<ByteArray>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CALLS_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startCallMonitoring" -> {
                    startCallMonitoring()
                    result.success(null)
                }
                "stopCallMonitoring" -> {
                    stopCallMonitoring()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, RECORDING_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkMicrophonePermission" -> {
                    val hasPermission = ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.RECORD_AUDIO
                    ) == PackageManager.PERMISSION_GRANTED
                    result.success(hasPermission)
                }
                "startRecording" -> {
                    val outputPath = call.argument<String>("outputPath")
                    val sampleRate = call.argument<Int>("sampleRate") ?: 44100
                    if (outputPath != null) {
                        startRecording(outputPath, sampleRate)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "outputPath is required", null)
                    }
                }
                "stopRecording" -> {
                    stopRecording()
                    result.success(null)
                }
                "pauseRecording" -> {
                    pauseRecording()
                    result.success(null)
                }
                "resumeRecording" -> {
                    resumeRecording()
                    result.success(null)
                }
                "getAudioChunk" -> {
                    val chunk = getAudioChunk()
                    result.success(chunk)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startRecording(outputPath: String, sampleRate: Int) {
        try {
            if (mediaRecorder != null) {
                return
            }

            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }

            mediaRecorder?.apply {
                setAudioSource(MediaRecorder.AudioSource.MIC)
                setOutputFormat(MediaRecorder.OutputFormat.THREE_GPP)
                setAudioEncoder(MediaRecorder.AudioEncoder.AMR_NB)
                setAudioSamplingRate(sampleRate)
                setAudioEncodingBitRate(128000)
                setOutputFile(outputPath)
                prepare()
                start()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun stopRecording() {
        try {
            mediaRecorder?.apply {
                stop()
                release()
            }
            mediaRecorder = null
            audioBuffer.clear()
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun pauseRecording() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                mediaRecorder?.pause()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun resumeRecording() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                mediaRecorder?.resume()
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun getAudioChunk(): ByteArray {
        return if (audioBuffer.isNotEmpty()) {
            audioBuffer.removeAt(0)
        } else {
            ByteArray(0)
        }
    }

    private fun startCallMonitoring() {
        callReceiver = CallReceiver()
        CallReceiver.onCallStateChanged = { state ->
            val channel = MethodChannel(flutterEngine!!.dartExecutor.binaryMessenger, CALLS_CHANNEL)
            channel.invokeMethod("callStateChanged", state)
        }

        val filter = IntentFilter(TelephonyManager.ACTION_PHONE_STATE_CHANGED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            registerReceiver(callReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(callReceiver, filter)
        }
    }

    private fun stopCallMonitoring() {
        callReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (e: Exception) {
                e.printStackTrace()
            }
            CallReceiver.onCallStateChanged = null
        }
    }

    override fun onDestroy() {
        stopCallMonitoring()
        stopRecording()
        super.onDestroy()
    }
}

