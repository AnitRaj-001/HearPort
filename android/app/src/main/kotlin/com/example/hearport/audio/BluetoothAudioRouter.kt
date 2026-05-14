package com.example.hearport.audio

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build

class BluetoothAudioRouter(
    private val context: Context
) {

    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE)
                as AudioManager

    fun enableBluetoothOutput(): Boolean {

        audioManager.mode =
            AudioManager.MODE_IN_COMMUNICATION

        audioManager.isSpeakerphoneOn = false

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {

            val devices = try {
                audioManager.availableCommunicationDevices
            } catch (e: SecurityException) {
                emptyList()
            }

            val bluetoothDevice = devices.firstOrNull { it.isBluetoothDevice() }

            bluetoothDevice?.let {
                audioManager.setCommunicationDevice(it)
            }

            bluetoothDevice != null

        } else {

            audioManager.startBluetoothSco()
            audioManager.isBluetoothScoOn = true
            true
        }
    }

    fun useDeviceSpeaker() {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                audioManager.clearCommunicationDevice()
            } catch (e: SecurityException) {
                e.printStackTrace()
            }
        }

        audioManager.stopBluetoothSco()
        audioManager.isBluetoothScoOn = false
        audioManager.isSpeakerphoneOn = true
    }

    fun disableBluetoothRouting() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                audioManager.clearCommunicationDevice()
            } catch (e: SecurityException) {
                e.printStackTrace()
            }
        }

        audioManager.stopBluetoothSco()
        audioManager.isBluetoothScoOn = false
        audioManager.mode = AudioManager.MODE_NORMAL
    }

    fun phoneMicDevice(): AudioDeviceInfo? {
        return audioManager.getDevices(AudioManager.GET_DEVICES_INPUTS)
            .firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_MIC }
    }

    fun earbudMicDevice(): AudioDeviceInfo? {
        return audioManager.getDevices(AudioManager.GET_DEVICES_INPUTS)
            .firstOrNull { it.isBluetoothDevice() }
    }

    fun bluetoothOutputAvailable(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                audioManager.availableCommunicationDevices.any { it.isBluetoothDevice() }
            } catch (e: SecurityException) {
                false
            }
        } else {
            audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                .any { it.isBluetoothDevice() }
        }
    }

    fun bluetoothInputAvailable(): Boolean {
        return earbudMicDevice() != null
    }

    private fun AudioDeviceInfo.isBluetoothDevice(): Boolean {
        val isStandardBluetooth = type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO ||
                type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP

        val isHearingAid = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            type == AudioDeviceInfo.TYPE_HEARING_AID
        } else {
            false
        }

        val isBle = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                    type == AudioDeviceInfo.TYPE_BLE_SPEAKER
        } else {
            false
        }

        return isStandardBluetooth || isHearingAid || isBle
    }
}
