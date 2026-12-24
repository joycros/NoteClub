package com.zencros.noteclub

import android.app.UiModeManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.View
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val izinler = Izinler(this)
    private val secici = DosyaSecici(this)
    private var ses: SesKanali? = null
    private var pdf: PdfKanali? = null
    private var kamera: KameraKanali? = null
    private var hatirlatma: HatirlatmaKanali? = null
    private var kilit: KilitKanali? = null
    private var yedek: YedekKanali? = null
    private var yazdir: YazdirKanali? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Bağlı klavye kullanılınca Android bütün ekranın çevresine çizgi çekmesin.
        if (Build.VERSION.SDK_INT >= 26) {
            findViewById<View>(FLUTTER_VIEW_ID)?.defaultFocusHighlightEnabled = false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val m = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(m, "noteclub/cihaz").setMethodCallHandler { cagri, sonuc ->
            when (cagri.method) {
                "tema" -> {
                    temaBildir(cagri.arguments as? String)
                    sonuc.success(null)
                }
                "metinler" -> {
                    Metinler.koy(this, cagri.arguments as Map<*, *>)
                    Hatirlatmalar.kanalAc(this)
                    sonuc.success(null)
                }
                "depolamaIzniGerek" -> sonuc.success(Build.VERSION.SDK_INT < 29)
                "izinVar" -> sonuc.success(izinler.varMi(cagri.arguments as String))
                "izinIste" -> izinler.iste(cagri.arguments as String, sonuc)
                "ayarlar" -> {
                    izinler.ayarlariAc()
                    sonuc.success(null)
                }
                "dosyaSec" -> secici.sec(
                    cagri.argument<List<String>>("turler")!!,
                    cagri.argument<Boolean>("coklu") ?: false,
                    cagri.argument<String>("klasor"),
                    sonuc,
                )
                "telefondakiSesler" -> secici.sesler(sonuc)
                "sesAl" -> secici.al(cagri.arguments as String, sonuc)
                else -> sonuc.notImplemented()
            }
        }
        hatirlatma = HatirlatmaKanali(this, m)
        kilit = KilitKanali(this, m)
        yedek = YedekKanali(this, m)
        yazdir = YazdirKanali(this, m) { kilit?.disari() }
        ses = SesKanali(applicationContext, m)
        pdf = PdfKanali(m)
        kamera = KameraKanali(this, m, flutterEngine.renderer)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ses?.birak()
        pdf?.birak()
        kamera?.birak()
        kilit?.birak()
        yedek?.birak()
        yazdir?.birak()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (secici.geldi(requestCode, resultCode, data)) return
        if (kilit?.geldi(requestCode, resultCode) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    /**
     * Uygulamanın kendi açtığı galeri, dosya seçici ve paylaşma ekranlarından
     * dönünce kilit sorulmasın diye haber verilir.
     */
    @Deprecated("Deprecated in Java")
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        if (KilitKanali.kendiEkrani(intent, requestCode)) kilit?.disari()
        @Suppress("DEPRECATION")
        super.startActivityForResult(intent, requestCode, options)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (izinler.geldi(requestCode)) return
        if (hatirlatma?.izinSonucu(requestCode) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        hatirlatma?.yeniNiyet(intent)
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
