@Tags(['ekran'])
library;

// Çizim şeridi: telefon, küçük telefon, tablet; iki tema, beyaz kâğıt.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ornek/ornekler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  for (final (ad, tema, dil, boyut) in [
    ('koyu', 'koyu', 'tr', const Size(360, 780)),
    ('acik', 'acik', 'tr', const Size(360, 780)),
    ('kucuk', 'koyu', 'tr', const Size(320, 600)),
    ('yatay', 'koyu', 'tr', const Size(1280, 800)),
    ('dikey', 'koyu', 'tr', const Size(800, 1280)),
    ('arapca', 'koyu', 'ar', const Size(360, 780)),
  ]) {
    testWidgets('şerit $ad', (t) async {
      final d = (await t.runAsync(() async {
        final d = await depoAc();
        await d.ayarYaz('tema', tema);
        await d.ayarYaz('dil', dil);
        await ornekleriEkle(d);
        return d;
      }))!;
      final c = d.sayfalar.firstWhere((s) => s.tur == SayfaTuru.cizim);
      await t.uygulamayiAc(d, boyut: boyut, oran: 2.5, alt: 16);
      sayfaAc(Kabuk.anahtar.currentContext!, c.id).ignore();
      await t.bekle();
      await t.gorun(find.byType(CizimAlani));
      // Kurşunun dokusu ayrı iş parçacığında hazırlanır.
      await t.bekle(400);
      await t.bekle();
      await t.cek('serit_${ad}_1_acilis');
      if (dil == 'tr') {
        await t.aracSec('Gezinme');
        await t.pump(const Duration(seconds: 3));
        await t.pumpAndSettle();
        await t.cek('serit_${ad}_2_gezinme');
        await t.aracSec('Kalem');
        await t.aracSec('Kalem');
        for (final x in ['Kurşun kalem', 'Fırça', 'Dolma kalem']) {
          await t.tap(dugme(x));
          await t.pumpAndSettle();
          await t.bekle();
          await t.cek('serit_${ad}_3_${x.split(' ').first.toLowerCase()}');
        }
        await t.aracSec('Kalem');
        await t.aracSec('Araç şeridini düzenle');
        await t.cek('serit_${ad}_4_duzen');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await t.cek('serit_${ad}_5_son');
      }
      expect(Murekkep.adlar, isNotEmpty);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });
  }
}
