import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Belgenin köşeleri: sol üst, sağ üst, sağ alt, sol alt. Değerler resmin
/// eni ve boyuna göre 0-1 arasıdır.
class Dortgen {
  const Dortgen(this.k);
  final List<Offset> k;

  static const tam = Dortgen([
    Offset(.04, .04),
    Offset(.96, .04),
    Offset(.96, .96),
    Offset(.04, .96),
  ]);

  Dortgen yumusat(Dortgen yeni, double t) =>
      Dortgen([for (var i = 0; i < 4; i++) Offset.lerp(k[i], yeni.k[i], t)!]);

  double uzaklik(Dortgen o) =>
      [for (var i = 0; i < 4; i++) (k[i] - o.k[i]).distance].reduce(math.max);

  Dortgen koseTasi(int i, Offset p) => Dortgen([
    for (var j = 0; j < 4; j++)
      j == i ? Offset(p.dx.clamp(0, 1), p.dy.clamp(0, 1)) : k[j],
  ]);

  /// İçe çökmemiş ve kenarları kesişmeyen dörtgen mi?
  bool get gecerli {
    for (var i = 0; i < 4; i++) {
      final a = k[i], b = k[(i + 1) % 4], c = k[(i + 2) % 4];
      final u = b - a, v = c - b;
      if (u.dx * v.dy - u.dy * v.dx <= .0004) return false;
    }
    return true;
  }
}

/// Gri resim; her nokta bir bayt.
class GriResim {
  const GriResim(this.en, this.boy, this.veri);
  final int en;
  final int boy;
  final Uint8List veri;

  /// Kenar aramak için [enCok] noktaya kadar küçültür.
  GriResim kucult(int enCok) {
    final n = math.max(en, boy);
    if (n <= enCok) return this;
    final k = n / enCok, e = (en / k).round(), b = (boy / k).round();
    final v = Uint8List(e * b);
    for (var y = 0; y < b; y++) {
      final y0 = (y * k).floor(), y1 = math.min(boy, ((y + 1) * k).ceil());
      for (var x = 0; x < e; x++) {
        final x0 = (x * k).floor(), x1 = math.min(en, ((x + 1) * k).ceil());
        var t = 0, s = 0;
        for (var j = y0; j < y1; j++) {
          for (var i = x0; i < x1; i++) {
            t += veri[j * en + i];
            s++;
          }
        }
        v[y * e + x] = t ~/ s;
      }
    }
    return GriResim(e, b, v);
  }
}

class _Dogru {
  _Dogru(this.aci, this.uzaklik, this.oy);

  /// Doğruya dik yönün açısı (radyan) ve başlangıca uzaklığı.
  final double aci;
  final double uzaklik;
  final double oy;
  late final c = math.cos(aci), s = math.sin(aci);

  Offset? kesis(_Dogru o) {
    final d = c * o.s - s * o.c;
    if (d.abs() < .2) return null;
    return Offset(
      (uzaklik * o.s - o.uzaklik * s) / d,
      (c * o.uzaklik - o.c * uzaklik) / d,
    );
  }
}

