package com.zencros.noteclub

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Locale

/** Kurulu hatırlatmaların kaydı ve alarmları. Uygulama kapalıyken de çalışır. */
object Hatirlatmalar {
    private const val KANAL = "hatirlatma"

    private fun kayit(c: Context) = c.getSharedPreferences("hatirlatmalar", Context.MODE_PRIVATE)

    fun numaralar(c: Context) = kayit(c).all.keys.mapNotNull { it.toIntOrNull() }

    /** Saat yerel yazılır: "2026-12-24 17:00". Dilim değişse de aynı saatte gelir. */
    private fun zaman(yerel: String): Long? = try {
        SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.ROOT).parse(yerel)?.time
    } catch (e: Exception) {
        null
    }

    @Synchronized
    fun planla(c: Context, no: Int, yerel: String, baslik: String, metin: String, hedef: String) {
        val j = JSONObject()
            .put("an", yerel).put("baslik", baslik).put("metin", metin).put("hedef", hedef)
        kayit(c).edit().putString("$no", j.toString()).commit()
        zaman(yerel)?.let { alarm(c, no, it) }
    }

    @Synchronized
    fun iptal(c: Context, no: Int) {
        kayit(c).edit().remove("$no").commit()
        c.getSystemService(AlarmManager::class.java)?.cancel(niyet(c, no))
        bildirimci(c).cancel(no)
    }

    private fun niyet(c: Context, no: Int) = PendingIntent.getBroadcast(
        c, no,
        Intent(c, HatirlatmaAlici::class.java).setAction("com.zencros.noteclubgo.HATIRLAT")
            .putExtra("no", no),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun alarm(c: Context, no: Int, an: Long) {
        val a = c.getSystemService(AlarmManager::class.java) ?: return
        val p = niyet(c, no)
        val tam = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || a.canScheduleExactAlarms()
        try {
            if (tam) a.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, an, p)
            else a.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, an, p)
        } catch (e: SecurityException) {
            a.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, an, p)
        }
    }

    /** Telefon açılınca, uygulama güncellenince ya da saat değişince. */
    @Synchronized
    fun yenidenKur(c: Context) {
        val simdi = System.currentTimeMillis()
        for (no in numaralar(c)) {
            val an = oku(c, no)?.let { zaman(it.getString("an")) }
            when {
                an == null -> iptal(c, no)
                // Telefon kapalıyken zamanı geçen hatırlatma kaybolmaz.
                an <= simdi -> goster(c, no)
                else -> alarm(c, no, an)
            }
        }
    }

    private fun oku(c: Context, no: Int): JSONObject? = try {
        kayit(c).getString("$no", null)?.let { JSONObject(it) }
    } catch (e: Exception) {
        null
    }

    @Synchronized
    fun goster(c: Context, no: Int) {
        val j = oku(c, no) ?: return
        kayit(c).edit().remove("$no").commit()
        kanalAc(c)
        val ac = PendingIntent.getActivity(
            c, no,
            Intent(c, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("hedef", j.optString("hedef")),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, KANAL)
        } else {
            Notification.Builder(c).setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }
        val n = b.setSmallIcon(R.drawable.bildirim)
            .setContentTitle(j.optString("baslik"))
            .setContentText(j.optString("metin"))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(ac)
            .setAutoCancel(true)
            .setShowWhen(true)
            .build()
        try {
            bildirimci(c).notify(no, n)
        } catch (e: SecurityException) {
            // İzin sonradan kapatılmış.
        }
    }

    fun bildirimci(c: Context) = c.getSystemService(NotificationManager::class.java)!!

    fun kanalAc(c: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        bildirimci(c).createNotificationChannel(
            NotificationChannel(
                KANAL,
                Metinler.al(c, "kanal", "Hatırlatmalar"),
                NotificationManager.IMPORTANCE_HIGH,
            )
                .apply { description = Metinler.al(c, "kanalAciklama", "Saatli görev ve etkinlikler") },
        )
    }
}

class HatirlatmaAlici : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action == "com.zencros.noteclubgo.HATIRLAT") {
            Hatirlatmalar.goster(c, i.getIntExtra("no", 0))
        } else {
            Hatirlatmalar.yenidenKur(c)
        }
    }
}

/** Uygulamanın hatırlatma kurduğu ve bildirime dokunulduğunu öğrendiği kapı. */
class HatirlatmaKanali(private val a: Activity, m: BinaryMessenger) {
    private val kanal = MethodChannel(m, "noteclub/bildirim")
    private var bekleyen: MethodChannel.Result? = null

    init {
        kanal.setMethodCallHandler { g, sonuc ->
            when (g.method) {
                "kur" -> {
                    Hatirlatmalar.kanalAc(a)
                    sonuc.success(hedef(a.intent))
                }
                "izinVar" -> sonuc.success(Hatirlatmalar.bildirimci(a).areNotificationsEnabled())
                "izinIste" -> izinIste(sonuc)
                "ayarlar" -> {
                    ayarlar()
                    sonuc.success(null)
                }
                "bekleyenler" -> sonuc.success(Hatirlatmalar.numaralar(a))
                "planla" -> {
                    Hatirlatmalar.planla(
                        a, g.argument("no")!!, g.argument("an")!!, g.argument("baslik")!!,
                        g.argument("metin")!!, g.argument("hedef")!!,
                    )
                    sonuc.success(null)
                }
                "iptal" -> {
                    Hatirlatmalar.iptal(a, g.arguments as Int)
                    sonuc.success(null)
                }
                else -> sonuc.notImplemented()
            }
        }
    }

    /** Bildirimle açıldıysa gidilecek yer; bir kez okunur. */
    private fun hedef(i: Intent?): String? {
        if (i == null || i.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        val h = i.getStringExtra("hedef")
        i.removeExtra("hedef")
        return h
    }

    fun yeniNiyet(i: Intent) {
        hedef(i)?.let { kanal.invokeMethod("dokunuldu", it) }
    }

    private fun izinIste(sonuc: MethodChannel.Result) {
        val acik = Hatirlatmalar.bildirimci(a).areNotificationsEnabled()
        if (acik || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            a.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return sonuc.success(acik)
        }
        bekleyen?.success(false)
        bekleyen = sonuc
        a.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), IZIN)
    }

    fun izinSonucu(kod: Int): Boolean {
        if (kod != IZIN) return false
        bekleyen?.success(Hatirlatmalar.bildirimci(a).areNotificationsEnabled())
        bekleyen = null
        return true
    }

    private fun ayarlar() {
        val i = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, a.packageName)
        } else {
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${a.packageName}"),
            )
        }
        a.startActivity(i)
    }

    companion object {
        const val IZIN = 7101
    }
}
