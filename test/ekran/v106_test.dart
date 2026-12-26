@Tags(['ekran'])
library;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_sayfalari.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/cizim_parcasi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

/// Notun içindeki çizimler ve yeni aç kapa; onaylanan çizimlerle
/// karşılaştırmak için aynı içerik.
void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(CizimSayfalari.unut);

  for (final (ad, tema, boyut, yazi, dil) in [
    ('koyu', 'koyu', telefon, 1.0, 'tr'),
    ('acik', 'acik', telefon, 1.0, 'tr'),
    ('kucuk_buyukyazi', 'koyu', const Size(320, 640), 2.0, 'de'),
    ('arapca', 'koyu', telefon, 1.0, 'ar'),
    ('tablet_yatay', 'koyu', const Size(1280, 800), 1.0, 'tr'),
    ('tablet_dikey', 'koyu', const Size(800, 1280), 1.0, 'tr'),
  ]) {
    testWidgets('v106 $ad', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      Dil.simdi = Dil.values.byName(dil);
      addTearDown(() => Dil.simdi = Dil.tr);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.ayarYaz('dil', dil);
        final c = ornekCizer(koyu: tema == 'koyu');
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'Eğik düzlem');
        Future<void> yaz(String id, CizimBelgesi b) => cizimYaz(d, s.id, id, b);
        await yaz('cizim_a', c.ornek());
        await yaz('cizim_b', c.grafik());
        await yaz('cizim_c', CizimBelgesi([c.ornek().sayfalar.first]));
        final b = Document.blank()
          ..insert(
            [0],
            [
              paragraphNode(
                text: 'Cisme yerçekimi (G) ve yüzeyin tepkisi (N) etki eder.',
              ),
              cizimDugumu('cizim_a')..updateAttributes({
                CizimParcasi.aciklama: 'Şekil 1: Eğik düzlemdeki kuvvetler',
              }),
              paragraphNode(text: 'G hep aşağı doğrudur, N yüzeye diktir.'),
              cizimDugumu('cizim_b')..updateAttributes({
                CizimParcasi.aciklama: 'Şekil 1: Kuvvetler',
                CizimParcasi.yan: {
                  CizimParcasi.cizim: 'cizim_c',
                  CizimParcasi.aciklama: 'Şekil 2: Kalemler',
                },
              }),
              acKapaDugumu(kapali: true),
              acKapaDugumu(
                yazi: Delta()..insert('Elektrik alanı'),
                kapali: true,
              ),
              acKapaDugumu(
                yazi: Delta()..insert('Elektrik alanı'),
                kapali: true,
              )..insert(paragraphNode(text: 'iç')),
              acKapaDugumu(yazi: Delta()..insert('Elektrik alanı')),
              acKapaDugumu(yazi: Delta()..insert('Elektrik alanı'))..insert(
                paragraphNode(text: 'Birim yükün hissettiği kuvvettir.'),
              ),
              paragraphNode(text: 'Son satır'),
            ],
          );
        await d.sayfaKaydet(s.id, icerik: belgeYaz(b), ozet: belgeOzeti(b));
      });
      await t.uygulamayiAc(d, boyut: boyut, alt: 16);
      await t.dragFrom(
        Offset(boyut.width / 2, 400),
        Offset(0, yazi > 1 ? -240 : 0),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Eğik düzlem').first);
      await t.ilerle(12);
      await t.cek('v106_${ad}_1_orta');
      final kutu = find.byType(PageView).last;
      await t.longPress(kutu);
      await t.pumpAndSettle();
      await t.cek('v106_${ad}_2_menu');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      Future<void> kaydir(double y) async {
        await t.dragFrom(
          Offset(boyut.width / 2, boyut.height * .8),
          Offset(0, -y),
        );
        await t.ilerle(10);
      }

      for (var i = 0; i < 4; i++) {
        await kaydir(boyut.height * .55);
        await t.cek('v106_${ad}_${3 + i}');
      }
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });
  }
}
