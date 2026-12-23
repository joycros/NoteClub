import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as resim;
import 'package:noteclub/tara/kenar_bul.dart';
import 'package:noteclub/tara/perspektif.dart';

/// Yapay masa üstü fotoğrafı: desenli zemin, gölgeli kâğıt, yazı satırları.
Future<ui.Image> sahne(
  List<ui.Offset> k, {
  int en = 600,
  int boy = 800,
  ui.Color masa = const ui.Color(0xFF6B4F3A),
  ui.Color kagit = const ui.Color(0xFFF3EFE6),
  bool yazi = true,
  bool cizgiliMasa = true,
  double golge = .25,
  int tohum = 1,
}) async {
  final r = math.Random(tohum);
  final c = ui.PictureRecorder();
  final t = ui.Canvas(c);
  t.drawColor(masa, ui.BlendMode.src);
  if (cizgiliMasa) {
    for (var y = 0; y < boy; y += 55) {
      t.drawLine(
        ui.Offset(0, y + r.nextDouble() * 6),
        ui.Offset(en + 0.0, y + r.nextDouble() * 6),
        ui.Paint()
          ..color = const ui.Color(0x33000000)
          ..strokeWidth = 2,
      );
    }
  }
  final yol = ui.Path()..addPolygon(k, true);
  t.drawPath(yol, ui.Paint()..color = kagit);
  ui.Offset yer(double u, double v) => ui.Offset.lerp(
    ui.Offset.lerp(k[0], k[1], u),
    ui.Offset.lerp(k[3], k[2], u),
    v,
  )!;
  if (yazi) {
    for (var s = 0; s < 14; s++) {
      final v = .1 + s * .055;
      t.drawLine(
        yer(.1, v),
        yer(.45 + r.nextDouble() * .45, v),
        ui.Paint()
          ..color = const ui.Color(0xFF30343A)
          ..strokeWidth = 5,
      );
    }
  }
  t.drawRect(
    ui.Rect.fromLTWH(0, 0, en + 0.0, boy + 0.0),
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(en + 0.0, boy + 0.0),
        [const ui.Color(0x00000000), ui.Color.fromRGBO(0, 0, 0, golge)],
      ),
  );
  final p = c.endRecording();
  return p.toImage(en, boy);
}

