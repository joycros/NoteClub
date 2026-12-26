import 'dart:math' as math;
import 'dart:ui';

import 'cizgi_yolu.dart';
import 'ogeler.dart';

/// Çizginin üst üste boyanacak katları. Her kat düz renktir; koyu yerler
/// birkaç kat üst üste gelerek koyulaşır, böylece ton yumuşak değişir ve ek
/// yerleri görünmez.
typedef Kat = ({Path yol, bool dolgu, double ton});

/// Kendi mantığıyla çizilen kalemler. Kaligrafi zaten öyledir: kalınlığı
/// yalnız ucunun açısından gelir.
const gercekKalemler = {
  CizgiTuru.dolma,
  CizgiTuru.tukenmez,
  CizgiTuru.kursun,
  CizgiTuru.keceli,
  CizgiTuru.firca,
};

/// Basınca göre kalınlığın çarpanı.
double kalemEni(CizgiTuru t, double p) => switch (t) {
  // Uç esner: bastıkça açılır, hafifleyince ince bir iz kalır.
  CizgiTuru.dolma => .3 + 1.2 * p,
  // Bilye hep aynı eni bırakır.
  CizgiTuru.tukenmez => .86 + .28 * p,
  // Basmak kurşunu kalınlaştırmaz, koyulaştırır.
  CizgiTuru.kursun => .85 + .3 * p,
  // Keçe uç ezilmez; yavaşta mürekkep biraz yayılır.
  CizgiTuru.keceli => .86 + .28 * p,
  // Kıllar açılıp kapanır: kıl kadar inceden dolgun çizgiye.
  CizgiTuru.firca => p < .14 ? 3.53 * p : .29 + 1.46 * p,
  _ => 1,
};

/// Basınca göre mürekkebin koyuluğu.
double kalemTonu(CizgiTuru t, double p) => switch (t) {
  CizgiTuru.tukenmez => p >= .25 ? 1 : .6 + 1.6 * p,
  CizgiTuru.kursun => (.28 + 1.12 * p).clamp(.28, 1),
  CizgiTuru.keceli => .82 + .14 * (p / .72).clamp(0, 1),
  CizgiTuru.firca =>
    p >= .38
        ? 1
        : p >= .28
        ? .78 + 2.2 * (p - .28)
        : math.max(.38, .4 + 2.7 * (p - .14)),
  _ => 1,
};

class _Iz {
  final p = <Offset>[];
  final r = <double>[];
  final t = <double>[];
  final yol = <double>[];

  /// Her noktada gidiş yönü. Şerit nereden kesilirse kesilsin iki yakası aynı
  /// doğruda birleşir.
  late final yon = _yonler();

  List<Offset> _yonler() {
    final l = <Offset>[];
    for (var i = 0; i < p.length; i++) {
      final v = p[math.min(i + 1, p.length - 1)] - p[math.max(i - 1, 0)];
      l.add(
        v.distance > 1e-6
            ? v / v.distance
            : l.isEmpty
            ? const Offset(1, 0)
            : l.last,
      );
    }
    return l;
  }

  void ekle(Offset o, double yaricap, double ton) {
    p.add(o);
    r.add(math.max(.12, yaricap));
    t.add(ton);
    yol.add(yol.isEmpty ? 0 : yol.last + (o - p[p.length - 2]).distance);
  }
}

List<Kat> kalemKatlari(Cizgi c) {
  if (c.adet == 0) return const [];
  if (c.hat == HatTuru.kesikli ||
      c.hat == HatTuru.noktali ||
      c.kapali ||
      c.koseli) {
    final y = cizgiYolu(c);
    return [(yol: y.yol, dolgu: y.dolgu, ton: kalemTonu(c.tur, .5))];
  }
  final z = _izle(c);
  if (z.p.length == 1) {
    return [
      (
        yol: Path()..addOval(Rect.fromCircle(center: z.p[0], radius: z.r[0])),
        dolgu: true,
        ton: z.t[0],
      ),
    ];
  }
  return [
    for (final (a, b) in _parcala(z, c.tur))
      ..._tonla(
        z,
        a,
        b,
        adim: _tonAdimi(c.tur),
        basVar: a == 0,
        sonVar: b == z.p.length - 1,
      ),
  ];
}

/// Bütün çizginin tek parça dış sınırı (seçim halesi için).
Path kalemSiniri(Cizgi c) {
  final z = _izle(c);
  final y = Path()..fillType = PathFillType.nonZero;
  if (z.p.length == 1) {
    return y..addOval(Rect.fromCircle(center: z.p[0], radius: z.r[0]));
  }
  _seritEkle(y, z.p, z.r, z.yon, true, true);
  return y;
}

