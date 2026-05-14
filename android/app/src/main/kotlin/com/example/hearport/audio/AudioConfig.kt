package com.example.hearport.audio

object AudioConfig {

    const val SAMPLE_RATE = 44100

    const val CHANNEL_IN =
        android.media.AudioFormat.CHANNEL_IN_MONO

    const val CHANNEL_OUT =
        android.media.AudioFormat.CHANNEL_OUT_MONO

    const val ENCODING =
        android.media.AudioFormat.ENCODING_PCM_16BIT

    const val BUFFER_MULTIPLIER = 4
}
