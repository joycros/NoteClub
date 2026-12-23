import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'cizim_araclari.dart';
import 'ogeler.dart';

/// Sürüklenen iki uçtan şekil yapar.
Cizgi sekilYap(
  SekilTuru tur,
  Offset a,
  Offset b, {
  required int renk,
  required double kalinlik,
}) {
  final r = Rect.fromPoints(a, b);
  var koseli = true, kapali = true;
  final List<Offset> l;
  switch (tur) {
    case SekilTuru.daire:
      koseli = false;
      // Eşit aralıklı noktaların arasından geçen yol, noktaların biraz
      // içinde kalır; bu payla gerçek elips elde edilir.
      const n = 40;
      final pay = 1 / ((1 + math.cos(2 * math.pi / n)) / 2 * .5 + .5);
      l = [
        for (var i = 0; i < n; i++)
          r.center +
              Offset(
                r.width / 2 * pay * math.cos(2 * math.pi * i / n),
                r.height / 2 * pay * math.sin(2 * math.pi * i / n),
              ),
      ];
    case SekilTuru.dikdortgen:
      l = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    case SekilTuru.ucgen:
      l = [r.topCenter, r.bottomRight, r.bottomLeft];
    case SekilTuru.ok:
      kapali = false;
      final u = _otur(a, b), w = (u - a).direction;
      final boy = math.min(15 + kalinlik, (u - a).distance * .6);
      Offset kanat(double s) =>
          u - Offset(math.cos(w + s), math.sin(w + s)) * boy;
      l = [a, u, kanat(-.5), u, kanat(.5)];
    case SekilTuru.cizgi:
      kapali = false;
      l = [a, _otur(a, b)];
  }
  final n = Float32List(l.length * 3);
  for (final (i, o) in l.indexed) {
    n[i * 3] = o.dx;
    n[i * 3 + 1] = o.dy;
    n[i * 3 + 2] = .5;
  }
  return Cizgi(
    tur: CizgiTuru.sekil,
    renk: renk,
    kalinlik: kalinlik,
    noktalar: n,
    koseli: koseli,
    kapali: kapali,
  );
}

/// Düz çizgi ve ok 45 derecenin katlarına yaklaşınca oraya oturur.
Offset _otur(Offset a, Offset b) {
  final v = b - a, w = v.direction * 180 / math.pi;
  final n = (w / 45).round() * 45.0;
  if ((w - n).abs() > 3) return b;
  return a + Offset.fromDirection(n * math.pi / 180, v.distance);
}
