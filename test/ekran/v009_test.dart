@Tags(['ekran'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/yedek/yedek.dart';

import '../sahte.dart';
import '../yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v009 $tema', (t) async {
      final kapi = KilitKapisi.ornek = SahteKilit()..parmak_ = true;
      YedekKapisi.ornek = SahteYedek(geciciKlasor())
        ..yedekler = [
          for (var i = 1; i < 4; i++)
            (
              yol: '$i',
              zaman: DateTime(2026, 12, 24 - i, 3),
              boyut: 12400000 - i * 700000,
            ),
        ];
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.ayarYaz('kilit_sifre', await kapi.ozet('1234'));
        await d.ayarYaz('kilit_acik', '1');
        final f = await d.klasorEkle('Fizik');
        final g = await d.klasorEkle('Kişisel notlar');
        await d.sayfaEkle(SayfaTuru.not, klasorId: f.id, baslik: 'Dalgalar');
        final a = await d.sayfaEkle(SayfaTuru.not, baslik: 'Günlük');
        await d.sayfaEkle(SayfaTuru.not, baslik: 'Alışveriş', ozet: 'süt');
        await d.kilitle(Secim(klasorler: {g.id}, sayfalar: {a.id}), true);
      });
      await t.uygulamayiAc(d);
      await t.tap(dugme('5'));
      await t.tap(dugme('5'));
      await t.pumpAndSettle();
      await t.cek('v009_${tema}_1_kilit');
      await t.tap(dugme('5'));
      await t.tap(dugme('5'));
      await t.bekle();
      await t.cek('v009_${tema}_2_yanlis');
      for (final h in '1234'.split('')) {
        await t.tap(dugme(h));
      }
      await t.bekle();
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.cek('v009_${tema}_3_kitaplik');
      await t.runAsync(() => d.ayarYaz('gorunum', 'kutular'));
      await t.pumpAndSettle();
      await t.cek('v009_${tema}_4_kutular');
      await t.tap(dugme('Ana sayfa'));
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      await t.bekle();
      await t.cek('v009_${tema}_5_ayarlar');
      await t.tap(dugme(RegExp('^Uygulama kilidi')));
      await t.pumpAndSettle();
      await t.cek('v009_${tema}_6_kilit_ayari');
      await t.tap(dugme('Geri').last);
      await t.pumpAndSettle();
      await t.tap(dugme(RegExp('^Klasör renkleri')));
      await t.pumpAndSettle();
      await t.tap(find.text('Hep aynı renk'));
      await t.pumpAndSettle();
      await t.cek('v009_${tema}_7_renkler');
      await t.tap(dugme('Geri').last);
      await t.pumpAndSettle();
      await t.tap(dugme('Yedekten geri yükle'));
      await t.pumpAndSettle();
      await t.bekle();
      await t.cek('v009_${tema}_8_geri');
    });
  }
}
