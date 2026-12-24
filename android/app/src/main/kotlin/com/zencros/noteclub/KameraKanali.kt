package com.zencros.noteclub

import android.app.Activity
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.Surface
import androidx.camera.core.AspectRatio
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.SurfaceRequest
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.lifecycle.LifecycleOwner
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * Belge tarama kamerası: canlı görüntü, kenar bulma için küçük gri kareler ve
 * tam boy fotoğraf. Görüntü telefondan çıkmaz.
 */
class KameraKanali(
    private val a: Activity,
    m: BinaryMessenger,
    private val dokular: TextureRegistry,
) {
    private val kanal = MethodChannel(m, "noteclub/kamera")
    private val ana = Handler(Looper.getMainLooper())
    private val anaYurutucu = Executor { ana.post(it) }
    private val is_ = Executors.newSingleThreadExecutor()
    private var doku: TextureRegistry.SurfaceProducer? = null
    private var saglayici: ProcessCameraProvider? = null
    private var kamera: Camera? = null
    private var ceken: ImageCapture? = null

    /** Uygulama önceki kareyi bitirmeden yenisi yollanmaz. */
    @Volatile
    private var mesgul = false

    init {
        kanal.setMethodCallHandler { c, sonuc ->
            when (c.method) {
                "ac" -> ac(c.arguments as? Boolean ?: false, sonuc)
                "cek" -> cek(c.arguments as String, sonuc)
                "isik" -> {
                    kamera?.cameraControl?.enableTorch(c.arguments as Boolean)
                    sonuc.success(null)
                }
                "kapat" -> {
                    kapat()
                    sonuc.success(null)
                }
                else -> sonuc.notImplemented()
            }
        }
    }

    private fun ac(hizli: Boolean, sonuc: MethodChannel.Result) {
        val f = ProcessCameraProvider.getInstance(a as Context)
        f.addListener({
            try {
                bagla(f.get(), hizli, sonuc)
            } catch (e: Exception) {
                kapat()
                sonuc.error("kamera", e.message, null)
            }
        }, anaYurutucu)
    }

    private fun bagla(p: ProcessCameraProvider, hizli: Boolean, sonuc: MethodChannel.Result) {
        kapat()
        saglayici = p
        if (!p.hasCamera(CameraSelector.DEFAULT_BACK_CAMERA)) {
            return sonuc.error("yok", "Arka kamera yok", null)
        }
        val oran = ResolutionSelector.Builder()
            .setAspectRatioStrategy(
                AspectRatioStrategy(AspectRatio.RATIO_4_3, AspectRatioStrategy.FALLBACK_RULE_AUTO),
            )
            .build()
        @Suppress("DEPRECATION")
        val yon = a.windowManager.defaultDisplay?.rotation ?: Surface.ROTATION_0
        val onizleme = Preview.Builder().setResolutionSelector(oran).setTargetRotation(yon).build()
        val cekim = ImageCapture.Builder()
            .setCaptureMode(
                if (hizli) ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY
                else ImageCapture.CAPTURE_MODE_MAXIMIZE_QUALITY,
            )
            .setResolutionSelector(oran)
            .setTargetRotation(yon)
            .build()
        val bakan = ImageAnalysis.Builder()
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setResolutionSelector(oran)
            .setTargetRotation(yon)
            .build()
        bakan.setAnalyzer(is_) { kare(it) }

        val d = dokular.createSurfaceProducer()
        doku = d
        var verildi = false
        onizleme.setSurfaceProvider(anaYurutucu) { istek ->
            yuzeyVer(istek, d)
            if (!verildi) {
                verildi = true
                val c = istek.camera.cameraInfo
                sonuc.success(
                    mapOf(
                        "doku" to d.id(),
                        "en" to istek.resolution.width,
                        "boy" to istek.resolution.height,
                        "donus" to c.getSensorRotationDegrees(yon),
                        "kendiDoner" to d.handlesCropAndRotation(),
                        "isik" to c.hasFlashUnit(),
                    ),
                )
            }
        }
        mesgul = false
        ceken = cekim
        kamera = p.bindToLifecycle(
            a as LifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, onizleme, cekim, bakan,
        )
    }

    private fun yuzeyVer(istek: SurfaceRequest, d: TextureRegistry.SurfaceProducer) {
        d.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() {}

            override fun onSurfaceCleanup() {
                istek.invalidate()
            }
        })
        d.setSize(istek.resolution.width, istek.resolution.height)
        val y = d.forcedNewSurface
        istek.provideSurface(y, is_) { y.release() }
    }

    /** Parlaklık katmanını küçültür, dik çevirir ve uygulamaya yollar. */
    private fun kare(i: ImageProxy) {
        i.use {
            if (mesgul) return
            mesgul = true
            val p = i.planes[0]
            val b = p.buffer
            val adim = maxOf(1, maxOf(i.width, i.height) / 256)
            val en = i.width / adim
            val boy = i.height / adim
            val don = i.imageInfo.rotationDegrees
            val yatik = don == 90 || don == 270
            val yen = if (yatik) boy else en
            val yboy = if (yatik) en else boy
            val v = ByteArray(yen * yboy)
            for (y in 0 until yboy) {
                for (x in 0 until yen) {
                    val sx: Int
                    val sy: Int
                    when (don) {
                        90 -> { sx = y; sy = boy - 1 - x }
                        180 -> { sx = en - 1 - x; sy = boy - 1 - y }
                        270 -> { sx = en - 1 - y; sy = x }
                        else -> { sx = x; sy = y }
                    }
                    v[y * yen + x] = b.get(sy * adim * p.rowStride + sx * adim * p.pixelStride)
                }
            }
            ana.post {
                kanal.invokeMethod(
                    "kare",
                    mapOf("en" to yen, "boy" to yboy, "veri" to v),
                    object : MethodChannel.Result {
                        override fun success(r: Any?) { mesgul = false }
                        override fun error(k: String, m: String?, d: Any?) { mesgul = false }
                        override fun notImplemented() { mesgul = false }
                    },
                )
            }
        }
    }

    private fun cek(yol: String, sonuc: MethodChannel.Result) {
        val c = ceken ?: return sonuc.error("kamera", "Kamera kapalı", null)
        c.takePicture(
            ImageCapture.OutputFileOptions.Builder(File(yol)).build(),
            is_,
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(r: ImageCapture.OutputFileResults) {
                    ana.post { sonuc.success(null) }
                }

                override fun onError(e: ImageCaptureException) {
                    ana.post { sonuc.error("cekim", e.message, null) }
                }
            },
        )
    }

    fun kapat() {
        saglayici?.unbindAll()
        kamera = null
        ceken = null
        doku?.release()
        doku = null
    }

    fun birak() {
        kapat()
        kanal.setMethodCallHandler(null)
        is_.shutdown()
    }
}
