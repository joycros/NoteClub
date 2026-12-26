import 'dart:math' as math;
import 'dart:ui';

import 'kalem_izi.dart';
import 'ogeler.dart';

/// Kalemin bu noktadaki yarıçapı.
double _yaricap(Cizgi c, double p) {
  // Eski çizgilerin oranları; yenileri kalem_izi.dart'ta.
  final r = c.kalinlik / 2;
  if (c.hat == HatTuru.incelen) return math.max(.15, r * 1.9 * p);
  return math.max(
    .15,
    r *
        switch (c.tur) {
          CizgiTuru.dolma => .45 + 1.1 * p,
          CizgiTuru.firca => .2 + 1.6 * p,
          CizgiTuru.kursun => .75 + .5 * p,
          CizgiTuru.tukenmez => .8 + .4 * p,
          _ => 1,
        },
  );
}

bool _degisken(Cizgi c) {
  if (c.hat == HatTuru.kesikli || c.hat == HatTuru.noktali) return false;
  if (c.tur.fosforlu || c.tur == CizgiTuru.sekil) return false;
  if (c.tur == CizgiTuru.keceli && !c.gercek) return false;
  if (c.adet == 1) return false;
  final ilk = c.basinc(0);
  for (var i = 1; i < c.adet; i++) {
    if ((c.basinc(i) - ilk).abs() > .02) return true;
  }
  return (ilk - .5).abs() > .02;
}

({Path yol, bool dolgu}) cizgiYolu(Cizgi c) {
  if (c.adet == 0) return (yol: Path(), dolgu: true);
  if (c.tur == CizgiTuru.kaligrafi &&
      (c.hat == HatTuru.duz || c.hat == HatTuru.incelen)) {
    return (yol: _kaligrafiYolu(c), dolgu: true);
  }
  if (c.gercek && !c.kapali && !c.koseli && (c.adet == 1 || _degisken(c))) {
    return (yol: kalemSiniri(c), dolgu: true);
  }
  if (c.adet == 1) {
    final r = c.hat == HatTuru.incelen
        ? c.kalinlik / 2
        : _yaricap(c, c.basinc(0));
    return (
      yol: Path()..addOval(Rect.fromCircle(center: c.nokta(0), radius: r)),
      dolgu: true,
    );
  }
  if (_degisken(c)) return (yol: _sinirYolu(c), dolgu: true);
  final orta = ortaYol(c);
  return (
    yol: switch (c.hat) {
      HatTuru.kesikli => _kes(orta, c.kalinlik * 3, c.kalinlik * 3),
      HatTuru.noktali => _kes(orta, .05, math.max(1, c.kalinlik * 2.2)),
      _ => orta,
    },
    dolgu: false,
  );
}

/// Noktaların arasından geçen yumuşak yol.
Path ortaYol(Cizgi c) {
  final n = c.adet, y = Path();
  if (c.koseli) {
    y.moveTo(c.nokta(0).dx, c.nokta(0).dy);
    for (var i = 1; i < n; i++) {
      y.lineTo(c.nokta(i).dx, c.nokta(i).dy);
    }
    if (c.kapali) y.close();
    return y;
  }
  if (c.kapali) {
    final b = (c.nokta(n - 1) + c.nokta(0)) / 2;
    y.moveTo(b.dx, b.dy);
    for (var i = 0; i < n; i++) {
      final p = c.nokta(i), o = (p + c.nokta((i + 1) % n)) / 2;
      y.quadraticBezierTo(p.dx, p.dy, o.dx, o.dy);
    }
    return y..close();
  }
  y.moveTo(c.nokta(0).dx, c.nokta(0).dy);
  for (var i = 1; i < n - 1; i++) {
    final p = c.nokta(i), o = (p + c.nokta(i + 1)) / 2;
    y.quadraticBezierTo(p.dx, p.dy, o.dx, o.dy);
  }
  return y..lineTo(c.nokta(n - 1).dx, c.nokta(n - 1).dy);
}

Path _kes(Path p, double dolu, double bos) {
  final y = Path();
  for (final m in p.computeMetrics()) {
    // Çok uzun ve çok ince çizgide parça sayısı sınırlı kalsın.
    final adim = math.max(dolu + bos, m.length / 4000);
    for (var u = 0.0; u < m.length; u += adim) {
      y.addPath(m.extractPath(u, math.min(u + dolu, m.length)), Offset.zero);
    }
  }
  return y;
}

/// Kaligrafi ucunun kâğıttaki açısı: sağ elle tutulan kesik uç gibi.
const _ucAcisi = -40 * math.pi / 180;

