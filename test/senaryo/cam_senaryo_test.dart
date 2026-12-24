import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/ortak/pencere.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/ortak/tema.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'senaryo.dart';

/// Ekrandaki camların durumu: saydam bir katmanın içinde kalan cam arkasını
/// göremez, yani buzlu olmaz.
({int cam, int kor}) _camlar(WidgetTester t) {
  var cam = 0, kor = 0;
  void gez(Layer? l, bool saydam) {
    for (var x = l; x != null; x = x.nextSibling) {
      if (x is BackdropFilterLayer) {
        cam++;
        if (saydam) kor++;
      }
      if (x is ContainerLayer) {
        gez(
          x.firstChild,
          saydam || (x is OpacityLayer && (x.alpha ?? 255) < 255),
        );
      }
    }
  }

  gez(RendererBinding.instance.renderViews.first.debugLayer, false);
  return (cam: cam, kor: kor);
}

/// Geçişin her karesine bakar.
Future<void> _kareKare(WidgetTester t, String ad, {required int enAz}) async {
  for (var i = 0; i < 26; i++) {
    await t.pump(i == 0 ? Duration.zero : const Duration(milliseconds: 16));
    final c = _camlar(t);
    expect(c.kor, 0, reason: '$ad: ${i * 16}. ms karesinde cam buzsuz');
    expect(c.cam, greaterThanOrEqualTo(enAz), reason: '$ad: cam yok ($i)');
  }
}

