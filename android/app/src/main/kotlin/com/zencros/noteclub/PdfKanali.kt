package com.zencros.noteclub

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.util.concurrent.Executors

/** PDF sayfalarını Android'in kendi okuyucusuyla resme çevirir. */
class PdfKanali(m: BinaryMessenger) {
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())
    private var acik: Pair<String, PdfRenderer>? = null

    init {
        MethodChannel(m, "noteclub/pdf").setMethodCallHandler { c, sonuc ->
            when (c.method) {
                "bilgi" -> yap(sonuc) { boyutlar(c.arguments as String) }
                "ciz" -> yap(sonuc) {
                    ciz(c.argument("yol")!!, c.argument("sayfa")!!, c.argument("en")!!)
                }
                "birak" -> yap(sonuc) { kapat() }
                else -> sonuc.notImplemented()
            }
        }
    }

    private fun yap(sonuc: MethodChannel.Result, f: () -> Any?) {
        is_.execute {
            try {
                val r = f()
                ana.post { sonuc.success(if (r is Unit) null else r) }
            } catch (e: SecurityException) {
                ana.post { sonuc.error("sifreli", e.message, null) }
            } catch (e: OutOfMemoryError) {
                ana.post { sonuc.error("bellek", e.message, null) }
            } catch (e: Exception) {
                ana.post { sonuc.error("bozuk", e.message, null) }
            }
        }
    }

    private fun ac(yol: String): PdfRenderer {
        acik?.let { if (it.first == yol) return it.second }
        kapat()
        val f = ParcelFileDescriptor.open(File(yol), ParcelFileDescriptor.MODE_READ_ONLY)
        val r = try {
            PdfRenderer(f)
        } catch (e: Throwable) {
            f.close()
            throw e
        }
        acik = yol to r
        return r
    }

    private fun kapat() {
        acik?.second?.close()
        acik = null
    }

    /** Sayfa sayfa en ve boy: [en0, boy0, en1, boy1, ...] */
    private fun boyutlar(yol: String): DoubleArray {
        val r = ac(yol)
        val l = DoubleArray(r.pageCount * 2)
        for (i in 0 until r.pageCount) {
            r.openPage(i).use {
                l[i * 2] = it.width.toDouble()
                l[i * 2 + 1] = it.height.toDouble()
            }
        }
        return l
    }

    private fun ciz(yol: String, sayfa: Int, en: Int): Map<String, Any> {
        ac(yol).openPage(sayfa).use { s ->
            val boy = maxOf(1, (en.toLong() * s.height / maxOf(1, s.width)).toInt())
            val b = Bitmap.createBitmap(en, boy, Bitmap.Config.ARGB_8888)
            try {
                b.eraseColor(Color.WHITE)
                s.render(b, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                val v = ByteBuffer.allocate(b.byteCount)
                b.copyPixelsToBuffer(v)
                return mapOf("en" to en, "boy" to boy, "veri" to v.array())
            } finally {
                b.recycle()
            }
        }
    }

    fun birak() {
        is_.execute { kapat() }
        is_.shutdown()
    }
}
