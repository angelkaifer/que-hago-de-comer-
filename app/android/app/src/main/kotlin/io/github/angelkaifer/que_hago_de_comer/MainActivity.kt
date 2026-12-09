package io.github.angelkaifer.que_hago_de_comer

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Actividad principal. Recibe el texto compartido (ACTION_SEND text/plain)
 * y se lo pasa a Dart por el canal `quehagodecomer/compartir`.
 */
class MainActivity : FlutterActivity() {
    private var pendiente: String? = null
    private var canal: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendiente = textoDe(intent)
        canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CANAL).also {
            it.setMethodCallHandler { llamada, resultado ->
                if (llamada.method == "pendiente") {
                    resultado.success(pendiente)
                    pendiente = null
                } else {
                    resultado.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        textoDe(intent)?.let { canal?.invokeMethod("compartido", it) }
    }

    private fun textoDe(intent: Intent?): String? =
        if (intent?.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            intent.getStringExtra(Intent.EXTRA_TEXT)
        } else {
            null
        }

    private companion object {
        const val CANAL = "quehagodecomer/compartir"
    }
}
