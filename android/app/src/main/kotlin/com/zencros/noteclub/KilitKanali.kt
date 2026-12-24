package com.zencros.noteclub

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.Executors
import javax.crypto.KeyGenerator
import javax.crypto.Mac
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

/**
 * Şifre, parmak izi ve son uygulamalar önizlemesi. Şifrenin kendisi hiçbir
 * yere yazılmaz: telefonun anahtar deposundaki, dışarı çıkamayan bir anahtarla
 * karılmış özeti saklanır. Özet başka telefonda işe yaramaz.
 */
class KilitKanali(private val a: Activity, m: BinaryMessenger) {
    private val kanal = MethodChannel(m, "noteclub/kilit")
    private val is_ = Executors.newSingleThreadExecutor()
    private val ana = Handler(Looper.getMainLooper())
    private var bekleyen: MethodChannel.Result? = null

    init {
        kanal.setMethodCallHandler { c, s ->
            when (c.method) {
                "ozet" -> arkada(s) { ozet(c.arguments as String) }
                "dogrula" -> arkada(s) {
                    dogrula(c.argument<String>("sifre")!!, c.argument<String>("kayit")!!)
                }
                "parmakVar" -> s.success(parmakVar())
                "parmak" -> parmak(c.arguments as String, s)
                "telefonKilidiVar" -> s.success(anahtarci().isDeviceSecure)
                "telefonKilidi" -> telefonKilidi(c.arguments as String, s)
                "gizle" -> {
                    gizle(c.arguments as Boolean)
                    s.success(null)
                }
                else -> s.notImplemented()
            }
        }
    }

    /**
     * Uygulama kendi açtığı galeri, dosya ya da paylaşma ekranına geçiyor.
     * Resim seçici bunu arka iş parçacığından çağırır; Flutter'a yalnız ana
     * iş parçacığından haber verilebilir.
     */
    fun disari() {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            kanal.invokeMethod("disari", null)
        } else {
            ana.post { kanal.invokeMethod("disari", null) }
        }
    }

    fun birak() {
        kanal.setMethodCallHandler(null)
        is_.shutdown()
    }

    private fun arkada(s: MethodChannel.Result, f: () -> Any) = is_.execute {
        try {
            val r = f()
            ana.post { s.success(r) }
        } catch (e: Exception) {
            ana.post { s.error("kilit", e.message, null) }
        }
    }

    private fun ozet(sifre: String): String {
        val tuz = ByteArray(16).also { SecureRandom().nextBytes(it) }
        // Anahtar deposu bozuk olan tek tük telefonda yavaş özet kullanılır.
        val (tur, b) = try {
            "k" to depoyla(sifre, tuz)
        } catch (e: Exception) {
            "p" to yavas(sifre, tuz)
        }
        return "$tur:${yaz(tuz)}:${yaz(b)}"
    }

    private fun dogrula(sifre: String, kayit: String): Boolean {
        val (tur, tuz, b) = kayit.split(":")
        val t = Base64.decode(tuz, Base64.NO_WRAP)
        val y = if (tur == "k") depoyla(sifre, t) else yavas(sifre, t)
        return MessageDigest.isEqual(y, Base64.decode(b, Base64.NO_WRAP))
    }

    private fun yaz(b: ByteArray) = Base64.encodeToString(b, Base64.NO_WRAP)

    private fun depoyla(sifre: String, tuz: ByteArray): ByteArray {
        val m = Mac.getInstance("HmacSHA256")
        m.init(anahtar())
        m.update(tuz)
        return m.doFinal(sifre.toByteArray())
    }

    private fun anahtar(): SecretKey {
        val k = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (k.getKey(AD, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore")
            .apply { init(KeyGenParameterSpec.Builder(AD, KeyProperties.PURPOSE_SIGN).build()) }
            .generateKey()
    }

    private fun yavas(sifre: String, tuz: ByteArray) =
        SecretKeyFactory.getInstance("PBKDF2WithHmacSHA1")
            .generateSecret(PBEKeySpec(sifre.toCharArray(), tuz, 200_000, 256)).encoded

    private fun anahtarci() = a.getSystemService(KeyguardManager::class.java)

    private fun parmakVar(): Boolean = try {
        when {
            Build.VERSION.SDK_INT >= 30 ->
                a.getSystemService(BiometricManager::class.java)
                    .canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_WEAK) ==
                    BiometricManager.BIOMETRIC_SUCCESS
            Build.VERSION.SDK_INT == 29 ->
                @Suppress("DEPRECATION")
                a.getSystemService(BiometricManager::class.java).canAuthenticate() ==
                    BiometricManager.BIOMETRIC_SUCCESS
            Build.VERSION.SDK_INT == 28 -> eskiParmakVar()
            else -> false
        }
    } catch (e: Exception) {
        false
    }

    @Suppress("DEPRECATION")
    private fun eskiParmakVar() =
        a.packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT) &&
            a.getSystemService(android.hardware.fingerprint.FingerprintManager::class.java)
                ?.hasEnrolledFingerprints() == true

    /** Sonuç: "tamam", "vazgec" ya da çok denenince "cok". */
    private fun parmak(baslik: String, s: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 28 || !parmakVar()) return s.success("vazgec")
        var bitti = false
        fun bitir(r: String) {
            if (!bitti) {
                bitti = true
                s.success(r)
            }
        }
        val b = BiometricPrompt.Builder(a)
            .setTitle(baslik)
            .setNegativeButton(
                Metinler.al(a, "sifreyle", "Şifreyle aç"), a.mainExecutor,
            ) { _, _ -> bitir("vazgec") }
        if (Build.VERSION.SDK_INT >= 30) {
            b.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK)
        }
        try {
            b.build().authenticate(
                CancellationSignal(),
                a.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult?) =
                        bitir("tamam")

                    override fun onAuthenticationError(kod: Int, m: CharSequence?) = bitir(
                        if (kod == BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT ||
                            kod == BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT
                        ) "cok" else "vazgec",
                    )
                },
            )
        } catch (e: Exception) {
            bitir("vazgec")
        }
    }

    private fun telefonKilidi(baslik: String, s: MethodChannel.Result) {
        @Suppress("DEPRECATION")
        val i = anahtarci().createConfirmDeviceCredentialIntent(baslik, null)
        if (i == null || bekleyen != null) return s.success(false)
        bekleyen = s
        try {
            @Suppress("DEPRECATION")
            a.startActivityForResult(i, KOD)
        } catch (e: Exception) {
            bekleyen = null
            s.success(false)
        }
    }

    fun geldi(kod: Int, durum: Int): Boolean {
        if (kod != KOD) return false
        bekleyen?.success(durum == Activity.RESULT_OK)
        bekleyen = null
        return true
    }

    /**
     * Son uygulamalarda içerik görünmesin. Eski Android'de bunun tek yolu
     * ekran görüntüsünü de kapatan ayardır.
     */
    private fun gizle(gizli: Boolean) {
        if (Build.VERSION.SDK_INT >= 33) {
            a.setRecentsScreenshotEnabled(!gizli)
        } else if (gizli) {
            a.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            a.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    companion object {
        private const val KOD = 4303
        private const val AD = "noteclub_kilit"

        /** Dönüşü beklenen, uygulamanın kendi açtığı ekran mı? */
        fun kendiEkrani(i: Intent?, kod: Int) =
            kod >= 0 || i?.action == Intent.ACTION_CHOOSER
    }
}