GriResim gurultu(GriResim g, int n) {
  final r = math.Random(3), v = Uint8List.fromList(g.veri);
  for (var i = 0; i < v.length; i++) {
    v[i] = (v[i] + r.nextInt(n * 2 + 1) - n).clamp(0, 255);
  }
  return GriResim(g.en, g.boy, v);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const o = ui.Offset.new;
  final sahneler = <String, List<ui.Offset>>{
    'düz': [o(90, 110), o(510, 110), o(510, 700), o(90, 700)],
    'eğik': [o(130, 90), o(540, 150), o(470, 720), o(70, 650)],
    'yandan': [o(170, 160), o(430, 150), o(560, 700), o(50, 710)],
    'küçük': [o(200, 250), o(400, 240), o(410, 520), o(195, 530)],
    'yatay': [o(40, 260), o(560, 240), o(570, 600), o(35, 610)],
    'tasarımdaki': [o(95, 180), o(460, 145), o(515, 760), o(65, 775)],
  };
  group('kenar bulma', () {
    for (final e in sahneler.entries) {
      for (final (ad, masa, golge, n) in [
        ('koyu masa', const ui.Color(0xFF6B4F3A), .25, 6),
        ('gri masa, az ışık', const ui.Color(0xFF8C8F92), .5, 10),
        ('açık masa', const ui.Color(0xFFC9BFAF), .15, 5),
      ]) {
        test('${e.key}, $ad', () async {
          final r = await sahne(e.value, masa: masa, golge: golge);
          final g = gurultu(await griYap(r), n);
          final s = Stopwatch()..start();
          final d = belgeBul(g);
          s.stop();
          expect(d, isNotNull);
          for (var i = 0; i < 4; i++) {
            final p = ui.Offset(d!.k[i].dx * 600, d.k[i].dy * 800);
            expect((p - e.value[i]).distance, lessThan(16), reason: 'köşe $i');
          }
          expect(s.elapsedMilliseconds, lessThan(600));
        });
      }
    }

    test('belge yoksa bulmaz', () async {
      for (var t = 0; t < 4; t++) {
        final r = await sahne(
          [o(0, 0), o(1, 0), o(1, 1), o(0, 1)],
          yazi: false,
          tohum: t,
        );
        expect(belgeBul(gurultu(await griYap(r), 8)), isNull);
      }
      expect(belgeBul(GriResim(200, 200, Uint8List(40000))), isNull);
      expect(belgeBul(GriResim(10, 10, Uint8List(100))), isNull);
    });

    test('yalnız gürültüde bulmaz', () {
      final r = math.Random(5);
      for (var i = 0; i < 5; i++) {
        final v = Uint8List.fromList(
          List.generate(240 * 320, (_) => r.nextInt(256)),
        );
        expect(belgeBul(GriResim(240, 320, v)), isNull);
      }
    });
  });

  group('düzeltme', () {
    test('köşeler dikdörtgene oturur, A4 oranı bulunur', () async {
      final k = sahneler['yandan']!;
      // Dört köşeye ayrı renk koyup düzelince yerlerinde mi diye bakılır.
      final c = ui.PictureRecorder();
      final t = ui.Canvas(c)
        ..drawColor(const ui.Color(0xFF000000), ui.BlendMode.src);
      t.drawPath(
        ui.Path()..addPolygon(k, true),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      const renkler = [0xFFFF0000, 0xFF00FF00, 0xFF0000FF, 0xFFFFFF00];
      for (var i = 0; i < 4; i++) {
        final orta = (k[0] + k[1] + k[2] + k[3]) / 4;
        t.drawCircle(
          ui.Offset.lerp(k[i], orta, .12)!,
          16,
          ui.Paint()..color = ui.Color(renkler[i]),
        );
      }
      final p = c.endRecording();
      final r = await p.toImage(600, 800);
      final d = Dortgen([for (final x in k) o(x.dx / 600, x.dy / 800)]);
      final y = await duzelt(r, d);
      expect(y.width, greaterThan(300));
      final v = (await y.toByteData())!.buffer.asUint8List();
      int renk(double u, double w) {
        final i =
            ((w * (y.height - 1)).round() * y.width +
                (u * (y.width - 1)).round()) *
            4;
        return 0xFF000000 | v[i] << 16 | v[i + 1] << 8 | v[i + 2];
      }

      // Kenarlarda siyah masa kalmamalı.
      for (final u in [.01, .5, .99]) {
        expect(renk(u, .01), isNot(0xFF000000));
        expect(renk(u, .99), isNot(0xFF000000));
        expect(renk(.01, u), isNot(0xFF000000));
        expect(renk(.99, u), isNot(0xFF000000));
      }
      final bulunan = <int>{};
      for (var i = 1; i < 80; i++) {
        for (var j = 1; j < 80; j++) {
          final x = renk(i / 80, j / 80);
          if (renkler.contains(x)) {
            final sol = i < 40, ust = j < 40;
            final beklenen = renkler[ust ? (sol ? 0 : 1) : (sol ? 3 : 2)];
            expect(x, beklenen);
            bulunan.add(x);
          }
        }
      }
      expect(bulunan, hasLength(4));
    });

    test('boyut A4 olur, büyük fotoğraf küçülür', () {
      final b = duzBoyut([o(0, 0), o(3000, 0), o(3000, 4150), o(0, 4150)]);
      expect(b.height, 2300);
      expect(b.height / b.width, closeTo(1.414, .01));
      final f = duzBoyut([o(0, 0), o(300, 0), o(300, 900), o(0, 900)]);
      expect(f.height / f.width, closeTo(3, .02));
    });

    test('ters sürüklenen köşe geçersiz sayılır', () {
      expect(Dortgen.tam.gecerli, isTrue);
      expect(Dortgen.tam.koseTasi(0, o(.98, .98)).gecerli, isFalse);
      expect(Dortgen.tam.koseTasi(1, o(.02, .5)).gecerli, isFalse);
    });

    test(
      'Belge hali gölgeli kâğıdı beyazlatır, rengi ve yazıyı korur',
      () async {
        final r = await sahne([
          o(0, 0),
          o(600, 0),
          o(600, 800),
          o(0, 800),
        ], golge: .55);
        for (final hal in TaramaHali.values) {
          final j = resim.decodeJpg(await taramaJpeg(r, hal))!;
          expect((j.width, j.height), (600, 800));
          final bos = j.getPixel(570, 770), ust = j.getPixel(20, 20);
          final yazi = j.getPixel(100, 80);
          if (hal == TaramaHali.ozgun) {
            expect(bos.r, lessThan(200));
          } else {
            expect(bos.r, greaterThan(238), reason: hal.ad);
            expect(ust.r, greaterThan(238));
          }
          expect(yazi.r, lessThan(110));
        }
      },
    );
  });
}
