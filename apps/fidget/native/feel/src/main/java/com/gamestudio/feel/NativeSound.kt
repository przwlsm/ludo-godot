package com.gamestudio.feel

/** The C++ sound engine in feel.cpp. */
internal object NativeSound {
    /** How many numbers voice() takes: four notes (Hz), ring (s), bright, hiss, air, ticks, thud. */
    const val VOICE_SIZE = 10

    init {
        System.loadLibrary("feel")
    }

    external fun start(): Boolean
    external fun stop()
    external fun motion(speed: Float, load: Float, rub: Float, hush: Float)
    external fun strike(strength: Float, pan: Float)
    external fun pop(level: Float, pan: Float, hertz: Float, ring: Float)
    external fun voice(values: FloatArray)
    external fun volume(value: Float)
    /** 0 speaker, 1 earphones by cable, 2 Bluetooth. */
    external fun output(kind: Int)
    external fun info(): String
}
