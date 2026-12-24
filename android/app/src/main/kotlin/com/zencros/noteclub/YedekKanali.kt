package com.zencros.noteclub

import android.app.Activity
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.util.Calendar
import java.util.concurrent.Executors

class YedekKanali(private val a: Activity, m: BinaryMessenger) {
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())
    private val kanal = MethodChannel(m, "noteclub/yedek")
    private val c = a.applicationContext

    init {
        kanal.setMethodCallHandler { cagri, s ->
            when (cagri.method) {
                "otomatik" -> {
                    GeceYedegi.kur(c, cagri.arguments as Boolean)
                    s.success(null)
                }
                "durum" -> arkada(s) { durum() }
                "belgelere" -> arkada(s) {
                    val u = Yedek.belgelere(c)
                    Yedek.ayar(c).edit().putLong("sonElle", System.currentTimeMillis()).apply()
                    u.toString()
                }
                "iceride" -> arkada(s) { Yedek.iceride(c, 4).path }
                "geceyi_dene" -> arkada(s) { GeceYedegi.calis(c) }
                "coz" -> arkada(s) {
                    val b = FileInputStream(cagri.argument<String>("yol")!!).use {
                        Yedek.coz(it, File(cagri.argument<String>("hedef")!!))
                    }
                    mapOf(
                        "veri" to b.optInt("veri"),
                        "sayfa" to b.optInt("sayfa"),
                        "zaman" to b.optLong("zaman"),
                    )
                }
                "paylas" -> {
                    paylas(Uri.parse(cagri.arguments as String))
                    s.success(null)
                }
                else -> s.notImplemented()
            }
        }
    }

    fun birak() {
        kanal.setMethodCallHandler(null)
        is_.shutdown()
    }

    private fun arkada(s: MethodChannel.Result, f: () -> Any?) = is_.execute {
        try {
            val r = f()
            ana.post { s.success(r) }
        } catch (e: YedekHatasi) {
            ana.post { s.error(e.kod, e.message, null) }
        } catch (e: SecurityException) {
            ana.post { s.error("izin", e.message, null) }
        } catch (e: IOException) {
            // Yazarken çıkan hataların neredeyse hepsi dolu telefondandır.
            ana.post { s.error("yer", e.message, null) }
        } catch (e: Exception) {
            ana.post { s.error("olmadi", e.message, null) }
        }
    }

    private fun durum(): Map<String, Any?> {
        val y = Yedek.ayar(c)
        return mapOf(
            "son" to maxOf(y.getLong("sonElle", 0), y.getLong("sonOtomatik", 0)),
            "hata" to y.getString("hata", null),
            "yedekler" to Yedek.yedekler(c).map {
                mapOf("yol" to it.path, "zaman" to it.lastModified(), "boyut" to it.length())
            },
        )
    }

    private fun paylas(u: Uri) {
        val i = Intent(Intent.ACTION_SEND)
            .setType("application/zip")
            .putExtra(Intent.EXTRA_STREAM, u)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        i.clipData = android.content.ClipData.newRawUri("", u)
        a.startActivity(Intent.createChooser(i, null))
    }
}

/** Her gece bir kez, telefon boştayken çalışan otomatik yedek. */
class GeceYedegi : JobService() {
    override fun onStartJob(p: JobParameters): Boolean {
        Thread {
            calis(applicationContext)
            jobFinished(p, false)
            kur(applicationContext, true)
        }.start()
        return true
    }

    override fun onStopJob(p: JobParameters) = true

    companion object {
        private const val NO = 4401

        fun calis(c: Context): Boolean {
            if (!c.getDatabasePath("noteclub.db").exists() || !Yedek.degisti(c)) return false
            val y = Yedek.ayar(c)
            return try {
                Yedek.iceride(c)
                y.edit().putLong("sonOtomatik", System.currentTimeMillis()).remove("hata").apply()
                true
            } catch (e: Exception) {
                android.util.Log.w("Noteclub", "Gece yedeği alınamadı", e)
                y.edit().putString("hata", (e as? YedekHatasi)?.kod ?: "olmadi").apply()
                false
            }
        }

        fun kur(c: Context, acik: Boolean) {
            val j = c.getSystemService(JobScheduler::class.java)
            if (!acik) return j.cancel(NO)
            // Bekleyen iş ertelenmesin; yoksa sabahları açılan uygulama onu hep iter.
            if (j.getPendingJob(NO) != null) return
            val t = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 3)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                if (timeInMillis <= System.currentTimeMillis() + 60_000) add(Calendar.DATE, 1)
            }
            val bekle = t.timeInMillis - System.currentTimeMillis()
            j.schedule(
                JobInfo.Builder(NO, ComponentName(c, GeceYedegi::class.java))
                    .setMinimumLatency(bekle)
                    // Telefon bütün gece kapalıysa açılınca yapılır.
                    .setOverrideDeadline(bekle + 5 * 3_600_000L)
                    .setPersisted(true)
                    .build(),
            )
        }
    }
}