/// Kesik uçlu kalem: kalınlık yöne göre değişir. Uç, ince bir dikdörtgendir;
/// yol boyunca süpürdüğü yer boyanır. Her adımın dört köşesi aynı yönde
/// dizilir ki üst üste gelen yerler birbirini silmesin.
Path _kaligrafiYolu(Cizgi c) {
  final y = Path()..fillType = PathFillType.nonZero;
  final aci = _ucAcisi + c.uc;
  final uzun = Offset(math.cos(aci), math.sin(aci));
  final dik = Offset(-uzun.dy, uzun.dx);
  final yari = c.kalinlik / 2;
  List<Offset> ucu(Offset o, double p) {
    final r = c.hat == HatTuru.incelen ? yari * p : yari * (.75 + .5 * p);
    final a = uzun * math.max(.2, r), b = dik * math.max(.12, r * .13);
    return [o - a - b, o + a - b, o + a + b, o - a + b];
  }

  final p = <Offset>[], b = <double>[];
  void ekle(Offset o, double s) {
    if (p.isNotEmpty && (p.last - o).distanceSquared < .01) return;
    p.add(o);
    b.add(s);
  }

  final n = c.adet;
  ekle(c.nokta(0), c.basinc(0));
  for (var i = 1; i < n - 1; i++) {
    final x = i == 1 ? c.nokta(0) : (c.nokta(i - 1) + c.nokta(i)) / 2;
    final o = c.nokta(i), z = (o + c.nokta(i + 1)) / 2;
    final adim = ((z - x).distance / 4).ceil().clamp(1, 4);
    for (var s = 1; s <= adim; s++) {
      final t = s / adim, u = 1 - t;
      ekle(x * (u * u) + o * (2 * u * t) + z * (t * t), c.basinc(i));
    }
  }
  if (n > 1) ekle(c.nokta(n - 1), c.basinc(n - 1));
  if (p.length == 1) return y..addPolygon(ucu(p[0], b[0]), true);
  var onceki = ucu(p[0], b[0]);
  for (var i = 1; i < p.length; i++) {
    final simdi = ucu(p[i], b[i]);
    y.addPolygon(_kabuk([...onceki, ...simdi]), true);
    onceki = simdi;
  }
  return y;
}

/// Noktaları saran en küçük çokgen, hep aynı dönüş yönünde.
List<Offset> _kabuk(List<Offset> l) {
  l.sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double yon(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  List<Offset> yari(Iterable<Offset> x) {
    final s = <Offset>[];
    for (final o in x) {
      while (s.length > 1 && yon(s[s.length - 2], s.last, o) <= 0) {
        s.removeLast();
      }
      s.add(o);
    }
    return s..removeLast();
  }

  return [...yari(l), ...yari(l.reversed)];
}

/// Kalınlığı değişen çizginin dış sınırı: iki kenar, yuvarlak uçlar, keskin
/// dönüşlerde birer daire.
Path _sinirYolu(Cizgi c) {
  final n = c.adet;
  final p = <Offset>[], r = <double>[];
  void ekle(Offset o, double b) {
    if (p.isNotEmpty && (p.last - o).distanceSquared < .0025) return;
    p.add(o);
    r.add(_yaricap(c, b));
  }

  ekle(c.nokta(0), c.basinc(0));
  for (var i = 1; i < n - 1; i++) {
    final a = i == 1 ? c.nokta(0) : (c.nokta(i - 1) + c.nokta(i)) / 2;
    final o = c.nokta(i), b = (o + c.nokta(i + 1)) / 2;
    final pa = i == 1 ? c.basinc(0) : (c.basinc(i - 1) + c.basinc(i)) / 2;
    final pb = (c.basinc(i) + c.basinc(i + 1)) / 2;
    final adim = ((b - a).distance / 2.5).ceil().clamp(1, 6);
    for (var s = 1; s <= adim; s++) {
      final t = s / adim, u = 1 - t;
      ekle(a * (u * u) + o * (2 * u * t) + b * (t * t), pa * u + pb * t);
    }
  }
  ekle(c.nokta(n - 1), c.basinc(n - 1));
  final y = Path()..fillType = PathFillType.nonZero;
  void daire(int i) => y.addOval(Rect.fromCircle(center: p[i], radius: r[i]));
  if (p.length < 2) {
    daire(0);
    return y;
  }
  final sol = <Offset>[], sag = <Offset>[];
  Offset? onceki;
  for (var i = 0; i < p.length; i++) {
    final v = p[math.min(i + 1, p.length - 1)] - p[math.max(i - 1, 0)];
    final yon = v.distance < 1e-6
        ? (onceki ?? const Offset(1, 0))
        : v / v.distance;
    if (i > 0 && i < p.length - 1) {
      final g = p[i] - p[i - 1], h = p[i + 1] - p[i];
      final cos =
          (g.dx * h.dx + g.dy * h.dy) / math.max(g.distance * h.distance, 1e-9);
      if (cos < .75) daire(i);
    }
    onceki = yon;
    // Sağ kenar önce: dış sınır da dairelerle aynı yönde dönsün.
    final dik = Offset(-yon.dy, yon.dx) * r[i];
    sol.add(p[i] - dik);
    sag.add(p[i] + dik);
  }
  y.moveTo(sol.first.dx, sol.first.dy);
  for (final o in sol.skip(1)) {
    y.lineTo(o.dx, o.dy);
  }
  for (final o in sag.reversed) {
    y.lineTo(o.dx, o.dy);
  }
  y.close();
  daire(0);
  daire(p.length - 1);
  return y;
}
