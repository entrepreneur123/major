package com.jigsawjoy.puzzle

import android.content.Context
import android.os.Build
import android.os.SystemClock
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.annotation.RequiresApi

/**
 * Game haptics driven by the web page (`{type:"haptic", style:"..."}`).
 *
 * API 29+: system predefined effects (crisp, tuned per device).
 * API 26-28: one-shot/waveform effects with explicit amplitudes.
 * API 24-25: legacy millisecond vibrations.
 */
class Haptics(context: Context) {

    enum class Style(val wire: String) {
        TICK("tick"), LIGHT("light"), MEDIUM("medium"), HEAVY("heavy"), SUCCESS("success"), ERROR("error");

        companion object {
            fun fromWire(value: String): Style? = entries.firstOrNull { it.wire == value }
        }
    }

    private val vibrator: Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }

    private val available: Boolean = vibrator?.hasVibrator() == true

    private var lastAt = 0L

    fun perform(style: Style) {
        val v = vibrator ?: return
        if (!available) return
        // A drag can fire many ticks per frame; the motor can't render them anyway.
        val now = SystemClock.uptimeMillis()
        if (style == Style.TICK && now - lastAt < MIN_TICK_INTERVAL_MS) return
        lastAt = now
        try {
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> vibrateQ(v, style)
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O -> vibrateO(v, style)
                else -> vibrateLegacy(v, style)
            }
        } catch (_: RuntimeException) {
            // Some OEM vibrator services throw (e.g. SecurityException on odd ROMs). Haptics are
            // cosmetic: never crash the game over them.
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun vibrateQ(v: Vibrator, style: Style) {
        val effect = when (style) {
            Style.TICK, Style.LIGHT -> VibrationEffect.createPredefined(VibrationEffect.EFFECT_TICK)
            Style.MEDIUM -> VibrationEffect.createPredefined(VibrationEffect.EFFECT_CLICK)
            Style.HEAVY -> VibrationEffect.createPredefined(VibrationEffect.EFFECT_HEAVY_CLICK)
            Style.SUCCESS -> waveform(v, SUCCESS_TIMINGS, SUCCESS_AMPS)
            Style.ERROR -> waveform(v, ERROR_TIMINGS, ERROR_AMPS)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // USAGE_TOUCH: honours the user's "touch feedback" intensity setting.
            v.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
        } else {
            v.vibrate(effect)
        }
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun vibrateO(v: Vibrator, style: Style) {
        val effect = when (style) {
            Style.TICK -> VibrationEffect.createOneShot(10, 80)
            Style.LIGHT -> VibrationEffect.createOneShot(15, 120)
            Style.MEDIUM -> VibrationEffect.createOneShot(25, 180)
            Style.HEAVY -> VibrationEffect.createOneShot(40, 255)
            Style.SUCCESS -> waveform(v, SUCCESS_TIMINGS, SUCCESS_AMPS)
            Style.ERROR -> waveform(v, ERROR_TIMINGS, ERROR_AMPS)
        }
        v.vibrate(effect)
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun waveform(v: Vibrator, timings: LongArray, amps: IntArray): VibrationEffect =
        if (v.hasAmplitudeControl()) {
            VibrationEffect.createWaveform(timings, amps, -1)
        } else {
            VibrationEffect.createWaveform(timings, -1)
        }

    @Suppress("DEPRECATION")
    private fun vibrateLegacy(v: Vibrator, style: Style) {
        when (style) {
            Style.TICK -> v.vibrate(10)
            Style.LIGHT -> v.vibrate(15)
            Style.MEDIUM -> v.vibrate(25)
            Style.HEAVY -> v.vibrate(40)
            Style.SUCCESS -> v.vibrate(SUCCESS_TIMINGS, -1)
            Style.ERROR -> v.vibrate(ERROR_TIMINGS, -1)
        }
    }

    private companion object {
        const val MIN_TICK_INTERVAL_MS = 30L
        // [delay, on, off, on] — a short happy double "ba-dum".
        val SUCCESS_TIMINGS = longArrayOf(0, 18, 60, 28)
        val SUCCESS_AMPS = intArrayOf(0, 160, 0, 255)
        // Two even buzzes — a gentle "nope".
        val ERROR_TIMINGS = longArrayOf(0, 40, 50, 40)
        val ERROR_AMPS = intArrayOf(0, 200, 0, 200)
    }
}
