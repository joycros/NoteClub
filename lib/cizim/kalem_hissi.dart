import 'dart:math' as math;

import 'ogeler.dart';

/// Kalemin kâğıda ne kadar bastığı (0–1). Ekran kaleminde gerçek basınç
/// okunur; parmakta basınç yoktur, her kalemin kendi huyu hareketten çıkarılır:
/// dolma kalem aşağı inerken bastırılır, yukarı çıkarken hafifler; fırça
/// hızlanınca incelir; keçeli yavaşlayınca mürekkep bırakır; tükenmez ve
/// kurşun hareketten etkilenmez.
class KalemHissi {
  double basinc = .5;
  bool _ilk = true;

  /// Fırça ve keçelide kalınlık hızın bu kadar milisaniye ardından gelir.
  static const _gecikme = 30.0;

  /// Dolma kalemin ucu, yön değişince bu kadar yol gittikçe açılıp kapanır.
  static const _esneme = 14.0;

  /// [okunan] ekran kaleminin basıncı; parmakta boştur.
  void basla(double? okunan) {
    basinc = okunan ?? .5;
    _ilk = true;
  }

  /// Uç, ekranda [adim] kadar yolu [ms] milisaniyede aldı; [inis] bu yolun ne
  /// kadarının aşağı doğru olduğudur (yukarı çıkarken eksi).
  void ilerle(
    CizgiTuru tur, {
    required double adim,
    required double ms,
    double inis = 0,
    double? okunan,
  }) {
    if (okunan != null) {
      basinc += (okunan - basinc) * .55;
      return;
    }
    final sure = math.max(1.0, ms), hiz = adim / sure;
    final hedef = switch (tur) {
      CizgiTuru.dolma => _dolma(inis / adim) - (hiz * .04).clamp(0, .08),
      CizgiTuru.firca => (.62 - hiz * .15).clamp(.14, .62),
      CizgiTuru.keceli => (.72 - hiz * .3).clamp(.3, .72),
      _ => null,
    };
    if (hedef == null) return;
    // Dolma kalem ilk yönüne göre başlar; öncesinde esneyecek bir şey yoktur.
    final pay = tur != CizgiTuru.dolma
        ? sure / _gecikme
        : _ilk
        ? double.infinity
        : adim / _esneme;
    _ilk = false;
    basinc += (hedef - basinc) * (1 - math.exp(-pay));
  }

  /// -1 dümdüz yukarı, 0 yatay, 1 dümdüz aşağı.
  static double _dolma(double yon) {
    final t = ((yon + .75) / 1.25).clamp(0.0, 1.0);
    return .2 + .46 * t * t * (3 - 2 * t);
  }
}

/// Yatık tutulan kurşun kalem ucunun yanıyla boyar: çizgi genişler, rengi
/// açılır. Yazarkenki doğal eğim (50 dereceye kadar) hiçbir şeyi değiştirmez.
({double en, double koyuluk}) kursunEgimi(double egim) {
  final t = ((egim * 180 / math.pi - 50) / 20).clamp(0.0, 1.0);
  return (en: 1 + 3.5 * t, koyuluk: 1 - .5 * t);
}

/// Parmakla çizilen fırça ve dolma kalemde ucun kâğıda değişi ve kalkışı:
/// çizginin başı ve sonu incelir. [n] x, y, basınç üçlüleridir.
List<double> uclariIncelt(List<double> n, CizgiTuru tur, double kalinlik) {
  final (bas, basta, son, sonda) = switch (tur) {
    CizgiTuru.firca => (3.4, .03, 3.0, .25),
    CizgiTuru.dolma => (3.0, .5, 1.5, .6),
    _ => (.0, 1.0, .0, 1.0),
  };
  if (bas == 0 || n.length < 6) return n;
  final yol = <double>[0];
  for (var i = 3; i < n.length; i += 3) {
    final dx = n[i] - n[i - 3], dy = n[i + 1] - n[i - 2];
    yol.add(yol.last + math.sqrt(dx * dx + dy * dy));
  }
  final boy = yol.last;
  if (boy <= 0) return n;
  // Kısa çizgide (nokta, virgül, çengel) ortası dolgun kalsın.
  final b = math.min(bas * kalinlik, boy * .35);
  final s = math.min(son * kalinlik, boy * .35);
  double carpan(double u) {
    var k = 1.0;
    if (u < b) k = basta + (1 - basta) * math.sin(math.pi / 2 * u / b);
    if (boy - u < s) {
      k *= sonda + (1 - sonda) * math.sin(math.pi / 2 * (boy - u) / s);
    }
    return k;
  }

  // Hızlı çizgide noktalar seyrektir; incelen yere birkaç nokta eklenir.
  final ara = [b * .2, b * .5, b, boy - s, boy - s * .5, boy - s * .2];
  final y = <double>[];
  for (var i = 0; i < yol.length; i++) {
    if (i > 0) {
      final u0 = yol[i - 1], u1 = yol[i], l = u1 - u0;
      for (final u in ara) {
        final yakin = u < boy / 2 ? b * .3 : s * .3;
        if (u - u0 < yakin || u1 - u < yakin) continue;
        final t = (u - u0) / l, j = i * 3;
        double kar(int k) => n[j - 3 + k] + (n[j + k] - n[j - 3 + k]) * t;
        y.addAll([kar(0), kar(1), kar(2) * carpan(u)]);
      }
    }
    y.addAll([n[i * 3], n[i * 3 + 1], n[i * 3 + 2] * carpan(yol[i])]);
  }
  return y;
}

/// "Çizgileri düzleştir": baştan sona dümdüz, ama basınç yol boyunca elin
/// yaptığı gibi değişir.
List<double> dumduz(List<double> n) {
  final adet = n.length ~/ 3;
  final yol = <double>[0];
  for (var i = 1; i < adet; i++) {
    final dx = n[i * 3] - n[i * 3 - 3], dy = n[i * 3 + 1] - n[i * 3 - 2];
    yol.add(yol.last + math.sqrt(dx * dx + dy * dy));
  }
  final x0 = n[0], y0 = n[1];
  final x1 = n[adet * 3 - 3], y1 = n[adet * 3 - 2];
  var sabit = true;
  for (var i = 1; i < adet; i++) {
    if ((n[i * 3 + 2] - n[2]).abs() > .02) sabit = false;
  }
  if (sabit || yol.last <= 0) return [x0, y0, n[2], x1, y1, n[2]];
  final y = <double>[];
  var j = 0;
  for (var k = 0; k <= 16; k++) {
    final t = k / 16, hedef = yol.last * t;
    while (j < adet - 2 && yol[j + 1] < hedef) {
      j++;
    }
    final l = yol[j + 1] - yol[j];
    final u = l <= 0 ? 0.0 : ((hedef - yol[j]) / l).clamp(0.0, 1.0);
    final p = n[j * 3 + 2] + (n[j * 3 + 5] - n[j * 3 + 2]) * u;
    y.addAll([x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, p]);
  }
  return y;
}
