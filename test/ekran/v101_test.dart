@Tags(['ekran'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/kitaplik/klasor_sec.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Future<Klasor> dersler(Depo d) async {
  final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
  final m = await d.klasorEkle('Matematik', renk: VurguRenk.mavi);
  await d.klasorEkle('Kimya', renk: VurguRenk.lila);
  final e = await d.klasorEkle('Elektrik', ustId: f.id);
  final k = await d.klasorEkle('Mekanik', ustId: f.id);
  await d.klasorEkle('Dalgalar', ustId: f.id);
  await d.klasorEkle('Devreler', ustId: e.id);
  for (final (kl, n) in [(e, 4), (k, 6), (m, 3), (f, 1)]) {
    for (var i = 0; i < n; i++) {
      await d.sayfaEkle(
        SayfaTuru.not,
        klasorId: kl.id,
        baslik: '${kl.ad} ${i + 1}',
      );
    }
  }
  await d.sayfaEkle(SayfaTuru.not, baslik: 'Ders programı');
  return f;
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final (ad, tema, boyut, yazi) in [
    ('koyu', 'koyu', telefon, 1.0),
    ('acik', 'acik', telefon, 1.0),
    ('kucuk_buyukyazi', 'koyu', const Size(320, 568), 1.6),
    ('tablet_dikey', 'koyu', const Size(800, 1280), 1.0),
    ('tablet_yatay', 'acik', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('v101 $ad', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => d.ayarYaz('tema', tema));
      await t.runAsync(() => dersler(d));
      await t.uygulamayiAc(d, boyut: boyut, alt: 16);
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_1_menu');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Not'));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_2_ekle');
      await t.dragUntilVisible(
        dugme(RegExp('^Dalgalar, ')),
        find.descendant(
          of: find.byType(KlasorSecici),
          matching: find.byType(ListView),
        ),
        const Offset(0, -40),
      );
      await t.pumpAndSettle();
      await t.tap(dugme(RegExp('^Dalgalar, ')));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_3_bos');
      for (var i = 0; i < 4; i++) {
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
      }
      await t.longPress(find.text('Elektrik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Taşı'));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_4_tasi');
      await t.runAsync(() => d.alanEkle('İş'));
      await t.pumpAndSettle();
      await t.tap(dugme('Alanlar yerine dön'));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_5_alanlar');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });

    testWidgets('v101 geçmiş $ad', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        final n = await d.sayfaEkle(SayfaTuru.not, baslik: 'Alışveriş');
        for (final x in ['süt', 'süt, ekmek', 'süt, ekmek, peynir', 'bitti']) {
          await d.sayfaKaydet(n.id, icerik: x, ozet: x);
          await d.cikistaSakla(n.id);
        }
      });
      await t.uygulamayiAc(d, boyut: boyut, alt: 16);
      sayfaAc(Kabuk.anahtar.currentContext!, d.sayfalar.single.id).ignore();
      await t.bekle();
      await t.bekle();
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      await t.ensureVisible(dugme('Sürüm geçmişi'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sürüm geçmişi'));
      await t.bekle();
      await t.bekle();
      await t.cek('v101_${ad}_6_gecmis');
      await t.tap(dugme('Geçmişi temizle'));
      await t.pumpAndSettle();
      await t.cek('v101_${ad}_7_temizle');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });
  }
}