/// Noktaların arasını yumuşatıp sıklaştırır.
_Iz _izle(Cizgi c) {
  final z = _Iz(), n = c.adet, yari = c.kalinlik / 2;
  final incelen = c.hat == HatTuru.incelen;
  void ekle(Offset o, double b) {
    if (z.p.isNotEmpty && (z.p.last - o).distanceSquared < .0025) return;
    z.ekle(
      o,
      yari * (incelen ? 1.9 * b : kalemEni(c.tur, b)),
      incelen && c.tur != CizgiTuru.firca ? .5 : b,
    );
  }

  if (n == 1) {
    z.ekle(c.nokta(0), yari * (incelen ? 1 : kalemEni(c.tur, c.basinc(0))), .5);
  } else {
    ekle(c.nokta(0), c.basinc(0));
    for (var i = 1; i < n - 1; i++) {
      final a = i == 1 ? c.nokta(0) : (c.nokta(i - 1) + c.nokta(i)) / 2;
      final o = c.nokta(i), b = (o + c.nokta(i + 1)) / 2;
      final pa = i == 1 ? c.basinc(0) : (c.basinc(i - 1) + c.basinc(i)) / 2;
      final pb = (c.basinc(i) + c.basinc(i + 1)) / 2;
      final adim = ((b - a).distance / 2.5).ceil().clamp(1, 8);
      for (var s = 1; s <= adim; s++) {
        final t = s / adim, u = 1 - t;
        ekle(a * (u * u) + o * (2 * u * t) + b * (t * t), pa * u + pb * t);
      }
    }
    ekle(c.nokta(n - 1), c.basinc(n - 1));
  }
  _tonlariBul(z, c);
  return z;
}

/// Basınç dizisini tona çevirir. Fırçanın sivri ucu incedir ama soluk
/// değildir: ton, yakınındaki en dolgun yere bakar.
void _tonlariBul(_Iz z, Cizgi c) {
  final b = [...z.t];
  if (c.tur != CizgiTuru.firca) {
    for (var i = 0; i < b.length; i++) {
      z.t[i] = kalemTonu(c.tur, b[i]);
    }
    return;
  }
  final pay = c.kalinlik * 2.2;
  // Kayan pencerede en büyük: kuyrukta basınçlar azalarak durur.
  final kuyruk = <int>[];
  var bas = 0, son = 0;
  for (var i = 0; i < b.length; i++) {
    while (son < b.length && z.yol[son] <= z.yol[i] + pay) {
      while (kuyruk.length > bas && b[kuyruk.last] <= b[son]) {
        kuyruk.removeLast();
      }
      kuyruk.add(son++);
    }
    while (z.yol[kuyruk[bas]] < z.yol[i] - pay) {
      bas++;
    }
    z.t[i] = kalemTonu(c.tur, b[kuyruk[bas]]);
  }
}

/// Kurşun kalem kendi izinin üstünden geçince koyulaşır: yarım tur dönünce
/// yeni parça başlar, parçalar ayrı ayrı boyanır.
List<(int, int)> _parcala(_Iz z, CizgiTuru tur) {
  final n = z.p.length - 1;
  if (tur != CizgiTuru.kursun) return [(0, n)];
  final l = <(int, int)>[];
  var bas = 0, donus = 0.0;
  for (var i = 1; i < n; i++) {
    final g = z.p[i] - z.p[i - 1], h = z.p[i + 1] - z.p[i];
    final d = math
        .atan2(g.dx * h.dy - g.dy * h.dx, g.dx * h.dx + g.dy * h.dy)
        .abs();
    donus += d;
    // Köşenin ortasından kesilmez; iki parça yalnız düzgün yerde birleşir.
    if (donus > 2.6 && d * z.r[i] < h.distance * .7) {
      l.add((bas, i));
      bas = i;
      donus = 0;
    }
  }
  return l..add((bas, n));
}

/// İki kat arasındaki ton farkı: göz basamağı görmesin ama kat sayısı da
/// çizimi yavaşlatmasın. Kurşunun pütürü basamağı zaten örter.
double _tonAdimi(CizgiTuru t) => switch (t) {
  CizgiTuru.kursun => .1,
  CizgiTuru.keceli => .025,
  _ => .045,
};

