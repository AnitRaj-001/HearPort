package com.example.hearport

import com.example.hearport.audio.AudioLoopManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "hearport/audio"

    private lateinit var audioLoopManager: AudioLoopManager

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        audioLoopManager = AudioLoopManager(this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startAudioLoop" -> {
                    audioLoopManager.start()
                    result.success(audioLoopManager.state())
                }

                "stopAudioLoop" -> {
                    audioLoopManager.stop()
                    result.success(audioLoopManager.state())
                }

                "setInputSource" -> {
                    audioLoopManager.setInputSource(call.argument<String>("source") ?: "phone")
                    result.success(audioLoopManager.state())
                }

                "setBluetoothOutput" -> {
                    audioLoopManager.setBluetoothOutput(call.argument<Boolean>("enabled") ?: true)
                    result.success(audioLoopManager.state())
                }

                "setEchoCancellation" -> {
                    audioLoopManager.setEchoCancellation(call.argument<Boolean>("enabled") ?: true)
                    result.success(audioLoopManager.state())
                }

                "setMonitorVolume" -> {
                    audioLoopManager.setMonitorVolume(call.argument<Double>("volume") ?: 0.72)
                    result.success(audioLoopManager.state())
                }

                "getAudioState" -> {
                    result.success(audioLoopManager.state())
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
