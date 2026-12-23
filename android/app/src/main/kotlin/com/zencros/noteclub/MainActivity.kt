package com.zencros.noteclub

import android.app.UiModeManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noteclub/cihaz")
            .setMethodCallHandler { cagri, sonuc ->
                when (cagri.method) {
                    "tema" -> {
                        temaBildir(cagri.arguments as? String)
                        sonuc.success(null)
                    }
                    else -> sonuc.notImplemented()
                }
            }
    }

    /** Açılış ekranı, telefonun değil uygulamanın temasıyla açılsın. */
    private fun temaBildir(tema: String?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        getSystemService(UiModeManager::class.java)?.setApplicationNightMode(
            when (tema) {
                "koyu" -> UiModeManager.MODE_NIGHT_YES
                "acik" -> UiModeManager.MODE_NIGHT_NO
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }
}
