import 'package:flutter/material.dart';

import '../ayarlar/ayar_parcalari.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kitaplik_ayari.dart';

/// Kitaplığın ⋯ menüsü. Sıra ve görünüm seçilince kapanmaz.
Future<void> kitaplikMenusuAc(
  BuildContext context, {
  required double ust,
  required VoidCallback klasorEkle,
  required VoidCallback sec,
}) => ustMenu<void>(
  context,
  ust: ust,
  sol: 16,
  sag: 16,
  icerik: (context) {
    final r = context.renk;
    final depo = context.depo;
    Widget kare(SimgeVeri s, String ad, VoidCallback f) => Expanded(
      child: Dokun(
        etiket: ad,
        onTap: () {
          Navigator.pop(context);
          f();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 70),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: r.koyu ? const Color(0x59000000) : const Color(0x12000000),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Simge(s, renk: r.yazi),
              const SizedBox(height: 6),
              Text(
                ad,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: r.yazi,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Widget baslik(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
      child: Text(s, style: TextStyle(fontSize: 13.5, color: r.ikincil)),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(13),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                kare(S.klasorEkle, 'Klasör ekle', klasorEkle),
                const SizedBox(width: 8),
                kare(S.secTik, 'Seç', sec),
              ],
            ),
            baslik('Sırala'),
            SecimHapi(
              secenekler: {for (final s in Siralama.values) s: s.ad},
              secili: depo.siralama,
              onSec: depo.siralamaYaz,
            ),
            baslik('Görünüm'),
            SecimHapi(
              secenekler: {for (final g in Gorunum.values) g: g.ad},
              secili: depo.gorunum,
              onSec: depo.gorunumYaz,
            ),
          ],
        ),
      ),
    );
  },
);
