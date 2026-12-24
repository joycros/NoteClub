package com.zencros.noteclub

import android.content.Context

/**
 * Bildirimlerde ve izin pencerelerinde görünen birkaç yazı. Uygulama açılınca
 * seçili dilde gelir ve saklanır; hatırlatma, uygulama kapalıyken de doğru
 * dilde çıkar.
 */
object Metinler {
    private fun kayit(c: Context) = c.getSharedPreferences("metinler", Context.MODE_PRIVATE)

    fun koy(c: Context, m: Map<*, *>) {
        val e = kayit(c).edit()
        for ((k, v) in m) if (k is String && v is String) e.putString(k, v)
        e.apply()
    }

    fun al(c: Context, ad: String, yoksa: String): String = kayit(c).getString(ad, null) ?: yoksa
}