/// [a]–[b] arasını ton katlarına böler. En açık ton bütün parçayı kaplar,
/// her yeni kat yalnız daha koyu yerleri.
List<Kat> _tonla(
  _Iz z,
  int a,
  int b, {
  required double adim,
  required bool basVar,
  required bool sonVar,
}) {
  var az = double.infinity, cok = 0.0;
  for (var i = a; i <= b; i++) {
    az = math.min(az, z.t[i]);
    cok = math.max(cok, z.t[i]);
  }
  final adet = cok - az < .02 ? 0 : ((cok - az) / adim).ceil();
  final l = <Kat>[];
  var once = 0.0;
  for (var k = 0; k <= adet; k++) {
    final ton = adet == 0 ? cok : az + (cok - az) * k / adet;
    final esik = k == 0 ? -1.0 : ton - (cok - az) / adet / 2;
    final y = Path()..fillType = PathFillType.nonZero;
    for (final (p, r, yon, ilk, son) in _esiktenBuyuk(z, a, b, esik)) {
      _seritEkle(y, p, r, yon, ilk && basVar, son && sonVar);
    }
    final ek = once >= 1 ? 0.0 : 1 - (1 - ton) / (1 - once);
    once = ton;
    if (ek > 0) l.add((yol: y, dolgu: true, ton: ek.clamp(0, 1)));
  }
  return l;
}

/// Noktalar, yarıçaplar, yönler; aralık parçanın başına, sonuna değiyor mu?
typedef _Serit = (List<Offset>, List<double>, List<Offset>, bool, bool);

/// Tonu [esik] ve üstünde olan aralıklar; kesim yeri iki nokta arasında tam
/// hesaplanır.
List<_Serit> _esiktenBuyuk(_Iz z, int a, int b, double esik) {
  final l = <_Serit>[];
  var p = <Offset>[], r = <double>[], v = <Offset>[];
  var ilk = false;
  void kapat(bool son) {
    if (p.length > 1) l.add((p, r, v, ilk, son));
    p = [];
    r = [];
    v = [];
    ilk = false;
  }

  for (var i = a; i <= b; i++) {
    final ic = z.t[i] >= esik;
    if (i > a) {
      final once = z.t[i - 1] >= esik;
      if (ic != once) {
        final u = (esik - z.t[i - 1]) / (z.t[i] - z.t[i - 1]);
        final o = Offset.lerp(z.p[i - 1], z.p[i], u)!;
        final ro = z.r[i - 1] + (z.r[i] - z.r[i - 1]) * u;
        p.add(o);
        r.add(ro);
        v.add(Offset.lerp(z.yon[i - 1], z.yon[i], u)!);
        if (once) kapat(false);
      }
    }
    if (ic) {
      if (i == a) ilk = true;
      p.add(z.p[i]);
      r.add(z.r[i]);
      v.add(z.yon[i]);
    }
  }
  kapat(true);
  return l;
}

/// Kalınlığı değişen şeridin dış sınırını [y]ye ekler. Dar dönüşte iç kenar
/// kendi üstüne katlanır; orada şerit bölünür ve arası daireyle dolar ki
/// çizgide delik açılmasın.
void _seritEkle(
  Path y,
  List<Offset> p,
  List<double> r,
  List<Offset> yonler,
  bool basYuvarlak,
  bool sonYuvarlak,
) {
  void daire(int i) => y.addOval(Rect.fromCircle(center: p[i], radius: r[i]));
  final sol = <Offset>[], sag = <Offset>[];
  void kapat() {
    if (sol.length > 1) {
      y.moveTo(sol.first.dx, sol.first.dy);
      for (final o in sol.skip(1)) {
        y.lineTo(o.dx, o.dy);
      }
      for (final o in sag.reversed) {
        y.lineTo(o.dx, o.dy);
      }
      y.close();
    }
    sol.clear();
    sag.clear();
  }

  for (var i = 0; i < p.length; i++) {
    final yon = yonler[i];
    // Sağ kenar önce: dış sınır da dairelerle aynı yönde dönsün.
    final dik = Offset(-yon.dy, yon.dx) * r[i];
    final s = p[i] - dik, g = p[i] + dik;
    if (sol.isNotEmpty) {
      final d = p[i] - p[i - 1];
      final ds = s - sol.last, dg = g - sag.last;
      if (ds.dx * d.dx + ds.dy * d.dy <= 0 ||
          dg.dx * d.dx + dg.dy * d.dy <= 0) {
        kapat();
        daire(i - 1);
        daire(i);
      }
    }
    sol.add(s);
    sag.add(g);
  }
  kapat();
  if (basYuvarlak) daire(0);
  if (sonYuvarlak) daire(p.length - 1);
}
