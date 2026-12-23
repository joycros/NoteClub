@Tags(['ekran'])
library;

import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as resim;
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/formul_parcasi.dart';
import 'package:noteclub/notlar/parcalar/resim_parcasi.dart';
import 'package:noteclub/notlar/parcalar/tablo_parcasi.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

void main() {
  setUpAll(() async {
    await yaziTipleriniYukle();
  });

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v004 $tema', (t) async {
      final d = (await t.runAsync(depoAc))!;
      late String kirchhoff;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
        final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
        final g = resim.Image(width: 400, height: 240);
        for (final p in g) {
          p.setRgb(p.x ~/ 2, 120, p.y);
        }
        final ad = await d.dosyalar.ekleBayt(resim.encodePng(g), 'png');
        final s = await d.sayfaEkle(
          SayfaTuru.not,
          klasorId: f.id,
          baslik: 'Bütün parçalar',
        );
        final tablo = tabloDugumu();
        for (final (i, x) in [
          'Birim',
          'Volt',
          'Amper',
          'Simge',
          'V',
          'A',
        ].indexed) {
          tablo.children[i].children.first.updateAttributes({
            'delta': (Delta()..insert(x)).toJson(),
          });
        }
        final b = Document.blank()
          ..insert(
            [0],
            [
              paragraphNode(
                delta: Delta()
                  ..insert('Bir ')
                  ..insert(
                    'bağlantı',
                    attributes: {'href': 'https://zencros.com'},
                  )
                  ..insert(' ve yazı.'),
              ),
              tablo,
              formulDugumu(r'\sum_{k=1}^{n} V_k = \frac{I}{R}'),
              acKapaDugumu(yazi: Delta()..insert('Açık başlık'))
                ..insert(paragraphNode(text: 'İçindeki satır')),
              acKapaDugumu(yazi: Delta()..insert('Kapalı başlık'))
                ..updateAttributes({AcKapa.kapali: true})
                ..insert(paragraphNode(text: 'Görünmez')),
              resimDugumu(ad, en: 400, boy: 240),
              paragraphNode(text: 'Son'),
            ],
          );
        await d.sayfaKaydet(s.id, icerik: belgeYaz(b), ozet: belgeOzeti(b));
        await d.sayfaSimge(s.id, 'simsek', 'sari');
        final k = await d.sayfaEkle(
          SayfaTuru.not,
          klasorId: f.id,
          baslik: 'Kirchhoff yasaları',
        );
        kirchhoff = k.id;
        final c = Document.blank()
          ..insert(
            [0],
            [
              paragraphNode(
                text:
                    'Bir düğüme giren akımların toplamı, çıkan akımların toplamına eşittir.',
              ),
              todoListNode(checked: true, text: 'Sayfa 42’deki soruları çöz'),
              todoListNode(checked: false, text: 'Formülleri ezberle'),
            ],
          );
        await d.sayfaKaydet(k.id, icerik: belgeYaz(c), ozet: belgeOzeti(c));
        await d.sayfaKaydet(k.id, icerik: belgeYaz(c));
      });
      await t.uygulamayiAc(d);
      await t.tap(find.text('Bütün parçalar').first);
      await t.bekle();
      await t.runAsync(
        () => precacheImage(
          FileImage(d.dosyalar.kok.listSync().whereType<File>().first),
          t.element(find.byType(AppFlowyEditor)),
        ),
      );
      await t.bekle();
      await t.cek('v004_parcalar_$tema');
      await t.imlec([1, 1, 0], 2);
      await t.cek('v004_tablo_$tema');
      await t.tap(dugme('Geri'));
      t.klavye(0);
      await t.bekle();

      await t.tap(find.text('Kirchhoff yasaları').first);
      await t.bekle();
      await t.imlec([0], 5);
      await t.cek('v004_yazarken_$tema');
      await t.tap(dugme('Ekle'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.cek('v004_ekle_$tema');
      await t.tap(dugme('Yazı boyu'));
      await t.pumpAndSettle();
      await t.cek('v004_aa_$tema');
      await t.tap(dugme('Paneli kapat'));
      t.klavye(280);
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.cek('v004_menu_$tema');
      await t.tap(dugme('Simge ekle'));
      await t.bekle();
      await t.cek('v004_simge_$tema');
      await t.tapAt(const Offset(200, 40));
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sürüm geçmişi'));
      await t.bekle();
      await t.bekle();
      await t.cek('v004_gecmis_$tema');
      expect(await t.runAsync(() => d.surumler(kirchhoff)), isNotEmpty);
      await t.tap(find.textContaining('Kirchhoff').last);
      await t.bekle();
      await t.bekle();
      await t.cek('v004_eskihal_$tema');
      await t.tap(dugme('Geri'));
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.pumpAndSettle();
      await t.imlec([0], 71);
      await t.drag(dugme('Resim'), const Offset(-250, 0));
      await t.pumpAndSettle();
      await t.tap(dugme('Bağlantı'));
      await t.pumpAndSettle();
      await t.cek('v004_baglanti_$tema');
      await t.tapAt(const Offset(200, 40));
      await t.pumpAndSettle();
      await t.imlec([0], 5);
      await t.tap(dugme('Ekle'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.ensureVisible(dugme('Formül'));
      await t.pumpAndSettle();
      await t.tap(dugme('Formül'));
      t.klavye(280);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, r'V = \frac{Q}{C}');
      await t.pumpAndSettle();
      await t.cek('v004_formul_$tema');
    });
  }
}
