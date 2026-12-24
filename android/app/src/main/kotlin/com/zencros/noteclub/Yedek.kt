package com.zencros.noteclub

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.zip.Deflater
import java.util.zip.ZipEntry
import java.util.zip.ZipException
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

class YedekHatasi(val kod: String, mesaj: String) : IOException(mesaj)

/**
 * Bütün notların tek dosyada kopyası: kayıt dosyası ile resim, ses ve PDF'ler.
 * Kilit şifresi yedeğe girmez; o telefona özeldir.
 */
object Yedek {
    private const val DB = "noteclub.db"
    private val adKalibi = Regex("[0-9a-f-]{36}\\.[a-z0-9]{1,6}")

    fun ayar(c: Context) = c.getSharedPreferences("yedek", Context.MODE_PRIVATE)!!

    fun klasor(c: Context) = File(c.filesDir, "yedekler").apply { mkdirs() }

    private fun dosyalar(c: Context) = File(c.getDatabasePath(DB).parentFile, "dosyalar")

    private fun icerik(c: Context) =
        dosyalar(c).listFiles()?.filter { it.isFile && adKalibi.matches(it.name) } ?: emptyList()

    fun boyut(c: Context) = c.getDatabasePath(DB).length() + icerik(c).sumOf { it.length() }

    /** Son yedekten beri kayıt değişti mi? */
    fun degisti(c: Context): Boolean {
        val d = c.getDatabasePath(DB)
        val son = maxOf(d.lastModified(), File("${d.path}-wal").lastModified())
        return son > ayar(c).getLong("sonOtomatik", 0)
    }

    /**
     * Kayıt dosyasının tutarlı kopyası. Kopya sürerken yazma kapısı tutulur,
     * uygulama açıksa yazdıkları birkaç saniye bekler.
     */
    private fun kayitKopyasi(c: Context): File {
        val asil = c.getDatabasePath(DB)
        if (!asil.exists()) throw YedekHatasi("bos", "Kayıt yok")
        val k = File(c.cacheDir, "yedek").apply {
            deleteRecursively()
            mkdirs()
        }
        val y = File(k, DB)
        SQLiteDatabase.openDatabase(asil.path, null, SQLiteDatabase.OPEN_READWRITE).use { d ->
            d.rawQuery("PRAGMA busy_timeout = 8000", null).use { it.moveToFirst() }
            d.beginTransactionNonExclusive()
            try {
                asil.copyTo(y, true)
                File("${asil.path}-wal").takeIf { it.exists() && it.length() > 0 }
                    ?.copyTo(File("${y.path}-wal"), true)
            } finally {
                d.endTransaction()
            }
        }
        SQLiteDatabase.openDatabase(y.path, null, SQLiteDatabase.OPEN_READWRITE).use { d ->
            d.rawQuery("PRAGMA journal_mode = DELETE", null).use { it.moveToFirst() }
            d.execSQL("DELETE FROM ayarlar WHERE anahtar LIKE 'kilit%' OR anahtar LIKE 'yedek%'")
        }
        return y
    }

    fun yap(c: Context, cikis: OutputStream) {
        val kayit = kayitKopyasi(c)
        try {
            val (veri, sayfa) = SQLiteDatabase
                .openDatabase(kayit.path, null, SQLiteDatabase.OPEN_READONLY).use { d ->
                    d.version to d.rawQuery(
                        "SELECT count(*) FROM sayfalar WHERE silinme IS NULL", null,
                    ).use {
                        it.moveToFirst()
                        it.getInt(0)
                    }
                }
            ZipOutputStream(BufferedOutputStream(cikis, 1 shl 16)).use { z ->
                z.putNextEntry(ZipEntry("bilgi.json"))
                z.write(
                    JSONObject()
                        .put("uygulama", "Noteclub")
                        .put("veri", veri)
                        .put("sayfa", sayfa)
                        .put("zaman", System.currentTimeMillis())
                        .toString().toByteArray(),
                )
                z.closeEntry()
                ekle(z, kayit, DB)
                // Resim, ses ve PDF zaten sıkışıktır; yeniden sıkıştırmak yalnız yavaşlatır.
                z.setLevel(Deflater.NO_COMPRESSION)
                for (f in icerik(c)) ekle(z, f, "dosyalar/${f.name}")
            }
        } finally {
            kayit.parentFile?.deleteRecursively()
        }
    }

    private fun ekle(z: ZipOutputStream, f: File, ad: String) {
        z.putNextEntry(ZipEntry(ad))
        FileInputStream(f).use { it.copyTo(z, 1 shl 16) }
        z.closeEntry()
    }