/// Fotoğraftaki belgenin kenarlarını bulur; emin değilse boş döner. Bütün iş
/// telefonda, internetsiz yapılır.
///
/// Yol: kenar noktaları (Sobel), doğrular (Hough), sonra dört doğrudan oluşan
/// ve kenarları gerçekten görünen en büyük dörtgen.
Dortgen? belgeBul(GriResim ham) {
  final g = _yumusat(ham.kucult(240));
  final w = g.en, h = g.boy;
  if (w < 40 || h < 40) return null;

  final gx = Int16List(w * h), gy = Int16List(w * h);
  final guc = Uint16List(w * h);
  final sayim = Int32List(1500);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x, v = g.veri;
      final a = v[i - w - 1], b = v[i - w], c = v[i - w + 1];
      final d = v[i - 1], e = v[i + 1];
      final f = v[i + w - 1], k = v[i + w], l = v[i + w + 1];
      final dx = c + 2 * e + l - a - 2 * d - f;
      final dy = f + 2 * k + l - a - 2 * b - c;
      gx[i] = dx;
      gy[i] = dy;
      final m = math.sqrt(dx * dx + dy * dy).round();
      guc[i] = m;
      sayim[m]++;
    }
  }
  // En güçlü %12 kenar sayılır; soluk kâğıtta da en az bir fark aranır.
  var esik = sayim.length - 1, birikim = 0;
  final sinir = w * h * .12;
  while (esik > 22 && (birikim < sinir || esik > 70)) {
    birikim += sayim[esik--];
  }

  final kenar = Uint8List(w * h);
  const aciSay = 90;
  final enUzak = math.sqrt(w * w + h * h);
  final rSay = (enUzak * 2 / 2).ceil() + 2;
  final oylar = Float32List(aciSay * rSay);
  final cos = [for (var i = 0; i < aciSay; i++) math.cos(i * math.pi / aciSay)];
  final sin = [for (var i = 0; i < aciSay; i++) math.sin(i * math.pi / aciSay)];
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x, m = guc[i];
      if (m < esik) continue;
      // Kenar tek nokta kalınlığına iner.
      final yatay = gx[i].abs() > gy[i].abs();
      final o = yatay ? 1 : w;
      if (guc[i - o] > m || guc[i + o] >= m) continue;
      kenar[i] = 1;
      var t = math.atan2(gy[i], gx[i]);
      if (t < 0) t += math.pi;
      final ta = (t / math.pi * aciSay).round();
      for (var d = -3; d <= 3; d++) {
        final a = (ta + d + aciSay) % aciSay;
        final r = x * cos[a] + y * sin[a] + enUzak;
        final j = r / 2, j0 = j.floor(), pay = j - j0;
        final oy = 1 - d.abs() * .18;
        oylar[a * rSay + j0] += oy * (1 - pay);
        oylar[a * rSay + j0 + 1] += oy * pay;
      }
    }
  }

  // Doğru adayları: iki yön için en çok oy alanlar.
  List<_Dogru> adaylar(bool dikey) {
    final l = <_Dogru>[];
    final kopya = Float32List.fromList(oylar);
    bool yonu(int a) {
      final derece = a * 180 / aciSay;
      final d = math.min(derece, 180 - derece);
      return dikey ? d <= 42 : d >= 48;
    }

    final enAz = math.min(w, h) * .1;
    while (l.length < 28) {
      var enIyi = 0.0, yer = -1;
      for (var a = 0; a < aciSay; a++) {
        if (!yonu(a)) continue;
        for (var j = a * rSay; j < (a + 1) * rSay; j++) {
          if (kopya[j] > enIyi) {
            enIyi = kopya[j];
            yer = j;
          }
        }
      }
      if (yer < 0 || enIyi < enAz) break;
      final a = yer ~/ rSay, r = yer % rSay;
      l.add(_Dogru(a * math.pi / aciSay, r * 2 - enUzak, enIyi));
      for (var da = -5; da <= 5; da++) {
        var b = a + da, rr = r;
        if (b < 0 || b >= aciSay) {
          b = (b + aciSay) % aciSay;
          // Açı yarım tur dönünce uzaklığın işareti değişir.
          rr = ((-(r * 2 - enUzak) + enUzak) / 2).round();
        }
        for (var dr = -3; dr <= 3; dr++) {
          final j = rr + dr;
          if (j >= 0 && j < rSay) kopya[b * rSay + j] = 0;
        }
      }
    }
    return l;
  }

  final dik = adaylar(true), yat = adaylar(false);
  if (dik.length < 2 || yat.length < 2) return null;

  /// Kenarın ne kadarı gerçekten görünüyor, içi dışından ne kadar açık ve
  /// köşelere yakın uçları ne kadar görünüyor.
  (double, double, double) destek(Offset a, Offset b, Offset orta) {
    final n = math.max(12, ((b - a).distance / 3).round());
    final u = (b - a) / (b - a).distance;
    var dis = Offset(u.dy, -u.dx);
    if ((orta - a).dx * dis.dx + (orta - a).dy * dis.dy > 0) dis = -dis;
    var gorunen = 0, sayilan = 0;
    final uc = [0, 0], ucta = [0, 0];
    var fark = 0.0;
    for (var i = 1; i < n; i++) {
      final p = Offset.lerp(a, b, i / n)!;
      if (p.dx < 2 || p.dy < 2 || p.dx > w - 3 || p.dy > h - 3) continue;
      sayilan++;
      var var_ = false;
      for (var t = -2; t <= 2 && !var_; t++) {
        final q = p + dis * t.toDouble();
        final x = q.dx.round(), y = q.dy.round();
        if (x < 1 || y < 1 || x > w - 2 || y > h - 2) continue;
        final j = y * w + x;
        if (kenar[j] == 0) continue;
        final m = guc[j];
        var_ = ((gx[j] * dis.dx + gy[j] * dis.dy) / m).abs() > .8;
      }
      if (var_) gorunen++;
      if (i * 4 <= n || i * 4 >= n * 3) {
        final hangi = i * 4 <= n ? 0 : 1;
        ucta[hangi]++;
        if (var_) uc[hangi]++;
      }
      final ic = p - dis * 5, ds = p + dis * 5;
      int oku(Offset q) =>
          g.veri[q.dy.round().clamp(0, h - 1) * w +
              q.dx.round().clamp(0, w - 1)];
      fark += oku(ic) - oku(ds);
    }
    if (sayilan < 6) return (0, 0, 0);
    return (
      gorunen / sayilan,
      fark / sayilan,
      math.min(
        ucta[0] == 0 ? 1.0 : uc[0] / ucta[0],
        ucta[1] == 0 ? 1.0 : uc[1] / ucta[1],
      ),
    );
  }

  List<Offset>? enIyi;
  var enPuan = 0.0;
  final alan = w * h;
  for (var i = 0; i < yat.length; i++) {
    for (var j = i + 1; j < yat.length; j++) {
      for (var m = 0; m < dik.length; m++) {
        for (var n = m + 1; n < dik.length; n++) {
          final l = [
            yat[i].kesis(dik[m]),
            yat[i].kesis(dik[n]),
            yat[j].kesis(dik[m]),
            yat[j].kesis(dik[n]),
          ];
          if (l.contains(null)) continue;
          final k = _sirala([for (final p in l) p!]);
          if (k.any(
            (p) =>
                p.dx < -w * .03 ||
                p.dy < -h * .03 ||
                p.dx > w * 1.03 ||
                p.dy > h * 1.03,
          )) {
            continue;
          }
          final a = _alan(k);
          if (a < alan * .07 || !_duzgun(k)) continue;
          final buyukluk = math.pow(a / alan, .32);
          // Kenarları kusursuz olsa da en iyiyi geçemeyecekse bakılmaz.
          if (buyukluk * 1.28 <= enPuan) continue;
          final orta = (k[0] + k[1] + k[2] + k[3]) / 4;
          var toplam = 0.0, enAz = 1.0, uclar = 0.0, isik = 0;
          for (var s = 0; s < 4 && enAz >= .38; s++) {
            final (d, f, u) = destek(k[s], k[(s + 1) % 4], orta);
            toplam += d;
            uclar += u / 4;
            enAz = math.min(enAz, d);
            if (f > 6) isik++;
            if (f < -6) isik--;
          }
          if (enAz < .38 || toplam < 2.5) continue;
          final ort = toplam / 4;
          final puan =
              ort *
              ort *
              buyukluk *
              (1 + .07 * isik.abs()) *
              (.5 + .5 * enAz) *
              (.55 + .45 * uclar);
          if (puan > enPuan) {
            enPuan = puan;
            enIyi = k;
          }
        }
      }
    }
  }
  if (enIyi == null) return null;
  final son = _oturt(enIyi, kenar, gx, gy, guc, w, h);
  final d = Dortgen([
    for (final p in son)
      Offset(((p.dx + .5) / w).clamp(0, 1), ((p.dy + .5) / h).clamp(0, 1)),
  ]);
  return d.gecerli ? d : null;
}

