@Tags(['ekran'])
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/ogeler.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Cizgi c(
  List<Offset> l,
  int renk,
  double w, {
  CizgiTuru tur = CizgiTuru.tukenmez,
  HatTuru hat = HatTuru.duz,
  double opaklik = 1,
  double Function(int)? basinc,
}) => Cizgi(
  tur: tur,
  hat: hat,
  renk: renk,
  kalinlik: w,
  opaklik: opaklik,
  noktalar: Float32List.fromList([
    for (final (i, o) in l.indexed) ...[o.dx, o.dy, basinc?.call(i) ?? .5],
  ]),
);

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v005 $tema', (t) async {
      final d = (await t.runAsync(depoAc))!;
      late String id;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
        final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
        final s = await d.sayfaEkle(
          SayfaTuru.cizim,
          klasorId: f.id,
          baslik: 'Dalgalar',
        );
        id = s.id;
        final kagit = Kagit(
          renk: tema == 'koyu' ? KagitRengi.koyu : KagitRengi.beyaz,
        );
        final b = CizimBelgesi([
          CizimSayfa(
            id: 'a',
            kagit: kagit,
            ogeler: [
              c(
                [
                  for (var x = 0; x < 120; x += 6)
                    Offset(40.0 + x, 58 - 7 * math.sin(x / 40)),
                ],
                0,
                3.5,
              ),
              c(
                [for (var x = 40; x < 330; x += 10) Offset(x + 0.0, 140)],
                7,
                2.6,
              ),
              c(
                [
                  for (var x = 50; x < 300; x += 6)
                    Offset(x + 0.0, 140 - 48 * math.sin((x - 50) / 20)),
                ],
                5,
                4.5,
              ),
              for (final (i, tur) in CizgiTuru.values.take(5).indexed)
                c(
                  [
                    for (var x = 0; x < 150; x += 5)
                      Offset(40.0 + x, 230.0 + i * 26 + 7 * math.sin(x / 11)),
                  ],
                  i,
                  tur.kalinlik(40),
                  tur: tur,
                  basinc: (k) => .5 + .45 * math.sin(k / 3),
                ),
              for (final (i, hat) in HatTuru.values.indexed)
                c(
                  [
                    for (var x = 0; x < 150; x += 5)
                      Offset(230.0 + x, 230.0 + i * 26 + 7 * math.sin(x / 11)),
                  ],
                  i + 3,
                  3.8,
                  hat: hat,
                  basinc: hat == HatTuru.incelen
                      ? (k) => 1 - .84 * k / 29
                      : null,
                ),
              c(
                [const Offset(230, 340), const Offset(380, 340)],
                2,
                18,
                tur: CizgiTuru.fosforUclu,
                opaklik: .45,
              ),
              YaziOge(
                metin: 'v = λ · f',
                renk: Murekkep.ana,
                boyut: 22,
                merkez: const Offset(300, 340),
              ),
            ],
          ),
          CizimSayfa(
            id: 'b',
            kagit: kagit.degistir(desen: KagitDeseni.kareli),
          ),
        ]);
        await d.cizimKaydet(
          s.id,
          sayfaId: s.id,
          yapi: b.yapi(),
          degisen: {for (final x in b.sayfalar) x.id: ogeleriYaz(x.ogeler)},
          kalan: ['a', 'b'],
        );
      });
      await t.uygulamayiAc(d);
      await t.tap(find.text('Dalgalar').first);
      await t.bekle();
      await t.bekle();
      await t.cek('v005_${tema}_1_sayfa');
      Future<void> kutu(String arac, String ad, {bool sec = true}) async {
        if (dugme(arac).hitTestable().evaluate().isEmpty) {
          await t.drag(dugme('Lazer işaretçi'), const Offset(-200, 0));
          await t.pumpAndSettle();
        }
        if (sec) await t.tap(dugme(arac));
        await t.pump();
        await t.tap(dugme(arac));
        await t.pumpAndSettle();
        await t.cek('v005_${tema}_$ad');
      }

      await kutu('Kalem', '2_kalem', sec: false);
      await kutu('Fosforlu', '3_fosforlu');
      await kutu('Silgi', '4_silgi');
      final den = t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
      await t.tap(dugme('Seç'));
      await t.pump();
      den.sec('a', den.belge.sayfalar.first.ogeler.sublist(0, 3));
      await t.pumpAndSettle();
      await t.cek('v005_${tema}_5_secim');
      den.secimiBirak();
      final g = await t.startGesture(const Offset(330, 200));
      for (var i = 1; i < 40; i++) {
        await g.moveTo(
          Offset(190 + 150 * math.cos(-i / 6.6), 200 + 90 * math.sin(-i / 6.6)),
        );
      }
      await t.pump();
      await t.cek('v005_${tema}_6_kement');
      await g.up();
      await t.pumpAndSettle();
      den.secimiBirak();
      await kutu('Lazer işaretçi', '7_lazer');
      await kutu('Şekil', '8_sekil');
      await t.tap(dugme('Cetvel'));
      await t.pumpAndSettle(const Duration(seconds: 2));
      await t.cek('v005_${tema}_9_cetvel');
      await t.tap(dugme('Cetvel'));
      await t.pumpAndSettle(const Duration(seconds: 2));
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.cek('v005_${tema}_10_menu');
      await t.tap(dugme('Kâğıt'));
      await t.bekle();
      await t.tap(dugme('Kareli'));
      await t.pumpAndSettle();
      await t.cek('v005_${tema}_11_kagit');
      await t.tap(dugme('Şablon'));
      await t.pumpAndSettle();
      await t.tap(dugme('Cornell'));
      await t.pumpAndSettle();
      await t.cek('v005_${tema}_12_sablon');
      await t.tap(dugme('Tamam'));
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sayfalar'));
      await t.bekle();
      await t.cek('v005_${tema}_13_sayfalar');
      await t.tapAt(const Offset(200, 60));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 2));
      await t.bekle();
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      expect(id, isNotEmpty);
      await t.runAsync(d.kapat);
    });
  }

  testWidgets('bütün kâğıtlar', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(420 * 6 + 60, 594 * 2 + 40);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (i, d) in KagitDeseni.values.indexed)
              CustomPaint(
                size: a4,
                painter: _K(Kagit(desen: d, renk: KagitRengi.values[i % 3])),
              ),
          ],
        ),
      ),
    );
    await t.cek('v005_kagitlar');
  });
}

class _K extends CustomPainter {
  _K(this.k);
  final Kagit k;
  @override
  void paint(Canvas canvas, Size size) => kagitCiz(canvas, size, k);
  @override
  bool shouldRepaint(_K o) => false;
}
