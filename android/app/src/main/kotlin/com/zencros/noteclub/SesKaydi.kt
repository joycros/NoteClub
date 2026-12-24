package com.zencros.noteclub

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaRecorder
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import java.io.File
import java.nio.ByteBuffer

/**
 * Süren ses kaydı. Ham AAC (ADTS) yazılır: telefon kapansa bile o ana kadar
 * kaydedilen dinlenebilir kalır. Bitince m4a'ya çevrilir.
 */
object SesKaydi {
    var yol: String? = null
        private set

    /** "kayit", "durakladi", "bitti" ya da "hata". */
    var durum = "yok"
        private set
    private var kaydedici: MediaRecorder? = null
    private var biriken = 0L
    private var bas = 0L
    var degisti: (() -> Unit)? = null

    val sure: Long
        get() = biriken + if (durum == "kayit") SystemClock.elapsedRealtime() - bas else 0

    val seviye: Int
        get() = try {
            if (durum == "kayit") kaydedici?.maxAmplitude ?: 0 else 0
        } catch (e: RuntimeException) {
            0
        }

    fun basla(c: Context, dosya: String) {
        check(kaydedici == null) { "Kayıt sürüyor" }
        @Suppress("DEPRECATION")
        val k = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(c) else MediaRecorder()
        try {
            k.setAudioSource(MediaRecorder.AudioSource.MIC)
            k.setOutputFormat(MediaRecorder.OutputFormat.AAC_ADTS)
            k.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            k.setAudioChannels(1)
            k.setAudioSamplingRate(44100)
            k.setAudioEncodingBitRate(96000)
            k.setOutputFile(dosya)
            k.setOnErrorListener { _, _, _ -> bitir("hata") }
            k.prepare()
            k.start()
        } catch (e: Exception) {
            k.release()
            throw e
        }
        kaydedici = k
        yol = dosya
        biriken = 0
        bas = SystemClock.elapsedRealtime()
        durum = "kayit"
    }

    fun duraklat() {
        if (durum != "kayit") return
        kaydedici?.pause()
        biriken = sure
        durum = "durakladi"
        degisti?.invoke()
    }

    fun surdur() {
        if (durum != "durakladi") return
        kaydedici?.resume()
        bas = SystemClock.elapsedRealtime()
        durum = "kayit"
        degisti?.invoke()
    }

    fun bitir(yeni: String = "bitti") {
        val k = kaydedici ?: return
        biriken = sure
        kaydedici = null
        durum = yeni
        try {
            k.stop()
        } catch (e: RuntimeException) {
            // Hiç ses gelmeden durdurulursa olur; dosya boş kalır.
        }
        k.release()
        degisti?.invoke()
    }

    /** Biten kayıt sayfaya yazıldı; yenisi başlayabilir. */
    fun unut() {
        if (kaydedici != null) return
        yol = null
        durum = "yok"
        biriken = 0
    }

    /** Ham kaydı m4a'ya çevirir ve süresini (ms) döndürür. */
    fun cevir(ham: String, hedef: String): Long {
        val e = MediaExtractor()
        var m: MediaMuxer? = null
        try {
            e.setDataSource(ham)
            val iz = (0 until e.trackCount).firstOrNull {
                e.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
            } ?: throw IllegalStateException("Ses yok")
            e.selectTrack(iz)
            m = MediaMuxer(hedef, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val yeni = m.addTrack(e.getTrackFormat(iz))
            m.start()
            val b = ByteBuffer.allocate(1 shl 18)
            val bilgi = MediaCodec.BufferInfo()
            var son = 0L
            var n = 0
            while (true) {
                val boy = e.readSampleData(b, 0)
                if (boy < 0) break
                bilgi.set(0, boy, e.sampleTime, MediaCodec.BUFFER_FLAG_KEY_FRAME)
                m.writeSampleData(yeni, b, bilgi)
                son = e.sampleTime
                n++
                if (!e.advance()) break
            }
            check(n > 0) { "Ses boş" }
            m.stop()
            return son / 1000
        } catch (x: Exception) {
            File(hedef).delete()
            throw x
        } finally {
            m?.release()
            e.release()
        }
    }
}

/** Ekran kapalıyken ve uygulama arkadayken kaydın sürmesini sağlar. */
class KayitServisi : Service() {
    private var uyanik: PowerManager.WakeLock? = null

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, bayrak: Int, no: Int): Int {
        if (i?.action == BITIR) {
            SesKaydi.bitir()
            return START_NOT_STICKY
        }
        ad = i?.getStringExtra("ad") ?: ad
        goster()
        if (SesKaydi.durum != "kayit" && SesKaydi.durum != "durakladi") {
            kapan()
            return START_NOT_STICKY
        }
        SesKaydi.degisti = {
            if (SesKaydi.durum == "kayit" || SesKaydi.durum == "durakladi") goster() else kapan()
        }
        if (uyanik == null) {
            uyanik = getSystemService(PowerManager::class.java)!!
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "noteclub:kayit")
                .apply { acquire(12 * 3600 * 1000L) }
        }
        return START_NOT_STICKY
    }

    private fun kapan() {
        SesKaydi.degisti = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun goster() {
        val b = bildirim()
        if (Build.VERSION.SDK_INT >= 30) {
            startForeground(NO, b, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(NO, b)
        }
    }

    private fun bildirim(): Notification {
        val k = "kayit"
        val y = getSystemService(NotificationManager::class.java)!!
        val b = if (Build.VERSION.SDK_INT >= 26) {
            y.createNotificationChannel(
                NotificationChannel(
                    k, Metinler.al(this, "sesKaydi", "Ses kaydı"), NotificationManager.IMPORTANCE_LOW,
                ),
            )
            Notification.Builder(this, k)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val sabit = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val ac = PendingIntent.getActivity(
            this, 1, packageManager.getLaunchIntentForPackage(packageName), sabit,
        )
        val bitir = PendingIntent.getService(
            this, 2, Intent(this, KayitServisi::class.java).setAction(BITIR), sabit,
        )
        val suruyor = SesKaydi.durum == "kayit"
        b.setSmallIcon(R.drawable.bildirim)
            .setContentTitle(
                if (suruyor) {
                    Metinler.al(this, "suruyor", "Ses kaydı sürüyor")
                } else {
                    Metinler.al(this, "durakladi", "Ses kaydı durakladı")
                },
            )
            .setContentText(ad)
            .setContentIntent(ac)
            .setOngoing(true)
            .setShowWhen(suruyor)
            .setUsesChronometer(suruyor)
            .setWhen(System.currentTimeMillis() - SesKaydi.sure)
            .addAction(Notification.Action.Builder(null, Metinler.al(this, "bitir", "Bitir"), bitir).build())
        if (Build.VERSION.SDK_INT >= 31) {
            b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }
        return b.build()
    }

    override fun onDestroy() {
        SesKaydi.degisti = null
        SesKaydi.bitir()
        uyanik?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }

    companion object {
        private const val NO = 991
        private const val BITIR = "bitir"
        private var ad = ""

        fun baslat(c: Context, sayfaAdi: String) {
            val i = Intent(c, KayitServisi::class.java).putExtra("ad", sayfaAdi)
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
        }
    }
}
