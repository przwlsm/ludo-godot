package com.gamestudio.feel

import android.provider.Settings
import android.view.Surface
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot

/** What GDScript sees as Engine.get_singleton("Feel"). Everything stops while the game is in the background. */
class FeelPlugin(godot: Godot) : GodotPlugin(godot) {
    private var motion: MotionReader? = null
    private var output: OutputWatcher? = null
    private var active = false

    override fun getPluginName() = "Feel"

    /** Starts sound and sensors; false when the sound stream could not open. */
    @UsedByGodot
    fun start(): Boolean {
        val context = activity?.applicationContext ?: return false
        if (motion == null) motion = MotionReader(context)
        if (output == null) output = OutputWatcher(context, NativeSound::output)
        active = true
        return wake()
    }

    @UsedByGodot
    fun stop() {
        if (active) rest()
        active = false
    }

    @UsedByGodot
    fun sensors(): String = motion?.available() ?: ""

    /** See MotionReader.read(). Axes follow the picture on the screen, however the device is held. */
    @UsedByGodot
    fun readMotion(): FloatArray = motion?.read(quarterTurns()) ?: FloatArray(0)

    /** The toy's motion, which the sound follows. See Motion in toy_synth.h. */
    @UsedByGodot
    fun soundMotion(speed: Float, load: Float, rub: Float, hush: Float) = NativeSound.motion(
        finite(speed, -1000f, 1000f), finite(load, 0f, 10f), finite(rub, 0f, 1f), finite(hush, 0f, 1f),
    )

    @UsedByGodot
    fun strike(strength: Float, pan: Float) = NativeSound.strike(finite(strength, 0f, 1f), finite(pan, -1f, 1f))

    /** Soft rubber snapping through: its note (Hz) and how long it rings (s). See Pop in toy_synth.h. */
    @UsedByGodot
    fun pop(level: Float, pan: Float, hertz: Float, ring: Float) = NativeSound.pop(
        finite(level, 0f, 1f), finite(pan, -1f, 1f), finite(hertz, 60f, 4000f), finite(ring, 0.002f, 0.5f),
    )

    /** The material's sound. See Voice in toy_synth.h. */
    @UsedByGodot
    fun voice(values: FloatArray) {
        if (values.size != NativeSound.VOICE_SIZE || values.any { !it.isFinite() }) return
        val safe = FloatArray(values.size) { i ->
            when {
                i < 4 -> values[i].coerceIn(40f, 18_000f)
                i == 4 -> values[i].coerceIn(0.005f, 3f)
                else -> values[i].coerceIn(0f, 2f)
            }
        }
        NativeSound.voice(safe)
    }

    @UsedByGodot
    fun volume(value: Float) = NativeSound.volume(finite(value, 0f, 1f))

    /** 0 speaker, 1 earphones by cable, 2 Bluetooth. */
    @UsedByGodot
    fun output(): Int = output?.kind ?: OutputWatcher.SPEAKER

    /** False when the player switched all vibration off in the phone's own settings. */
    @UsedByGodot
    fun vibrationAllowed(): Boolean {
        val resolver = activity?.contentResolver ?: return true
        return Settings.System.getInt(resolver, "vibrate_on", 1) != 0
    }

    @UsedByGodot
    fun soundInfo(): String = NativeSound.info()

    override fun onMainPause() {
        super.onMainPause()
        if (active) rest()
    }

    override fun onMainResume() {
        super.onMainResume()
        if (active) wake()
    }

    override fun onMainDestroy() {
        stop()
        super.onMainDestroy()
    }

    private fun wake(): Boolean {
        motion?.start()
        output?.start()
        return NativeSound.start()
    }

    private fun rest() {
        motion?.stop()
        output?.stop()
        NativeSound.stop()
    }

    /** How far the picture is turned against the device's own axes, in quarter turns. */
    private fun quarterTurns(): Int {
        @Suppress("DEPRECATION")
        return when (activity?.windowManager?.defaultDisplay?.rotation) {
            Surface.ROTATION_90 -> 1
            Surface.ROTATION_180 -> 2
            Surface.ROTATION_270 -> 3
            else -> 0
        }
    }

    private fun finite(value: Float, least: Float, most: Float) = if (value.isFinite()) value.coerceIn(least, most) else least
}
