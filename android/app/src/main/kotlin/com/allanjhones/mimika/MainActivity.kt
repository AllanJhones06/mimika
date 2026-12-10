package com.allanjhones.mimika

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var soundPool: SoundPool? = null
    private val loadedSounds = mutableSetOf<Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val store = getSharedPreferences("mimika", MODE_PRIVATE)
        val player = SoundPool.Builder()
            .setMaxStreams(3)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        soundPool = player
        player.setOnLoadCompleteListener { _, sample, status ->
            if (status == 0) loadedSounds.add(sample)
            else Log.w("MimikaAudio", "Sample load failed: $status")
        }
        val sounds = mapOf(
            "whistle" to player.load(this, R.raw.mimika_whistle, 1),
            "countdown" to player.load(this, R.raw.mimika_countdown, 1),
            "alarm" to player.load(this, R.raw.mimika_alarm, 1),
            "tap" to player.load(this, R.raw.mimika_tap, 1)
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mimika/local").setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> result.success(store.getString("session", null))
                "save" -> {
                    val saved = store.edit().putString("session", call.arguments as String).commit()
                    if (saved) result.success(null)
                    else result.error("save", "Não foi possível gravar a partida.", null)
                }
                "keepAwake" -> {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                    result.success(null)
                }
                "playSound" -> {
                    val cue = call.arguments as String
                    val sample = sounds[cue]
                    if (sample != null && sample in loadedSounds) {
                        val volume = if (cue == "tap") 0.38f else 0.9f
                        val priority = if (cue == "tap") 1 else 2
                        val stream = player.play(sample, volume, volume, priority, 0, 1f)
                        Log.d("MimikaAudio", "Sound $cue started: ${stream != 0}")
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