    /**
     * Yedeği [hedef] klasörüne açar ve bilgisini döndürür. Yalnız tanınan adlar
     * çıkarılır; dosyanın içindeki başka yollar yok sayılır.
     */
    fun coz(giris: InputStream, hedef: File): JSONObject {
        hedef.deleteRecursively()
        val d = File(hedef, "dosyalar").apply { mkdirs() }
        var bilgi: JSONObject? = null
        var kayit = false
        try {
            ZipInputStream(BufferedInputStream(giris, 1 shl 16)).use { z ->
                while (true) {
                    val e = z.nextEntry ?: break
                    when {
                        e.name == "bilgi.json" -> bilgi = try {
                            JSONObject(z.readBytes().toString(Charsets.UTF_8))
                        } catch (x: org.json.JSONException) {
                            null
                        }
                        e.name == DB -> {
                            yaz(z, File(hedef, DB), hedef)
                            kayit = true
                        }
                        e.name.startsWith("dosyalar/") -> {
                            val ad = e.name.removePrefix("dosyalar/")
                            if (adKalibi.matches(ad)) yaz(z, File(d, ad), hedef)
                        }
                    }
                    z.closeEntry()
                }
            }
        } catch (e: ZipException) {
            hedef.deleteRecursively()
            throw YedekHatasi("bozuk", "Yedek bozuk")
        } catch (e: java.io.EOFException) {
            hedef.deleteRecursively()
            throw YedekHatasi("bozuk", "Yedek yarım")
        } catch (e: IOException) {
            hedef.deleteRecursively()
            throw e
        }
        val b = bilgi
        if (b == null || !kayit || b.optString("uygulama") != "Noteclub") {
            hedef.deleteRecursively()
            throw YedekHatasi("yabanci", "Noteclub yedeği değil")
        }
        return b
    }

    private fun yaz(z: ZipInputStream, f: File, hedef: File) {
        FileOutputStream(f).use { o ->
            val b = ByteArray(1 shl 16)
            var n = 0L
            while (true) {
                val k = z.read(b)
                if (k < 0) break
                o.write(b, 0, k)
                n += k
                // Telefonu tıka basa doldurmadan dur.
                if (n % (1 shl 22) < k && hedef.usableSpace < (32L shl 20)) {
                    throw YedekHatasi("yer", "Yer yok")
                }
            }
        }
    }

    fun ad(c: Context, tur: String) =
        "${yer(c)} $tur ${SimpleDateFormat("yyyy-MM-dd HH.mm.ss", Locale.ROOT).format(Date())}.zip"

    /** Belgeler içindeki klasör, uygulamanın telefondaki adıyla açılır. */
    private fun yer(c: Context) = c.applicationInfo.loadLabel(c.packageManager)
        .toString().replace(Regex("[\\\\/:*?\"<>|]"), " ").trim()

    /** Telefonun Belgeler klasörüne yazar; dosyanın adresini döndürür. */
    fun belgelere(c: Context): Uri {
        val ad = ad(c, "yedek")
        if (Build.VERSION.SDK_INT < 29) {
            @Suppress("DEPRECATION")
            val k = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS), yer(c),
            )
            if (!k.isDirectory && !k.mkdirs()) throw YedekHatasi("izin", "Klasör açılamadı")
            val f = File(k, ad)
            try {
                FileOutputStream(f).use { yap(c, it) }
            } catch (e: Exception) {
                f.delete()
                throw e
            }
            return Uri.fromFile(f)
        }
        val r = c.contentResolver
        val u = r.insert(
            MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY),
            ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, ad)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/zip")
                put(
                    MediaStore.MediaColumns.RELATIVE_PATH,
                    "${Environment.DIRECTORY_DOCUMENTS}/${yer(c)}",
                )
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            },
        ) ?: throw YedekHatasi("yer", "Dosya açılamadı")
        try {
            r.openOutputStream(u)!!.use { yap(c, it) }
            r.update(
                u, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null,
            )
            return u
        } catch (e: Exception) {
            r.delete(u, null, null)
            throw e
        }
    }

    /** Uygulamanın kendi içindeki yedek; son üçü durur. */
    fun iceride(c: Context, tut: Int = 3): File {
        val k = klasor(c)
        val gerek = boyut(c) + (32L shl 20)
        var eski = yedekler(c)
        // Yer azsa en eski yedeklerden vazgeçilir, sonuncusu hep kalır.
        while (k.usableSpace < gerek && eski.size > 1) {
            eski.last().delete()
            eski = yedekler(c)
        }
        if (k.usableSpace < gerek) throw YedekHatasi("yer", "Yer yok")
        val g = File(k, "yarim.tmp")
        try {
            FileOutputStream(g).use { yap(c, it) }
            val f = File(k, ad(c, "otomatik"))
            if (!g.renameTo(f)) throw YedekHatasi("yer", "Yazılamadı")
            yedekler(c).drop(tut).forEach { it.delete() }
            return f
        } finally {
            g.delete()
        }
    }

    /** En yenisi başta. */
    fun yedekler(c: Context): List<File> =
        klasor(c).listFiles()?.filter { it.name.endsWith(".zip") }?.sortedByDescending { it.name }
            ?: emptyList()
}
