package com.allanjhones.mimika

import android.media.AudioManager
import android.media.ToneGenerator
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tone: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val store = getSharedPreferences("mimika", MODE_PRIVATE)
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
                "alarm" -> {
                    try {
                        val player = tone ?: ToneGenerator(AudioManager.STREAM_MUSIC, 90).also { tone = it }
                        val started = player.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 850)
                        Log.i("MimikaAudio", "Timer alarm started: $started")
                        result.success(started)
                    } catch (error: RuntimeException) {
                        result.error("audio", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        tone?.release()
        tone = null
        super.onDestroy()
    }
}
