package com.reclaim.reclaim

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * Pure offline procedural ambient sound engine using Android AudioTrack.
 * Synthesizes 6 soothing focus layers in real time with zero network downloads:
 * rain, brown, wind, lofi, fire, gamma.
 */
object AmbientAudioEngine {
    private const val SAMPLE_RATE = 22050
    private const val BUFFER_SAMPLES = 2048

    @Volatile
    private var isPlaying = false
    @Volatile
    private var masterVolume = 0.7f
    @Volatile
    private var rainVol = 0.0f
    @Volatile
    private var brownVol = 0.0f
    @Volatile
    private var windVol = 0.0f
    @Volatile
    private var lofiVol = 0.0f
    @Volatile
    private var fireVol = 0.0f
    @Volatile
    private var gammaVol = 0.0f

    private var workerThread: Thread? = null
    private var audioTrack: AudioTrack? = null

    fun setMix(volumes: Map<String, Double>, master: Double, play: Boolean) {
        rainVol = (volumes["rain"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        brownVol = (volumes["brown"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        windVol = (volumes["wind"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        lofiVol = (volumes["lofi"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        fireVol = (volumes["fire"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        gammaVol = (volumes["gamma"] ?: 0.0).toFloat().coerceIn(0f, 1f)
        masterVolume = master.toFloat().coerceIn(0f, 1f)

        val anyActive = (rainVol + brownVol + windVol + lofiVol + fireVol + gammaVol) > 0.005f
        if (play && anyActive) {
            startIfNeeded()
        } else {
            stop()
        }
    }

    @Synchronized
    private fun startIfNeeded() {
        if (isPlaying && workerThread?.isAlive == true) return
        isPlaying = true
        workerThread = Thread({ runAudioLoop() }, "ReclaimAmbientAudio").apply {
            priority = Thread.MAX_PRIORITY - 2
            isDaemon = true
            start()
        }
    }

    @Synchronized
    fun stop() {
        isPlaying = false
        try {
            workerThread?.join(180)
        } catch (_: InterruptedException) {}
        workerThread = null
        try {
            audioTrack?.pause()
            audioTrack?.flush()
            audioTrack?.release()
        } catch (_: Exception) {}
        audioTrack = null
    }

    private fun runAudioLoop() {
        val minBuf = AudioTrack.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(BUFFER_SAMPLES * 2)

        val track = try {
            AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(minBuf * 2)
                .setTransferMode(AudioTrack.MODE_STREAM)
                .build()
        } catch (_: Exception) {
            isPlaying = false
            return
        }

        audioTrack = track
        try {
            track.play()
        } catch (_: Exception) {
            isPlaying = false
            track.release()
            return
        }

        val pcm = ShortArray(BUFFER_SAMPLES)
        var brownState = 0.0
        var rainLp = 0.0
        var rainPrev = 0.0
        var windLp = 0.0
        var windPhase = 0.0
        var fireRumble = 0.0
        var fireCrack = 0.0
        var sampleIdx = 0L

        // Soft warm Am7/Fmaj7 alternating lo-fi pad chord tones (Hz)
        val chord1 = doubleArrayOf(220.0, 261.63, 329.63, 392.0)
        val chord2 = doubleArrayOf(174.61, 220.0, 261.63, 329.63)

        while (isPlaying) {
            val mVol = masterVolume
            val rV = rainVol
            val bV = brownVol
            val wV = windVol
            val lV = lofiVol
            val fV = fireVol
            val gV = gammaVol

            for (i in 0 until BUFFER_SAMPLES) {
                val t = sampleIdx.toDouble() / SAMPLE_RATE.toDouble()
                val white = Random.nextDouble() * 2.0 - 1.0
                var sample = 0.0

                // Rain: softly filtered pink-ish shimmer with gentle droplet modulation
                if (rV > 0.001f) {
                    rainLp += 0.19 * (white - rainLp)
                    val high = white - rainPrev * 0.45
                    rainPrev = white
                    val mod = 0.85 + 0.15 * sin(2.0 * PI * 0.11 * t)
                    sample += (rainLp * 0.62 + high * 0.18) * mod * rV * 0.72
                }

                // Brown noise: deep warm waterfall rumble
                if (bV > 0.001f) {
                    brownState = (brownState + 0.022 * white) / 1.022
                    sample += brownState * 3.1 * bV * 0.65
                }

                // Forest wind: slow sweeping breathy low-pass
                if (wV > 0.001f) {
                    windPhase += 0.000018
                    val swell = 0.25 + 0.75 * (0.5 + 0.5 * sin(windPhase * 2.0 * PI))
                    val alpha = 0.03 + 0.08 * swell
                    windLp += alpha * (white - windLp)
                    sample += windLp * swell * 2.1 * wV * 0.7
                }

                // Soft warm Lo-Fi harmonic pad (slowly breathing chords)
                if (lV > 0.001f) {
                    val cycle = (t % 16.0)
                    val chord = if (cycle < 8.0) chord1 else chord2
                    val fade = when {
                        (cycle % 8.0) < 1.2 -> (cycle % 8.0) / 1.2
                        (cycle % 8.0) > 6.8 -> (8.0 - (cycle % 8.0)) / 1.2
                        else -> 1.0
                    }
                    var pad = 0.0
                    for (hz in chord) {
                        pad += sin(2.0 * PI * hz * t) * 0.22
                        pad += sin(2.0 * PI * (hz * 1.002) * t) * 0.08
                    }
                    val tremolo = 0.88 + 0.12 * sin(2.0 * PI * 0.25 * t)
                    sample += pad * fade * tremolo * lV * 0.38
                }

                // Fireplace: cozy low rumble + random soft crackle pops
                if (fV > 0.001f) {
                    fireRumble = (fireRumble + 0.015 * white) / 1.015
                    if (Random.nextDouble() < 0.0024) {
                        fireCrack = (Random.nextDouble() * 0.75 + 0.25) * (if (Random.nextBoolean()) 1 else -1)
                    } else {
                        fireCrack *= 0.86
                    }
                    sample += (fireRumble * 2.4 + fireCrack * 0.55) * fV * 0.55
                }

                // 40Hz Gamma Focus tone (subtle carrier modulated smoothly at 40Hz)
                if (gV > 0.001f) {
                    val mod40 = 0.55 + 0.45 * sin(2.0 * PI * 40.0 * t)
                    val carrier = sin(2.0 * PI * 200.0 * t) * 0.6 + sin(2.0 * PI * 300.0 * t) * 0.18
                    sample += carrier * mod40 * gV * 0.24
                }

                val out = max(-0.98, min(0.98, sample * mVol))
                pcm[i] = (out * 32767.0).toInt().toShort()
                sampleIdx++
            }

            if (!isPlaying) break
            try {
                track.write(pcm, 0, BUFFER_SAMPLES)
            } catch (_: Exception) {
                break
            }
        }

        try {
            track.stop()
            track.release()
        } catch (_: Exception) {}
        if (audioTrack === track) audioTrack = null
    }
}