/// Her kenarı çevresindeki gerçek kenar noktalarına oturtur; köşeler yarım
/// noktadan ince bulunur.
List<Offset> _oturt(
  List<Offset> k,
  Uint8List kenar,
  Int16List gx,
  Int16List gy,
  Uint16List guc,
  int w,
  int h,
) {
  final dogrular = <_Dogru>[];
  for (var i = 0; i < 4; i++) {
    final a = k[i], b = k[(i + 1) % 4], boy = (b - a).distance;
    final u = (b - a) / boy, dik = Offset(-u.dy, u.dx);
    var n = 0.0, sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0, syy = 0.0;
    for (var t = boy * .04; t < boy * .96; t++) {
      for (var d = -3; d <= 3; d++) {
        final p = a + u * t + dik * d.toDouble();
        final x = p.dx.round(), y = p.dy.round();
        if (x < 1 || y < 1 || x > w - 2 || y > h - 2) continue;
        final j = y * w + x;
        if (kenar[j] == 0) continue;
        if (((gx[j] * dik.dx + gy[j] * dik.dy) / guc[j]).abs() < .85) continue;
        n++;
        sx += x;
        sy += y;
        sxx += x * x;
        sxy += x * y;
        syy += y * y;
      }
    }
    _Dogru? yeni;
    if (n >= 10) {
      final ox = sx / n, oy = sy / n;
      final xx = sxx / n - ox * ox, xy = sxy / n - ox * oy;
      final yy = syy / n - oy * oy;
      final yon = .5 * math.atan2(2 * xy, xx - yy);
      final aci = yon + math.pi / 2;
      final fark = (math.cos(yon) * u.dx + math.sin(yon) * u.dy).abs();
      if (fark > .996) {
        yeni = _Dogru(aci, ox * math.cos(aci) + oy * math.sin(aci), n);
      }
    }
    final aci = math.atan2(dik.dy, dik.dx);
    dogrular.add(yeni ?? _Dogru(aci, a.dx * dik.dx + a.dy * dik.dy, 0));
  }
  return [
    for (var i = 0; i < 4; i++)
      dogrular[(i + 3) % 4].kesis(dogrular[i]) ?? k[i],
  ];
}

