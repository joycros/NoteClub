package com.zencros.noteclub

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/** Ses kaydı ve dinleme. Uygulama durumu düzenli aralıkla kendisi sorar. */
class SesKanali(private val c: Context, m: BinaryMessenger) {
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())
    private val calar = SesCalar(c)

    init {
        MethodChannel(m, "noteclub/ses").setMethodCallHandler { x, sonuc ->
            try {
                cagri(x, sonuc)
            } catch (e: Exception) {
                sonuc.error("ses", e.message, null)
            }
        }
    }

    private fun cagri(x: MethodCall, sonuc: MethodChannel.Result) {
        when (x.method) {
            "kayitBasla" -> {
                calar.dur()
                SesKaydi.basla(c, x.argument("yol")!!)
                try {
                    KayitServisi.baslat(c, x.argument("ad") ?: "")
                } catch (e: Exception) {
                    // Servis açılamasa da uygulama açıkken kayıt sürer.
                }
                sonuc.success(null)
            }
            "kayitDuraklat" -> sonuc.success(SesKaydi.duraklat().let { null })
            "kayitSurdur" -> sonuc.success(SesKaydi.surdur().let { null })
            "kayitBitir" -> sonuc.success(SesKaydi.bitir().let { null })
            "kayitUnut" -> sonuc.success(SesKaydi.unut().let { null })
            "kayitDurum" -> sonuc.success(
                mapOf(
                    "yol" to SesKaydi.yol,
                    "durum" to SesKaydi.durum,
                    "sure" to SesKaydi.sure,
                    "seviye" to SesKaydi.seviye,
                ),
            )
            "cevir" -> {
                val ham: String = x.argument("ham")!!
                val hedef: String = x.argument("hedef")!!
                is_.execute {
                    try {
                        val s = SesKaydi.cevir(ham, hedef)
                        ana.post { sonuc.success(s) }
                    } catch (e: Exception) {
                        ana.post { sonuc.error("cevir", e.message, null) }
                    }
                }
            }
            "ac" -> calar.ac(x.arguments as String, sonuc)
            "cal" -> sonuc.success(calar.cal())
            "dur" -> sonuc.success(calar.dur().let { null })
            "git" -> sonuc.success(calar.git((x.arguments as Number).toInt()).let { null })
            "hiz" -> sonuc.success(calar.hizla((x.arguments as Number).toFloat()).let { null })
            "konum" -> sonuc.success(calar.konum())
            "kapat" -> sonuc.success(calar.kapat(x.arguments as? String).let { null })
            else -> sonuc.notImplemented()
        }
    }

    fun birak() {
        calar.kapat(null)
        is_.shutdown()
    }
}

/** Tek ses çalar; aynı anda yalnız bir ses dinlenir. */
class SesCalar(private val c: Context) {
    private var o: MediaPlayer? = null
    private var dosya: String? = null
    private var bitti = false
    private var hiz = 1f
    private val odakta = AudioManager.OnAudioFocusChangeListener {
        if (it == AudioManager.AUDIOFOCUS_LOSS || it == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) dur()
    }
    private val nitelik = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()
    private val yonetici = c.getSystemService(AudioManager::class.java)!!
    private var istek: AudioFocusRequest? = null

    /** Kulaklık çıkınca hoparlörden çalmaya başlamasın. */
    private val kulaklik = object : BroadcastReceiver() {
        override fun onReceive(x: Context?, i: Intent?) = dur()
    }
    private var dinleniyor = false

    fun ac(yol: String, sonuc: MethodChannel.Result) {
        kapat(null)
        var verildi = false
        fun ver(f: () -> Unit) {
            if (!verildi) {
                verildi = true
                f()
            }
        }
        val adres = yol.startsWith("content://")
        if (!adres && !File(yol).exists()) return sonuc.error("yok", "Dosya yok", null)
        val p = MediaPlayer()
        o = p
        dosya = yol
        bitti = false
        p.setAudioAttributes(nitelik)
        p.setOnPreparedListener { ver { sonuc.success(it.duration.toLong()) } }
        p.setOnErrorListener { _, a, b ->
            ver { sonuc.error("bozuk", "$a $b", null) }
            true
        }
        p.setOnCompletionListener {
            bitti = true
            odagiBirak()
        }
        try {
            if (adres) p.setDataSource(c, android.net.Uri.parse(yol)) else p.setDataSource(yol)
            p.prepareAsync()
        } catch (e: Exception) {
            kapat(null)
            ver { sonuc.error("bozuk", e.message, null) }
        }
    }

    fun cal(): Boolean {
        val p = o ?: return false
        if (!odakIste()) return false
        if (bitti) p.seekTo(0)
        bitti = false
        p.start()
        if (hiz != 1f) p.playbackParams = p.playbackParams.setSpeed(hiz)
        if (!dinleniyor) {
            c.registerReceiver(kulaklik, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY))
            dinleniyor = true
        }
        return true
    }

    fun dur() {
        val p = o ?: return
        if (p.isPlaying) p.pause()
        odagiBirak()
    }

    fun git(ms: Int) {
        val p = o ?: return
        bitti = false
        if (Build.VERSION.SDK_INT >= 26) {
            p.seekTo(ms.toLong(), MediaPlayer.SEEK_CLOSEST)
        } else {
            p.seekTo(ms)
        }
    }

    fun hizla(h: Float) {
        hiz = h
        val p = o ?: return
        // Dururken hız vermek çalmayı başlatır; başlayınca zaten uygulanır.
        if (p.isPlaying) p.playbackParams = p.playbackParams.setSpeed(h)
    }

    fun konum(): Map<String, Any?> {
        val p = o ?: return mapOf("dosya" to null, "ms" to 0L, "caliyor" to false, "bitti" to false)
        return mapOf(
            "dosya" to dosya,
            "ms" to p.currentPosition.toLong(),
            "caliyor" to p.isPlaying,
            "bitti" to bitti,
        )
    }

    /** [yalniz] verilirse yalnız o dosya açıksa kapatır. */
    fun kapat(yalniz: String?) {
        if (yalniz != null && yalniz != dosya) return
        odagiBirak()
        o?.release()
        o = null
        dosya = null
        hiz = 1f
    }

    private fun odakIste(): Boolean {
        val r = if (Build.VERSION.SDK_INT >= 26) {
            val i = istek ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(nitelik)
                .setOnAudioFocusChangeListener(odakta)
                .build()
                .also { istek = it }
            yonetici.requestAudioFocus(i)
        } else {
            @Suppress("DEPRECATION")
            yonetici.requestAudioFocus(
                odakta, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN,
            )
        }
        return r == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    private fun odagiBirak() {
        if (dinleniyor) {
            c.unregisterReceiver(kulaklik)
            dinleniyor = false
        }
        if (Build.VERSION.SDK_INT >= 26) {
            istek?.let { yonetici.abandonAudioFocusRequest(it) }
        } else {
            @Suppress("DEPRECATION")
            yonetici.abandonAudioFocus(odakta)
        }
    }
}
