package com.zencros.noteclub

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors
import kotlin.math.abs

/**
 * Telefonun yazdırma ekranını açar. PDF'i uygulama üretir; ekranda kâğıt boyu
 * ya da yönü değişince yenisi istenir.
 */
class YazdirKanali(
    private val ekran: Activity,
    m: BinaryMessenger,
    private val disari: () -> Unit,
) {
    private val kanal = MethodChannel(m, "noteclub/yazdir")
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())

    init {
        kanal.setMethodCallHandler { c, sonuc ->
            when (c.method) {
                "var" -> sonuc.success(yonetici() != null)
                "ac" -> ac(c, sonuc)
                else -> sonuc.notImplemented()
            }
        }
    }

    private fun yonetici(): PrintManager? =
        if (ekran.packageManager.hasSystemFeature(PackageManager.FEATURE_PRINTING)) {
            ekran.getSystemService(Context.PRINT_SERVICE) as? PrintManager
        } else {
            null
        }

    private fun ac(c: MethodCall, sonuc: MethodChannel.Result) {
        val y = yonetici() ?: return sonuc.success(false)
        val ad: String = c.argument("ad")!!
        val belge = Belge(ad, File(c.argument<String>("yol")!!), c.argument("en")!!, c.argument("boy")!!)
        try {
            // Dönünce uygulama kilidi sorulmasın.
            disari()
            y.print(ad, belge, null)
            sonuc.success(true)
        } catch (e: Exception) {
            sonuc.error("acilamadi", e.message, null)
        }
    }

    fun birak() {
        kanal.setMethodCallHandler(null)
        is_.shutdown()
    }

    private inner class Belge(
        private val ad: String,
        private val ilk: File,
        private val ilkEn: Double,
        private val ilkBoy: Double,
    ) : PrintDocumentAdapter() {
        private var dosya = ilk

        override fun onLayout(
            eski: PrintAttributes?,
            yeni: PrintAttributes,
            iptal: CancellationSignal?,
            sonuc: LayoutResultCallback,
            ek: Bundle?,
        ) {
            // Binde bir inç → nokta (1/72 inç).
            val b = yeni.mediaSize
            val en = (b?.widthMils ?: 0) * .072
            val boy = (b?.heightMils ?: 0) * .072
            if (b == null || (abs(en - ilkEn) < 2 && abs(boy - ilkBoy) < 2)) {
                return hazir(ilk, iptal, sonuc)
            }
            kanal.invokeMethod(
                "kagit",
                mapOf("en" to en, "boy" to boy),
                object : MethodChannel.Result {
                    override fun success(r: Any?) =
                        hazir((r as? String)?.let(::File) ?: ilk, iptal, sonuc)

                    override fun error(k: String, m: String?, d: Any?) = hazir(ilk, iptal, sonuc)

                    override fun notImplemented() = hazir(ilk, iptal, sonuc)
                },
            )
        }

        private fun hazir(f: File, iptal: CancellationSignal?, sonuc: LayoutResultCallback) {
            if (iptal?.isCanceled == true) return sonuc.onLayoutCancelled()
            val degisti = f != dosya
            dosya = f
            is_.execute {
                val n = sayfaSayisi(f)
                ana.post {
                    if (iptal?.isCanceled == true) return@post sonuc.onLayoutCancelled()
                    sonuc.onLayoutFinished(
                        PrintDocumentInfo.Builder("$ad.pdf")
                            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
                            .setPageCount(n)
                            .build(),
                        degisti,
                    )
                }
            }
        }

        private fun sayfaSayisi(f: File): Int = try {
            ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY).use { d ->
                android.graphics.pdf.PdfRenderer(d).use { it.pageCount }
            }
        } catch (e: Exception) {
            PrintDocumentInfo.PAGE_COUNT_UNKNOWN
        }

        override fun onWrite(
            sayfalar: Array<out PageRange>?,
            hedef: ParcelFileDescriptor,
            iptal: CancellationSignal?,
            sonuc: WriteResultCallback,
        ) {
            val f = dosya
            is_.execute {
                try {
                    FileOutputStream(hedef.fileDescriptor).use { c ->
                        f.inputStream().use { g ->
                            val b = ByteArray(64 * 1024)
                            while (iptal?.isCanceled != true) {
                                val n = g.read(b)
                                if (n < 0) break
                                c.write(b, 0, n)
                            }
                        }
                    }
                    ana.post {
                        if (iptal?.isCanceled == true) {
                            sonuc.onWriteCancelled()
                        } else {
                            sonuc.onWriteFinished(arrayOf(PageRange.ALL_PAGES))
                        }
                    }
                } catch (e: Exception) {
                    ana.post { sonuc.onWriteFailed(e.message) }
                }
            }
        }

        override fun onFinish() {
            kanal.invokeMethod("bitti", null)
        }
    }
}
