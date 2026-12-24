import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kitaplik_ayari.dart';

const _siraSimgeleri = {
  Siralama.degisme: S.saat,
  Siralama.isim: S.adaGore,
  Siralama.tur: S.ture,
};

const _gorunumSimgeleri = {
  Gorunum.liste: S.satirlar,
  Gorunum.kutular: S.kutular,
};

/// Kitaplığın ⋯ menüsü: [dugme]nin altında, sağa yaslı küçük liste. Her satır
/// tek dokunuşla işini yapar ve menü kapanır.
Future<void> kitaplikMenusuAc(
  BuildContext context, {
  required Rect dugme,
  required VoidCallback klasorEkle,
  required VoidCallback sec,
}) {
  final en = MediaQuery.sizeOf(
    Navigator.of(context, rootNavigator: true).context,
  ).width;
  // Büyük yazıda liste de genişler ama ekrandan taşmaz.
  final genislik = math.min(
    MediaQuery.textScalerOf(context).scale(230),
    en - 32,
  );
  return ustMenu<void>(
    context,
    ust: dugme.bottom + 8,
    sag: math.min(
      Directionality.of(context) == TextDirection.rtl
          ? dugme.left
          : en - dugme.right,
      en - genislik - 16,
    ),
    genislik: genislik,
    icerik: (context) {
      final r = context.renk;
      final depo = context.depo;
      Widget satir(SimgeVeri s, String ad, VoidCallback f, {bool? secili}) =>
          Dokun(
            etiket: ad,
            secili: secili,
            kucul: .98,
            onTap: () {
              Navigator.pop(context);
              f();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    Simge(s, renk: r.yazi, boyut: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        ad,
                        style: TextStyle(
                          fontSize: 15.5,
                          height: 1.25,
                          color: r.yazi,
                        ),
                      ),
                    ),
                    if (secili ?? false) Simge(S.tik, renk: r.yazi, boyut: 20),
                  ],
                ),
              ),
            ),
          );
      final cizgi = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: SizedBox(height: 1, child: ColoredBox(color: r.cizgi)),
      );
      Widget baslik(String s) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 3),
          child: Text(s, style: TextStyle(fontSize: 13, color: r.ikincil)),
        ),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            satir(S.klasorEkle, 'Klasör ekle'.tr, klasorEkle),
            satir(S.secTik, 'Seç'.tr, sec),
            cizgi,
            baslik('Sırala'.tr),
            for (final s in Siralama.values)
              satir(
                _siraSimgeleri[s]!,
                s.ad,
                () => depo.siralamaYaz(s),
                secili: s == depo.siralama,
              ),
            cizgi,
            baslik('Görünüm@liste'.tr),
            for (final g in Gorunum.values)
              satir(
                _gorunumSimgeleri[g]!,
                g.ad,
                () => depo.gorunumYaz(g),
                secili: g == depo.gorunum,
              ),
          ],
        ),
      );
    },
  );
}
