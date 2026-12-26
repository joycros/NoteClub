@Tags(['ekran'])
library;

// Altı kalemin koyu ve açık kâğıttaki izi: yazı, hız, basınç, hatlar, tarama.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/kalem_hissi.dart';
import 'package:noteclub/cizim/kalem_izi.dart';
import 'package:noteclub/cizim/kursun_dokusu.dart';
import 'package:noteclub/cizim/ogeler.dart';

Cizgi c(
  CizgiTuru t,
  List<ui.Offset> l,
  double no, {
  double hiz = .6,
  double Function(double)? p,
  HatTuru hat = HatTuru.duz,
  double op = 1,
  double egim = 0,
}) {
  final h = KalemHissi()..basla(p?.call(0));
  var n = <double>[l.first.dx, l.first.dy, h.basinc];
  for (var i = 1; i < l.length; i++) {
    final a = (l[i] - l[i - 1]).distance;
    h.ilerle(
      t,
      adim: a,
      ms: a / hiz,
      inis: l[i].dy - l[i - 1].dy,
      okunan: p?.call(i / (l.length - 1)),
    );
    n.addAll([l[i].dx, l[i].dy, h.basinc]);
  }
  final e = t == CizgiTuru.kursun ? kursunEgimi(egim) : (en: 1.0, koyuluk: 1.0);
  if (p == null && hat == HatTuru.duz) n = uclariIncelt(n, t, t.kalinlik(no));
  if (hat == HatTuru.incelen) {
    for (var i = 0; i < l.length; i++) {
      n[i * 3 + 2] = 1 - .84 * i / (l.length - 1);
    }
  }
  return Cizgi(
    tur: t,
    hat: hat,
    renk: 0,
    kalinlik: t.kalinlik(no) * e.en,
    opaklik: op * e.koyuluk,
    noktalar: Float32List.fromList(n),
    gercek: gercekKalemler.contains(t),
  );
}

List<ui.Offset> yazi(double x, double y, double b) => [
  for (var i = 0; i <= 160; i++)
    ui.Offset(
      x + i * .62 * b / 14 + math.sin(i / 160 * math.pi * 16) * b * .28,
      y - math.cos(i / 160 * math.pi * 16) * b * .5,
    ),
];
List<ui.Offset> dalga(double x, double y, double en, double b) => [
  for (var i = 0; i <= 40; i++)
    ui.Offset(x + en * i / 40, y + b * math.sin(i / 40 * math.pi * 3)),
];

void main() {
  test('tablo', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const turler = [
      CizgiTuru.dolma,
      CizgiTuru.tukenmez,
      CizgiTuru.kursun,
      CizgiTuru.keceli,
      CizgiTuru.firca,
      CizgiTuru.kaligrafi,
    ];
    for (final (ad, zemin, renk) in [
      ('koyu', const ui.Color(0xFF1B1B1C), const ui.Color(0xFFF2F2F2)),
      ('acik', const ui.Color(0xFFFBFBFA), const ui.Color(0xFF1E4FB8)),
    ]) {
      await KursunDokusu.yukle(renk);
      final k = ui.PictureRecorder();
      final t = ui.Canvas(k)
        ..drawColor(zemin, ui.BlendMode.src)
        ..scale(3);
      for (final (i, tur) in turler.indexed) {
        final y = 40.0 + i * 74, op = tur == CizgiTuru.kursun ? .75 : 1.0;
        void ciz(Cizgi x) => x.gercek
            ? izCiz(
                t,
                x,
                renk,
                tur == CizgiTuru.kursun ? KursunDokusu.al(renk, () {}) : null,
              )
            : t.drawPath(
                x.cizim.yol,
                ui.Paint()
                  ..color = renk
                  ..style = x.cizim.dolgu
                      ? ui.PaintingStyle.fill
                      : ui.PaintingStyle.stroke
                  ..strokeWidth = x.kalinlik
                  ..strokeCap = ui.StrokeCap.round,
              );
        ciz(c(tur, yazi(12, y, 16), 20, op: op, hiz: .35));
        ciz(c(tur, yazi(12, y + 30, 26), 45, op: op, hiz: .35));
        ciz(c(tur, dalga(150, y, 90, 12), 50, op: op, hiz: .5));
        ciz(c(tur, dalga(150, y + 32, 90, 12), 50, op: op, hiz: 2.6));
        ciz(
          c(
            tur,
            dalga(260, y, 90, 12),
            50,
            op: op,
            p: (u) => .05 + .9 * math.sin(math.pi * u),
          ),
        );
        ciz(c(tur, dalga(260, y + 32, 90, 12), 100, op: op, hiz: .5));
        for (final (j, h) in [
          HatTuru.incelen,
          HatTuru.kesikli,
          HatTuru.noktali,
        ].indexed) {
          ciz(c(tur, dalga(370, y - 8 + j * 20, 70, 6), 45, op: op, hat: h));
        }
        // tarama, nokta, virgül, sivri dönüş
        ciz(
          c(
            tur,
            [
              for (var q = 0; q < 10; q++)
                for (var s = 0; s <= 6; s++)
                  ui.Offset(
                    455 + q * 4.0 + (q.isEven ? s : 6 - s) * 3.0,
                    y - 12 + (q.isEven ? 6 - s : s) * 5.0,
                  ),
            ],
            60,
            op: op,
          ),
        );
        ciz(c(tur, [ui.Offset(520, y - 8)], 50, op: op));
        ciz(
          c(
            tur,
            [
              ui.Offset(530, y - 8),
              ui.Offset(531, y - 6),
              ui.Offset(530, y - 3),
            ],
            50,
            op: op,
          ),
        );
        ciz(
          c(
            tur,
            [
              ui.Offset(515, y + 10),
              ui.Offset(525, y + 9),
              ui.Offset(535, y + 9),
            ],
            50,
            op: op,
          ),
        );
        ciz(
          c(
            tur,
            [
              for (var q = 0; q < 30; q++)
                ui.Offset(
                  526 + 9 * math.cos(q / 4),
                  y + 28 + 5 * math.sin(q / 4),
                ),
            ],
            100,
            op: op,
          ),
        );
        if (tur == CizgiTuru.kursun) {
          ciz(
            c(tur, dalga(550, y, 60, 10), 50, op: op, p: (u) => .5, egim: 1.25),
          );
        }
        if (tur == CizgiTuru.keceli || tur == CizgiTuru.firca) {
          ciz(c(tur, dalga(550, y, 60, 10), 90, op: op));
          ciz(c(tur, dalga(550, y + 6, 60, -10), 90, op: op));
        }
      }
      final r = await k.endRecording().toImage(1860, 1440);
      File('test/ekran/cikti/kalemler_$ad.png').writeAsBytesSync(
        (await r.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List(),
      );
    }
  });
}
