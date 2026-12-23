@Tags(['ekran'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';

import '../gorev_test.dart' show SahteBildirimler;
import '../yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v006 $tema', (t) async {
      Bildirimler.ornek = SahteBildirimler()..izin = true;
      final d = (await t.runAsync(depoAc))!;
      final b = gunBasi(DateTime.now());
      DateTime g(int n) => DateTime(b.year, b.month, b.day + n);
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
        for (final (ad, n, saat, renk, bitti, etkinlik) in [
          ('Fizik ödevini bitir', 0, 17 * 60, VurguRenk.sari, false, false),
          ('Elektronik deney raporu', 0, 20 * 60, VurguRenk.mavi, false, false),
          (
            'Kitapları kütüphaneye bırak',
            0,
            null,
            VurguRenk.pembe,
            true,
            false,
          ),
          ('Breadboard ve direnç al', 3, null, VurguRenk.mavi, false, false),
          (
            'Vize konularını tekrar et',
            5,
            19 * 60,
            VurguRenk.sari,
            false,
            false,
          ),
          ('Proje teslimi', 16, 17 * 60, VurguRenk.mavi, false, false),
          ('Konser', 1, 21 * 60, VurguRenk.lila, false, true),
        ]) {
          final x = await d.gorevEkle(
            ad: ad,
            gun: g(n),
            saat: saat,
            renk: renk,
            etkinlik: etkinlik,
          );
          if (bitti) await d.gorevTamamla(x.id, true);
        }
      });
      await t.uygulamayiAc(d);
      await t.cek('v006_${tema}_1_ana');
      await t.tap(dugme('Görevler'));
      await t.pumpAndSettle();
      await t.cek('v006_${tema}_2_gorevler');
      await t.tap(dugme('Takvim'));
      await t.pumpAndSettle();
      await t.cek('v006_${tema}_3_takvim');
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Görev'));
      await t.pumpAndSettle();
      await t.cek('v006_${tema}_4_yeni');
      await t.tap(dugme('Tarih'));
      await t.pumpAndSettle();
      await t.cek('v006_${tema}_5_gun');
      Navigator.of(t.element(find.byType(TextField).first)).pop();
      await t.pumpAndSettle();
      await t.tap(dugme('Saat, yok'));
      await t.pumpAndSettle();
      await t.cek('v006_${tema}_6_saat');
      await t.pump(const Duration(seconds: 2));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });
  }
}
