package br.jogosdajulia.jogos_da_julia

import android.os.Build
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var voz: Voz? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val v = Voz(this).also { voz = it }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jogosdajulia/voz").setMethodCallHandler(v)
        // o lado Dart está em lib/loja.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jogosdajulia/loja").setMethodCallHandler { call, result ->
            if (call.method == "instalador") result.success(instalador()) else result.notImplemented()
        }
    }

    /** Quem instalou o app: a Play Store ou o arquivo do site. */
    @Suppress("DEPRECATION")
    private fun instalador(): String? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            packageManager.getInstallSourceInfo(packageName).installingPackageName
        } else {
            packageManager.getInstallerPackageName(packageName)
        }
    } catch (_: Exception) {
        null
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        voz?.fechar()
        voz = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

/**
 * Lê as instruções com a voz do próprio aparelho.
 * O lado Dart está em lib/voz_nativa.dart.
 */
class Voz(activity: MainActivity) : MethodChannel.MethodCallHandler {
    private var pronta: Boolean? = null // null enquanto a voz do aparelho liga
    private val espera = mutableListOf<() -> Unit>()
    private val leitor = TextToSpeech(activity.applicationContext) { status ->
        activity.runOnUiThread {
            pronta = status == TextToSpeech.SUCCESS
            espera.forEach { it() }
            espera.clear()
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val lingua = Locale.forLanguageTag(call.argument<String>("lingua") ?: "pt-BR")
        when (call.method) {
            "tem" -> {
                val responder = {
                    result.success(pronta == true && leitor.isLanguageAvailable(lingua) >= TextToSpeech.LANG_AVAILABLE)
                }
                if (pronta == null) espera.add(responder) else responder()
            }
            "falar" -> {
                if (pronta == true) {
                    leitor.language = lingua
                    leitor.setSpeechRate(0.9f) // um pouco mais devagar, para criança
                    leitor.speak(call.argument<String>("texto") ?: "", TextToSpeech.QUEUE_FLUSH, null, "fala")
                }
                result.success(null)
            }
            "parar" -> {
                if (pronta == true) leitor.stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun fechar() = leitor.shutdown()
}
