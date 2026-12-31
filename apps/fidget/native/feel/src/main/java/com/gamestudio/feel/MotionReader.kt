package com.gamestudio.feel

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.HandlerThread

/**
 * Reads the phone's sensors on its own thread. Turning is added up at the
 * sensor's full rate, so the game gets the exact turn since it last asked,
 * whatever its frame rate. Sensors a phone lacks simply stay at their start value.
 */
internal class MotionReader(context: Context) : SensorEventListener {
    private val manager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var thread: HandlerThread? = null
    private var lastGyroNs = 0L

    private val turn = FloatArray(3)
    private val rate = FloatArray(3)
    private val gravity = FloatArray(3)
    private val push = FloatArray(3)
    private val magnet = FloatArray(3)
    private var jolt = 0f
    private var light = -1f
    private var near = -1f
    private var gyroCount = 0

    fun start() {
        if (thread != null) return
        val worker = HandlerThread("feel-sensors").also { it.start() }
        val handler = Handler(worker.looper)
        thread = worker
        lastGyroNs = 0L
        for ((type, periodUs) in PERIODS) {
            manager.getDefaultSensor(type)?.let { manager.registerListener(this, it, periodUs, handler) }
        }
    }

    fun stop() {
        manager.unregisterListener(this)
        thread?.quitSafely()
        thread = null
    }

    /** Which sensors this phone has, as "gyroscope,light,...". */
    fun available(): String = NAMES.filterKeys { manager.getDefaultSensor(it) != null }.values.joinToString(",")

    @Synchronized
    override fun onSensorChanged(event: SensorEvent) {
        val v = event.values
        when (event.sensor.type) {
            Sensor.TYPE_GYROSCOPE -> {
                if (lastGyroNs != 0L) {
                    val seconds = (event.timestamp - lastGyroNs) * 1e-9f
                    // A long gap is a pause, not a turn.
                    if (seconds in 0f..0.1f) for (i in 0..2) turn[i] += (v[i] + rate[i]) * 0.5f * seconds
                }
                lastGyroNs = event.timestamp
                v.copyInto(rate, 0, 0, 3)
                gyroCount++
            }
            Sensor.TYPE_GRAVITY -> v.copyInto(gravity, 0, 0, 3)
            Sensor.TYPE_LINEAR_ACCELERATION -> {
                v.copyInto(push, 0, 0, 3)
                jolt = maxOf(jolt, kotlin.math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]))
            }
            Sensor.TYPE_MAGNETIC_FIELD -> v.copyInto(magnet, 0, 0, 3)
            Sensor.TYPE_LIGHT -> light = v[0]
            Sensor.TYPE_PROXIMITY -> near = if (v[0] < event.sensor.maximumRange) 1f else 0f
        }
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit

    /**
     * [0-2] turn since the last read (rad), [3-5] turning speed (rad/s),
     * [6-8] gravity, [9-11] push without gravity (m/s2), [12] hardest push since
     * the last read, [13] light (lux), [14] something near the screen (1/0),
     * [15-17] magnetic field (uT), [18] gyroscope readings since the last read.
     * Light and near are -1 until known. The first four triples are turned to
     * the screen's axes: `quarters` is how the picture sits on the device.
     */
    @Synchronized
    fun read(quarters: Int): FloatArray {
        val out = turn + rate + gravity + push + floatArrayOf(jolt, light, near) + magnet + floatArrayOf(gyroCount.toFloat())
        for (at in 0..9 step 3) toScreen(out, at, quarters)
        turn.fill(0f)
        jolt = 0f
        gyroCount = 0
        return out
    }

    private fun toScreen(v: FloatArray, at: Int, quarters: Int) {
        val x = v[at]
        val y = v[at + 1]
        when (quarters) {
            1 -> { v[at] = -y; v[at + 1] = x }
            2 -> { v[at] = -x; v[at + 1] = -y }
            3 -> { v[at] = y; v[at + 1] = -x }
        }
    }

    private companion object {
        /** 200 readings a second is the most Android gives without a permission. */
        const val FAST_US = 5_000
        val PERIODS = mapOf(
            Sensor.TYPE_GYROSCOPE to FAST_US,
            Sensor.TYPE_LINEAR_ACCELERATION to FAST_US,
            Sensor.TYPE_GRAVITY to 10_000,
            Sensor.TYPE_MAGNETIC_FIELD to 50_000,
            Sensor.TYPE_LIGHT to 200_000,
            Sensor.TYPE_PROXIMITY to 200_000,
        )
        val NAMES = mapOf(
            Sensor.TYPE_GYROSCOPE to "gyroscope",
            Sensor.TYPE_LINEAR_ACCELERATION to "push",
            Sensor.TYPE_GRAVITY to "gravity",
            Sensor.TYPE_MAGNETIC_FIELD to "magnet",
            Sensor.TYPE_LIGHT to "light",
            Sensor.TYPE_PROXIMITY to "near",
            Sensor.TYPE_PRESSURE to "pressure",
        )
    }
}