GriResim _yumusat(GriResim g) {
  final w = g.en, h = g.boy, v = g.veri;
  final a = Uint8List(w * h), b = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final sol = x > 0 ? v[i - 1] : v[i], sag = x < w - 1 ? v[i + 1] : v[i];
      a[i] = (sol + 2 * v[i] + sag) >> 2;
    }
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      final u = y > 0 ? a[i - w] : a[i], d = y < h - 1 ? a[i + w] : a[i];
      b[i] = (u + 2 * a[i] + d) >> 2;
    }
  }
  return GriResim(w, h, b);
}

/// Köşeleri sol üstten başlayıp saat yönünde dizer.
List<Offset> _sirala(List<Offset> l) {
  final o = (l[0] + l[1] + l[2] + l[3]) / 4;
  final s = [...l]
    ..sort((a, b) => (a - o).direction.compareTo((b - o).direction));
  // direction: -pi..pi; saat yönünde artar. Sol üst en küçük x+y olandır.
  var ilk = 0;
  for (var i = 1; i < 4; i++) {
    if (s[i].dx + s[i].dy < s[ilk].dx + s[ilk].dy) ilk = i;
  }
  return [for (var i = 0; i < 4; i++) s[(ilk + i) % 4]];
}

double _alan(List<Offset> k) {
  var t = 0.0;
  for (var i = 0; i < 4; i++) {
    final a = k[i], b = k[(i + 1) % 4];
    t += a.dx * b.dy - b.dx * a.dy;
  }
  return t.abs() / 2;
}

/// Köşe açıları 50-130 derece arasında, kenarlar çok kısa değil.
bool _duzgun(List<Offset> k) {
  for (var i = 0; i < 4; i++) {
    final u = k[(i + 3) % 4] - k[i], v = k[(i + 1) % 4] - k[i];
    final m = u.distance * v.distance;
    if (u.distance < 18 || m == 0) return false;
    if (((u.dx * v.dx + u.dy * v.dy) / m).abs() > .64) return false;
  }
  return true;
}
