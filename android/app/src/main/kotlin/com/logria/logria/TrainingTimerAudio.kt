package com.logria.logria

import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper

internal object TrainingTimerAudio {
    private val tones = intArrayOf(
        ToneGenerator.TONE_PROP_BEEP, ToneGenerator.TONE_PROP_BEEP2,
        ToneGenerator.TONE_PROP_ACK, ToneGenerator.TONE_PROP_NACK,
        ToneGenerator.TONE_DTMF_1, ToneGenerator.TONE_DTMF_5,
        ToneGenerator.TONE_DTMF_9, ToneGenerator.TONE_DTMF_0,
        ToneGenerator.TONE_DTMF_A, ToneGenerator.TONE_DTMF_B,
        ToneGenerator.TONE_DTMF_C, ToneGenerator.TONE_DTMF_D,
    )
    val count: Int get() = tones.size
    private val handler = Handler(Looper.getMainLooper())
    private var generator: ToneGenerator? = null
    private val release = Runnable {
        generator?.release()
        generator = null
    }

    fun play(index: Int): Boolean {
        handler.removeCallbacks(release)
        return try {
            val player = generator ?: ToneGenerator(AudioManager.STREAM_ALARM, 80).also {
                generator = it
            }
            val started = player.startTone(tones[index], 330)
            handler.postDelayed(release, 400)
            started
        } catch (error: RuntimeException) {
            release.run()
            android.util.Log.w("TrainingTimerAudio", "Could not play timer cue", error)
            false
        }
    }
}
