package com.zencros.noteclub

import android.app.UiModeManager
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var hatirlatma: HatirlatmaKanali? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        hatirlatma = HatirlatmaKanali(this, flutterEngine.dartExecutor.binaryMessenger)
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

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        hatirlatma?.yeniNiyet(intent)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray,
    ) {
        if (hatirlatma?.izinSonucu(requestCode) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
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
