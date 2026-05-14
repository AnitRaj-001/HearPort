package com.example.hearport.audio

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.os.Build
import com.example.hearport.service.AudioForegroundService

enum class InputSource {
    PHONE_MIC,
    EARBUD_MIC
}

class AudioLoopManager(
    private val context: Context
) {

    private var isRunning = false

    private var audioRecord: AudioRecord? = null
    private var audioTrack: AudioTrack? = null

    private var audioThread: Thread? = null

    private val bluetoothRouter =
        BluetoothAudioRouter(context)

    private val effectsManager =
        AudioEffectsManager()

    private var inputSource = InputSource.PHONE_MIC
    private var bluetoothOutputEnabled = true
    private var echoCancellationEnabled = true
    private var monitorVolume = 0.72f
    private var activeOutputRoute = "Bluetooth"

    fun start() {

        if (isRunning) return

        if (bluetoothOutputEnabled) {
            activeOutputRoute =
                if (bluetoothRouter.enableBluetoothOutput()) "Bluetooth" else "Speaker"
        } else {
            bluetoothRouter.useDeviceSpeaker()
            activeOutputRoute = "Speaker"
        }

        startForegroundService()

        val minBuffer = AudioRecord.getMinBufferSize(
            AudioConfig.SAMPLE_RATE,
            AudioConfig.CHANNEL_IN,
            AudioConfig.ENCODING
        )

        val bufferSize =
            minBuffer * AudioConfig.BUFFER_MULTIPLIER

        val record = AudioRecord.Builder()
            .setAudioSource(
                if (echoCancellationEnabled) {
                    MediaRecorder.AudioSource.VOICE_COMMUNICATION
                } else {
                    MediaRecorder.AudioSource.MIC
                }
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioConfig.ENCODING)
                    .setSampleRate(AudioConfig.SAMPLE_RATE)
                    .setChannelMask(AudioConfig.CHANNEL_IN)
                    .build()
            )
            .setBufferSizeInBytes(bufferSize)
            .build()

        preferredInputDevice()?.let { record.setPreferredDevice(it) }

        val track = AudioTrack(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build(),

            AudioFormat.Builder()
                .setEncoding(AudioConfig.ENCODING)
                .setSampleRate(AudioConfig.SAMPLE_RATE)
                .setChannelMask(AudioConfig.CHANNEL_OUT)
                .build(),

            bufferSize,
            AudioTrack.MODE_STREAM,
            AudioManager.AUDIO_SESSION_ID_GENERATE
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            track.setVolume(monitorVolume)
        }

        audioRecord = record
        audioTrack = track

        effectsManager.enableEffects(
            record.audioSessionId,
            echoCancellationEnabled
        )

        record.startRecording()
        track.play()

        isRunning = true

        audioThread = Thread {

            android.os.Process.setThreadPriority(
                android.os.Process.THREAD_PRIORITY_AUDIO
            )

            val buffer = ByteArray(bufferSize)

            while (isRunning) {

                val read = record.read(
                    buffer,
                    0,
                    buffer.size
                )

                if (read > 0) {

                    track.write(
                        buffer,
                        0,
                        read
                    )
                }
            }
        }

        audioThread?.start()
    }

    fun stop() {

        isRunning = false

        try {

            audioThread?.interrupt()
            audioThread = null

            audioRecord?.stop()
            audioRecord?.release()
            audioRecord = null

            audioTrack?.stop()
            audioTrack?.release()
            audioTrack = null

            effectsManager.release()
            bluetoothRouter.disableBluetoothRouting()
            context.stopService(Intent(context, AudioForegroundService::class.java))

        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    fun setInputSource(source: String) {
        inputSource = if (source == "earbud") {
            InputSource.EARBUD_MIC
        } else {
            InputSource.PHONE_MIC
        }

        restartIfRunning()
    }

    fun setBluetoothOutput(enabled: Boolean) {
        bluetoothOutputEnabled = enabled
        restartIfRunning()
    }

    fun setEchoCancellation(enabled: Boolean) {
        echoCancellationEnabled = enabled
        restartIfRunning()
    }

    fun setMonitorVolume(volume: Double) {
        monitorVolume = volume.toFloat().coerceIn(0f, 1f)
        audioTrack?.setVolume(monitorVolume)
    }

    fun state(): Map<String, Any> {
        return mapOf(
            "isRunning" to isRunning,
            "inputSource" to inputSource.channelValue(),
            "actualInput" to actualInputLabel(),
            "outputRoute" to if (isRunning) {
                activeOutputRoute
            } else if (bluetoothOutputEnabled) {
                "Bluetooth"
            } else {
                "Speaker"
            },
            "bluetoothOutputEnabled" to bluetoothOutputEnabled,
            "bluetoothOutputAvailable" to bluetoothRouter.bluetoothOutputAvailable(),
            "earbudMicAvailable" to bluetoothRouter.bluetoothInputAvailable(),
            "echoCancellationEnabled" to echoCancellationEnabled,
            "monitorVolume" to monitorVolume.toDouble()
        )
    }

    private fun restartIfRunning() {
        if (!isRunning) return
        stop()
        start()
    }

    private fun preferredInputDevice() = when (inputSource) {
        InputSource.PHONE_MIC -> bluetoothRouter.phoneMicDevice()
        InputSource.EARBUD_MIC ->
            bluetoothRouter.earbudMicDevice() ?: bluetoothRouter.phoneMicDevice()
    }

    private fun actualInputLabel(): String {
        return when (inputSource) {
            InputSource.PHONE_MIC -> "Phone mic"
            InputSource.EARBUD_MIC ->
                if (bluetoothRouter.bluetoothInputAvailable()) "Earbud mic" else "Phone mic"
        }
    }

    private fun InputSource.channelValue(): String {
        return when (this) {
            InputSource.PHONE_MIC -> "phone"
            InputSource.EARBUD_MIC -> "earbud"
        }
    }

    private fun startForegroundService() {
        val intent = Intent(context, AudioForegroundService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }
}
