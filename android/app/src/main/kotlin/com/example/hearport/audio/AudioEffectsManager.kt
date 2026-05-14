package com.example.hearport.audio

import android.media.audiofx.AcousticEchoCanceler
import android.media.audiofx.AutomaticGainControl
import android.media.audiofx.NoiseSuppressor

class AudioEffectsManager {

    private var echo: AcousticEchoCanceler? = null
    private var noise: NoiseSuppressor? = null
    private var gain: AutomaticGainControl? = null

    fun enableEffects(audioSessionId: Int, echoCancellationEnabled: Boolean) {

        release()

        if (echoCancellationEnabled && AcousticEchoCanceler.isAvailable()) {

            echo = AcousticEchoCanceler.create(audioSessionId)
            echo?.enabled = true
        }

        if (NoiseSuppressor.isAvailable()) {

            noise = NoiseSuppressor.create(audioSessionId)
            noise?.enabled = true
        }

        if (AutomaticGainControl.isAvailable()) {

            gain = AutomaticGainControl.create(audioSessionId)
            gain?.enabled = true
        }
    }

    fun release() {
        echo?.release()
        noise?.release()
        gain?.release()
        echo = null
        noise = null
        gain = null
    }
}
