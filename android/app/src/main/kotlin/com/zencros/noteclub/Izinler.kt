package com.zencros.noteclub

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel

/** İzin sorma. Sonuç: "var", "yok" ya da artık sorulamıyorsa "kapali". */
class Izinler(private val a: Activity) {
    private var bekleyen: Pair<String, MethodChannel.Result>? = null

    private fun adi(kisa: String) = when (kisa) {
        "mikrofon" -> Manifest.permission.RECORD_AUDIO
        "kamera" -> Manifest.permission.CAMERA
        "depolama" -> Manifest.permission.WRITE_EXTERNAL_STORAGE
        "sesler" ->
            if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO
            else Manifest.permission.READ_EXTERNAL_STORAGE
        else -> throw IllegalArgumentException(kisa)
    }

    fun varMi(kisa: String) =
        a.checkSelfPermission(adi(kisa)) == PackageManager.PERMISSION_GRANTED

    fun iste(kisa: String, sonuc: MethodChannel.Result) {
        if (varMi(kisa)) return sonuc.success("var")
        if (bekleyen != null) return sonuc.success("yok")
        bekleyen = kisa to sonuc
        a.requestPermissions(arrayOf(adi(kisa)), KOD)
    }

    fun geldi(kod: Int): Boolean {
        if (kod != KOD) return false
        val (kisa, sonuc) = bekleyen ?: return true
        bekleyen = null
        sonuc.success(
            when {
                varMi(kisa) -> "var"
                a.shouldShowRequestPermissionRationale(adi(kisa)) -> "yok"
                else -> "kapali"
            },
        )
        return true
    }

    fun ayarlariAc() {
        a.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", a.packageName, null),
            ),
        )
    }

    companion object {
        private const val KOD = 4301
    }
}
