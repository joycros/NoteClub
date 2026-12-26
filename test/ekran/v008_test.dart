@Tags(['ekran'])
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/ogeler.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../sahte.dart' show SahteBildirimler;
import '../yardimci.dart';

const yatay = Size(1280, 800), dikey = Size(800, 1280);

/// Tasarım resimlerindeki örnek içerik.
Future<void> ornekTablet(Depo d, String tema) async {
  await d.ayarYaz('tema', tema);
  await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
  final fizik = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
  await d.klasorEkle('Elektronik I', renk: VurguRenk.mavi);
  await d.klasorEkle('Matematik', renk: VurguRenk.lila);
  await d.klasorEkle('Kimya', renk: VurguRenk.yesil);
  final e = await d.klasorEkle(
    'Elektrik',
    renk: VurguRenk.sari,
    ustId: fizik.id,
  );
  await d.sayfaEkle(SayfaTuru.not, baslik: 'Ders programı');
  for (final (t, ad, s, r) in [
    (SayfaTuru.resim, 'Tahta fotoğrafları', null, null),
    (SayfaTuru.pdf, 'Elektrik föyü', null, null),
    (SayfaTuru.ses, 'Elektrik ders kaydı', null, null),
    (SayfaTuru.cizim, 'Soru çözümleri', 'dalga', 'mavi'),
    (SayfaTuru.not, 'Formüller', 'sigma', 'pembe'),
    (SayfaTuru.cizim, 'Gerilim bölücü', null, null),
    (SayfaTuru.not, 'Kirchhoff yasaları', 'simsek', 'sari'),
  ]) {
    final p = await d.sayfaEkle(t, klasorId: e.id, baslik: ad);
    if (s != null) await d.sayfaSimge(p.id, s, r);
    if (ad == 'Formüller') await d.sayfaSabitle(p.id, true);
    if (ad == 'Kirchhoff yasaları') {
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
            headingNode(level: 2, text: 'Gerilim yasası'),
            paragraphNode(
              text:
                  'Kapalı bir devrede gerilimlerin toplamı sıfırdır. Kaynak artı, dirençler eksi alınır.',
            ),
          ],
        );
      await d.sayfaKaydet(p.id, icerik: belgeYaz(c), ozet: belgeOzeti(c));
    }
    if (ad == 'Gerilim bölücü') {
      final b = CizimBelgesi([
        CizimSayfa(
          id: 'a',
          kagit: Kagit(
            renk: tema == 'koyu' ? KagitRengi.koyu : KagitRengi.beyaz,
            desen: KagitDeseni.kareli,
          ),
          ogeler: [
            for (final l in [
              [
                for (var x = 40; x < 300; x += 6)
                  Offset(x + 0.0, 80 - 12 * math.sin(x / 40)),
              ],
              [
                const Offset(60, 200),
                const Offset(60, 380),
                const Offset(260, 380),
              ],
              [
                const Offset(60, 200),
                const Offset(260, 200),
                const Offset(260, 380),
              ],
            ])
              Cizgi(
                tur: CizgiTuru.tukenmez,
                hat: HatTuru.duz,
                renk: 0,
                kalinlik: 3.5,
                opaklik: 1,
                noktalar: Float32List.fromList([
                  for (final o in l) ...[o.dx, o.dy, .5],
                ]),
              ),
          ],
        ),
      ]);
      await d.cizimKaydet(
        p.id,
        sayfaId: p.id,
        yapi: b.yapi(),
        degisen: {for (final x in b.sayfalar) x.id: ogeleriYaz(x.ogeler)},
        kalan: ['a'],
      );
    }
  }
  final b = gunBasi(DateTime.now());
  DateTime g(int n) => DateTime(b.year, b.month, b.day + n);
  for (final (ad, n, saat, renk, bitti, etkinlik) in [
    ('Fizik ödevini bitir', 0, 17 * 60, VurguRenk.sari, false, false),
    ('Elektronik deney raporu', 0, 20 * 60, VurguRenk.mavi, false, false),
    ('Kitapları kütüphaneye bırak', 0, null, VurguRenk.pembe, true, false),
    ('Breadboard ve direnç al', 3, null, VurguRenk.mavi, false, false),
    ('Vize konularını tekrar et', 5, 19 * 60, VurguRenk.sari, false, false),
    ('Grup dersi', 1, 15 * 60, VurguRenk.lila, false, true),
    ('Proje teslimi', 16, 17 * 60, VurguRenk.mavi, false, false),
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
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v008 $tema yatay', (t) async {
      Bildirimler.ornek = SahteBildirimler()..izin = true;
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => ornekTablet(d, tema));
      await t.uygulamayiAc(d, boyut: yatay, ust: 28);
      await t.cek('v008_${tema}_y1_ana');
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_y2_kitaplik');
      await t.tap(find.text('Fizik').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Elektrik').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Kirchhoff yasaları').last);
      await t.bekle();
      await t.bekle();
      await t.cek('v008_${tema}_y3_bolme');
      await t.tap(dugme('Menü').first);
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_y4_menu');
      await t.tap(dugme('Yan yana aç'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_y5_sec');
      await t.tap(find.text('Gerilim bölücü').last);
      await t.bekle();
      await t.bekle();
      await t.cek('v008_${tema}_y6_yanyana');
      await t.tap(dugme('Geri').last);
      await t.bekle();
      await t.cek('v008_${tema}_y7_cizim');
      // Araçsız açılır: ilki seçer, ikincisi kutuyu açar.
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_y8_kalem');
      await t.tap(dugme('Kapat').first);
      await t.pumpAndSettle();
      await t.tap(dugme('Geri').last);
      await t.bekle();
      await t.tap(dugme('Görevler'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_y9_gorevler');
      await t.tap(dugme('Takvim'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_ya_takvim');
      await t.tap(dugme('Ana sayfa'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kirchhoff yasaları').first);
      await t.bekle();
      await t.bekle();
      await t.tap(dugme('Ekle').last);
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_yb_not');
    });

    testWidgets('v008 $tema dikey', (t) async {
      Bildirimler.ornek = SahteBildirimler()..izin = true;
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => ornekTablet(d, tema));
      await t.uygulamayiAc(d, boyut: dikey, ust: 28);
      await t.cek('v008_${tema}_d1_ana');
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_d2_kitaplik');
      await t.tap(dugme('Takvim'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_d3_takvim');
      await t.tap(dugme('Görevler'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_d4_gorevler');
      await t.tap(dugme('Ana sayfa'));
      await t.pumpAndSettle();
      await t.tap(find.text('Gerilim bölücü').first);
      await t.bekle();
      await t.bekle();
      // Araçsız açılır: ilki seçer, ikincisi kutuyu açar.
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_d5_cizim');
      await t.tap(dugme('Kapat').first);
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.tap(find.text('Kirchhoff yasaları').first);
      await t.bekle();
      await t.bekle();
      await t.tap(dugme('Ekle').last);
      await t.pumpAndSettle();
      await t.cek('v008_${tema}_d6_not');
    });
  }
}
