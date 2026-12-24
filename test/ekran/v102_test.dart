@Tags(['ekran'])
library;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/palet.dart';
import 'package:noteclub/notlar/not_gorunumu.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/bilgi_kutusu.dart';
import 'package:noteclub/notlar/parcalar/tablo_islemleri.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Node doluTablo(List<List<String>> satirlar, {bool baslik = true}) {
  final t = tabloDugumu(
    satir: satirlar.length,
    sutun: satirlar.first.length,
    baslik: baslik,
  );
  for (final (y, s) in satirlar.indexed) {
    for (final (x, m) in s.indexed) {
      tabloHucresi(t, x, y)!.children.first.updateAttributes({
        'delta': (Delta()..insert(m)).toJson(),
      });
    }
  }
  return t;
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final (ad, tema, boyut, yazi) in [
    ('koyu', 'koyu', telefon, 1.0),
    ('acik', 'acik', telefon, 1.0),
    ('kucuk_buyukyazi', 'koyu', const Size(320, 640), 1.6),
    ('tablet', 'acik', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('v102 not $ad', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'Elektrik alanı');
        final b = Document.blank()
          ..insert(
            [0],
            [
              paragraphNode(text: 'Bugün derste elektrik alanını işledik.'),
              acKapaDugumu(yazi: Delta()..insert('Boş liste')),
              acKapaDugumu(yazi: Delta()..insert('Dolu liste'))
                ..insert(paragraphNode(text: 'Birim yükün hissettiği kuvvet.'))
                ..insert(bulletedListNode(text: 'Birimi: N/C')),
              doluTablo([
                ['Büyüklük', 'Simge', 'Birim'],
                ['Yük', 'q', 'C'],
                ['Alan', 'E', 'N/C'],
              ]),
              bilgiKutusuDugumu(
                yazi: Delta()..insert('Sınavda formül kâğıdı serbest.'),
              ),
              bilgiKutusuDugumu(
                yazi: Delta()..insert('Renkli kutu'),
                renk: VurguRenk.mavi,
              ),
              paragraphNode(text: 'Son satır'),
            ],
          );
        await d.sayfaKaydet(s.id, icerik: belgeYaz(b), ozet: belgeOzeti(b));
      });
      await t.uygulamayiAc(d, boyut: boyut, alt: 16);
      await t.tap(find.text('Elektrik alanı').first);
      await t.bekle();
      await t.cek('v102_${ad}_1_not');
      await t.imlec([3, 4, 0], 1);
      await t.cek('v102_${ad}_2_hucre');
      await t.tap(dugme('Sütun menüsü'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_3_sutun');
      await t.tap(dugme('Renk'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_4_renk');
      await t.tap(find.bySemanticsLabel('Renk: Yeşil').last);
      await t.pumpAndSettle();
      await t.tap(dugme('Tablo menüsü'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_5_tablo');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      final e = t.editor;
      e.hucreAraligi.value = HucreAraligi.kose(
        e.document.root.children[3].id,
        1,
        1,
        2,
        2,
      );
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_6_aralik');
      await t.imlec([0], 5);
      await t.tap(dugme('Ekle').last);
      t.klavye(0);
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_7_ekle');
      expect(renkKodu(VurguRenk.mavi), isNotEmpty);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });

    testWidgets('v102 cizim $ad', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => d.ayarYaz('tema', tema));
      await t.uygulamayiAc(d, boyut: boyut, alt: 16);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çizim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya ekle'));
      await t.bekle();
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c1_kalem');
      await t.tap(dugme('Kaligrafi kalemi'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      final o = t.getCenter(find.bySemanticsLabel('Çizim kâğıdı').first);
      final g = await t.startGesture(o - const Offset(110, 60));
      for (var i = 0; i < 40; i++) {
        await g.moveBy(
          Offset(6, i % 20 < 10 ? 13 : -13),
          timeStamp: Duration(milliseconds: 16 * i),
        );
      }
      await g.up();
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c2_kaligrafi');
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kurşun kalem'));
      await t.pumpAndSettle();
      await t.fling(find.byType(RenkSirasi), const Offset(-200, 0), 900);
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c3_kursun');
      await t.tap(dugme('Renk: Canlı renkler 6'));
      await t.pumpAndSettle();
      await t.fling(find.byType(RenkSirasi), const Offset(200, 0), 900);
      await t.pumpAndSettle();
      await t.fling(find.byType(RenkSirasi), const Offset(200, 0), 900);
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c4_sonlar');
      await t.tap(dugme('Bütün renkler'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c5_palet');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(dugme('Fosforlu'));
      await t.pumpAndSettle();
      await t.tap(dugme('Fosforlu'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c6_fosforlu');
      await t.ensureVisible(dugme('Araç şeridini düzenle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Araç şeridini düzenle'));
      await t.pumpAndSettle();
      await t.cek('v102_${ad}_c7_serit');
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });
  }
}
