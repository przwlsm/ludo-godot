package com.gamestudio.feel

/** The C++ sound engine in feel.cpp. */
internal object NativeSound {
    /** How many numbers voice() takes: four notes (Hz), ring (s), bright, hiss, air, ticks, thud. */
    const val VOICE_SIZE = 10

    /** The most notes tones() holds, three numbers each. */
    const val TONES = 16

    /** Pieces of metal clank() can hit, and the numbers that make one: ten notes (Hz, level, fade), then the noise. */
    const val METALS = 24
    const val METAL_SIZE = 33

    /** Teeth of the comb pluck() can let go. */
    const val TEETH = 24

    init {
        System.loadLibrary("feel")
    }

    external fun start(): Boolean
    external fun stop()
    external fun motion(speed: Float, load: Float, rub: Float, hush: Float)
    external fun strike(strength: Float, pan: Float)
    external fun pop(level: Float, pan: Float, hertz: Float, ring: Float)
    external fun clank(metal: Int, level: Float, pan: Float, later: Float, pitch: Float)
    external fun pluck(tooth: Int, hertz: Float, fade: Float, level: Float, pan: Float, later: Float)
    external fun metal(which: Int, values: FloatArray)
    external fun tones(values: FloatArray)
    external fun voice(values: FloatArray)
    external fun volume(value: Float)
    /** 0 speaker, 1 earphones by cable, 2 Bluetooth. */
    external fun output(kind: Int)
    external fun info(): String
}
