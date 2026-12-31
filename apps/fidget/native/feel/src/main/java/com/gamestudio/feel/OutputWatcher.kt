package com.gamestudio.feel

import android.content.Context
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler
import android.os.Looper

/** Knows whether sound goes to the speaker, to earphones by cable, or to Bluetooth. */
internal class OutputWatcher(context: Context, private val changed: (Int) -> Unit) : AudioDeviceCallback() {
    private val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    @Volatile
    var kind = SPEAKER
        private set

    /** Registering reports the devices already connected, so this also sets the first value. */
    fun start() = manager.registerAudioDeviceCallback(this, Handler(Looper.getMainLooper()))

    fun stop() = manager.unregisterAudioDeviceCallback(this)

    override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) = look()

    override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) = look()

    private fun look() {
        val types = manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).map { it.type }
        kind = when {
            types.any { it in CABLE } -> EARPHONES
            types.any { it in WIRELESS } -> BLUETOOTH
            else -> SPEAKER
        }
        changed(kind)
    }

    companion object {
        const val SPEAKER = 0
        const val EARPHONES = 1
        const val BLUETOOTH = 2
        private val CABLE = setOf(
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_USB_HEADSET,
        )
        private val WIRELESS = setOf(AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLE_HEADSET)
    }
}
