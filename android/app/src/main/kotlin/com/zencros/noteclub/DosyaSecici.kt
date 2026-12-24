package com.zencros.noteclub

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

/**
 * Telefonun kendi dosya seçicisi. Seçilen dosya uygulamanın geçici klasörüne
 * kopyalanır; özgün dosyaya hiç dokunulmaz.
 */
class DosyaSecici(private val a: Activity) {
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())
    private var bekleyen: MethodChannel.Result? = null

    fun sec(turler: List<String>, coklu: Boolean, klasor: String?, sonuc: MethodChannel.Result) {
        if (bekleyen != null) return sonuc.success(emptyList<Any>())
        val i = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(if (turler.size == 1) turler[0] else "*/*")
            .putExtra(Intent.EXTRA_MIME_TYPES, turler.toTypedArray())
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, coklu)
        if (klasor != null && Build.VERSION.SDK_INT >= 26) {
            // Seçici doğrudan bu klasörde açılsın; klasör yoksa her zamanki gibi açılır.
            i.putExtra(
                DocumentsContract.EXTRA_INITIAL_URI,
                DocumentsContract.buildDocumentUri(
                    "com.android.externalstorage.documents",
                    "primary:$klasor",
                ),
            )
        }
        bekleyen = sonuc
        try {
            @Suppress("DEPRECATION")
            a.startActivityForResult(i, KOD)
        } catch (e: ActivityNotFoundException) {
            bekleyen = null
            sonuc.error("secici", "Dosya seçici yok", null)
        }
    }

    fun geldi(kod: Int, durum: Int, veri: Intent?): Boolean {
        if (kod != KOD) return false
        val sonuc = bekleyen ?: return true
        bekleyen = null
        val l = mutableListOf<Uri>()
        if (durum == Activity.RESULT_OK && veri != null) {
            val c = veri.clipData
            if (c != null) {
                for (i in 0 until c.itemCount) l.add(c.getItemAt(i).uri)
            } else {
                veri.data?.let { l.add(it) }
            }
        }
        kopyala(l, sonuc)
        return true
    }

    fun al(adres: String, sonuc: MethodChannel.Result) = kopyala(listOf(Uri.parse(adres)), sonuc)

    private fun kopyala(l: List<Uri>, sonuc: MethodChannel.Result) {
        is_.execute {
            try {
                val r = l.map { tek(it) }
                ana.post { sonuc.success(r) }
            } catch (e: Exception) {
                ana.post { sonuc.error("kopya", e.message, null) }
            }
        }
    }

    private fun tek(u: Uri): Map<String, Any?> {
        val c = a.contentResolver
        var ad = ""
        c.query(u, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) ad = it.getString(0) ?: ""
        }
        var uzanti = ad.substringAfterLast('.', "").lowercase()
        if (!Regex("[a-z0-9]{1,5}").matches(uzanti)) {
            uzanti = MimeTypeMap.getSingleton().getExtensionFromMimeType(c.getType(u)) ?: "dat"
        }
        val k = File(a.cacheDir, "gelen").apply { mkdirs() }
        val f = File(k, "${UUID.randomUUID()}.$uzanti")
        try {
            c.openInputStream(u)!!.use { g -> f.outputStream().use { g.copyTo(it, 1 shl 16) } }
        } catch (e: Exception) {
            f.delete()
            throw e
        }
        return mapOf("yol" to f.path, "ad" to ad.substringBeforeLast('.', ad))
    }

    /** Telefondaki son ses dosyaları; zil sesleri ve uyarılar dışında. */
    fun sesler(sonuc: MethodChannel.Result) {
        is_.execute {
            val l = mutableListOf<Map<String, Any?>>()
            try {
                val t = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
                a.contentResolver.query(
                    t,
                    arrayOf(
                        MediaStore.Audio.Media._ID,
                        MediaStore.Audio.Media.DISPLAY_NAME,
                        MediaStore.Audio.Media.DURATION,
                    ),
                    "${MediaStore.Audio.Media.IS_RINGTONE} = 0 AND " +
                        "${MediaStore.Audio.Media.IS_NOTIFICATION} = 0 AND " +
                        "${MediaStore.Audio.Media.IS_ALARM} = 0",
                    null,
                    "${MediaStore.Audio.Media.DATE_ADDED} DESC",
                )?.use {
                    while (it.moveToNext() && l.size < 40) {
                        val ad = it.getString(1) ?: continue
                        l.add(
                            mapOf(
                                "adres" to ContentUris.withAppendedId(t, it.getLong(0)).toString(),
                                "ad" to ad.substringBeforeLast('.', ad),
                                "sure" to it.getLong(2),
                            ),
                        )
                    }
                }
                ana.post { sonuc.success(l) }
            } catch (e: Exception) {
                ana.post { sonuc.error("sesler", e.message, null) }
            }
        }
    }

    companion object {
        private const val KOD = 4302
    }
}