Future<Depo> _depo(WidgetTester t, String tema) async =>
    (await t.runAsync(() async {
      final d = await depoAc();
      await d.ayarYaz('tema', tema);
      return d;
    }))!;

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final (i, tema) in ['koyu', 'acik'].indexed) {
    ekranda(
      'BC${i * 6 + 1}',
      '$tema temada + menüsü açılır, "Nereye" penceresine geçilir, kapatılır',
      'İlk kareden son kareye kadar cam hep buzludur',
      (t) async {
        final d = await _depo(t, tema);
        await t.uygulamayiAc(d);
        await t.tap(dugme('Ekle'));
        await _kareKare(t, 'ekle açılır', enAz: 2);
        await t.tap(dugme('Not'));
        await _kareKare(t, 'nereye', enAz: 1);
        await t.tapAt(const Offset(200, 50));
        await _kareKare(t, 'kapanır', enAz: 1);
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox());
      },
    );

    ekranda(
      'BC${i * 6 + 2}',
      '$tema temada sol üst menü açılır, kapatılır; klasöre uzun basılıp '
          'seçim açılır, silme sorusu gelir, vazgeçilir',
      'Her karede cam buzludur',
      (t) async {
        final d = await _depo(t, tema);
        await t.runAsync(() => d.klasorEkle('Fizik'));
        await t.uygulamayiAc(d);
        await t.tap(dugme('Menü'));
        await _kareKare(t, 'menü açılır', enAz: 2);
        await t.tapAt(const Offset(200, 780));
        await _kareKare(t, 'menü kapanır', enAz: 1);
        await t.pumpAndSettle();
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await t.longPress(find.text('Fizik'));
        await _kareKare(t, 'seçim çubuğu', enAz: 1);
        await t.tap(dugme('Sil'));
        await _kareKare(t, 'soru açılır', enAz: 2);
        await t.tap(dugme('Vazgeç'));
        await _kareKare(t, 'soru kapanır', enAz: 1);
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox());
      },
    );

    ekranda(
      'BC${i * 6 + 3}',
      '$tema temada çizimde kalem kutusu, ekleme kutusu, kâğıt ve üç nokta '
          'menüsü açılıp kapatılır',
      'Her karede cam buzludur',
      (t) async {
        final d = await _depo(t, tema);
        await t.runAsync(() => d.sayfaEkle(SayfaTuru.cizim, baslik: 'Harita'));
        await t.uygulamayiAc(d);
        await t.tap(find.textContaining('Harita').first);
        await t.bekle();
        await t.bekle();
        var gorulen = 0;
        for (final ad in [
          RegExp('^(Dolma kalem|Kalem)'),
          RegExp('^Fosforlu'),
          RegExp('^Silgi'),
          RegExp('^Ekle'),
        ]) {
          final f = dugme(ad);
          if (f.evaluate().isEmpty) continue;
          await t.tap(f.last);
          await _kareKare(t, '$ad', enAz: 0);
          gorulen += _camlar(t).cam;
        }
        expect(gorulen, greaterThan(0));
        await t.tap(dugme(RegExp('Menü|Seçenekler')).last);
        await _kareKare(t, 'üç nokta', enAz: 1);
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  for (final (i, tema) in ['koyu', 'acik'].indexed) {
    ekranda(
      'BC${i * 6 + 4}',
      '$tema temada keskin çizgili bir sayfanın üstünde menü, alt pencere ve '
          'yan menü açılıp kapatılır; her karenin resmine bakılır',
      'Menü göründüğü sürece arkasındaki çizgiler hep bulanıktır',
      (t) async {
        final d = await _depo(t, tema);
        final kok = GlobalKey();
        late BuildContext c;
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(400, 800);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          DepoAlani(
            depo: d,
            child: RepaintBoundary(
              key: kok,
              child: MaterialApp(
                theme: temaYap(
                  tema == 'koyu' ? Renkler.koyuTema : Renkler.acikTema,
                ),
                home: Builder(
                  builder: (x) {
                    c = x;
                    return CustomPaint(
                      painter: _Cizgili(),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        Future<double> keskinlik() async {
          final s =
              kok.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          late ByteData b;
          await t.runAsync(() async {
            final r = await s.toImage();
            b = (await r.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            r.dispose();
          });
          // Camın ortasında yan yana iki noktanın en büyük farkı.
          final k = t.getRect(find.byType(Cam).last);
          final y = k.center.dy.clamp(4, 795).round();
          var enCok = 0;
          for (var x = k.left.ceil() + 30; x < k.right.floor() - 30; x++) {
            if (x < 0 || x > 397) continue;
            final a = b.getUint8((y * 400 + x) * 4);
            final z = b.getUint8((y * 400 + x + 1) * 4);
            if ((a - z).abs() > enCok) enCok = (a - z).abs();
          }
          return enCok.toDouble();
        }

        const ic = SizedBox(width: 260, height: 240);
        final acan = <String, VoidCallback>{
          'üst menü': () =>
              ustMenu<void>(c, ust: 60, sag: 12, icerik: (_) => ic),
          'alt pencere': () => altPencere<void>(c, icerik: (_) => ic),
          'yan menü': () => yanMenu<void>(
            c,
            kaynak: const Rect.fromLTWH(150, 200, 40, 20),
            icerik: (_) => ic,
          ),
        };
        for (final e in acan.entries) {
          e.value();
          await t.pump();
          for (var i = 0; i < 18; i++) {
            expect(
              await keskinlik(),
              lessThan(20),
              reason: '${e.key} açılırken ${i * 16}. ms',
            );
            await t.pump(const Duration(milliseconds: 16));
          }
          await t.pumpAndSettle();
          Navigator.of(c, rootNavigator: true).pop();
          await t.pump();
          // Sona doğru cam da içindekiler de birlikte silinir.
          for (var i = 0; i < 6; i++) {
            expect(
              await keskinlik(),
              lessThan(20),
              reason: '${e.key} kapanırken ${i * 16}. ms',
            );
            await t.pump(const Duration(milliseconds: 16));
          }
          await t.pumpAndSettle();
          expect(find.byType(Cam), findsNothing);
        }
      },
    );
  }
}

class _Cizgili extends CustomPainter {
  @override
  void paint(Canvas c, Size b) {
    final p = Paint()..color = const Color(0xFFFFFFFF);
    c.drawRect(Offset.zero & b, Paint()..color = const Color(0xFF000000));
    for (var x = 0.0; x < b.width; x += 12) {
      c.drawRect(Rect.fromLTWH(x, 0, 6, b.height), p);
    }
  }

  @override
  bool shouldRepaint(_Cizgili e) => false;
}
