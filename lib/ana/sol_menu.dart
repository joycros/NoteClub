import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ayarlar/ayarlar_sayfasi.dart';
import '../kitaplik/cop_sayfasi.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'ozellestir.dart';

/// Sol üstteki kutucuk düğmesinin menüsü.
Future<void> solMenuAc(BuildContext context, {required double ust}) {
  final kok = context;
  return ustMenu<void>(
    context,
    ust: ust,
    sol: 16,
    genislik: 272,
    icerik: (context) {
      final r = context.renk;
      void kapatVe(VoidCallback f) {
        Navigator.pop(context);
        if (kok.mounted) f();
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.surguler,
              ad: 'Ana sayfayı özelleştir'.tr,
              onTap: () => kapatVe(() => ozellestirAc(kok)),
            ),
            MenuSatiri(
              simge: r.koyu ? S.ay : S.gunes,
              ad: 'Tema'.tr,
              bilgi: r.koyu ? 'Koyu@tema'.tr : 'Açık@tema'.tr,
              onTap: () => context.depoOku.ayarYaz(
                'tema',
                (r.koyu ? TemaSecimi.acik : TemaSecimi.koyu).name,
              ),
            ),
            MenuSatiri(
              simge: S.cop,
              ad: 'Çöp kutusu'.tr,
              onTap: () => kapatVe(
                () => Navigator.of(kok).push(
                  MaterialPageRoute<void>(builder: (_) => const CopSayfasi()),
                ),
              ),
            ),
            MenuSatiri(
              simge: S.cark,
              ad: 'Ayarlar'.tr,
              onTap: () => kapatVe(
                () => Navigator.of(kok).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AyarlarSayfasi(),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
