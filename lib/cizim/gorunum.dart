import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'cizim_belgesi.dart';

/// Kâğıtların ekrandaki yeri: kaydırma ve yakınlaştırma.
class Gorunum extends ChangeNotifier {
  static const enAz = .5;
  static const enCok = 10.0;
  static const ara = 10.0;

  /// Son kâğıdın altında "Sayfa ekle" için kalan yer (ekran birimi).
  static const altBosluk = 150.0;

  Size alan = Size.zero;
  double yakinlik = 1;

  /// Belgenin sol üstünün ekrandaki yeri.
  Offset kayma = Offset.zero;

  List<Rect> _yerler = const [Rect.fromLTWH(0, 0, 420, 594)];

  /// Kâğıtların belge içindeki yerleri, alt alta.
  List<Rect> get yerler => _yerler;

  double get sigan => math.min(alan.width, 1400) / a4.width;
  double get olcek => sigan <= 0 ? 1 : sigan * yakinlik;

  void belgeKoy(CizimBelgesi b) {
    final l = <Rect>[];
    var y = 0.0;
    for (final s in b.sayfalar) {
      l.add(Rect.fromLTWH(0, y, s.boyut.width, s.boyut.height));
      y += s.boyut.height + ara;
    }
    _yerler = l;
    _sinirla();
    notifyListeners();
  }

  void alanKoy(Size s) {
    if (s == alan || s.isEmpty) return;
    // Ekran dönünce aynı yer görünsün.
    final ust = alan.isEmpty ? 0.0 : -kayma.dy / olcek;
    alan = s;
    kayma = Offset(kayma.dx, -ust * olcek);
    _sinirla();
  }

  Offset belgeye(Offset ekran) => (ekran - kayma) / olcek;
  Offset ekrana(Offset belge) => belge * olcek + kayma;

  /// Ekran noktasının üstünde olduğu kâğıdın sırası; aradaysa en yakını.
  int sayfaSirasi(Offset ekran) {
    final y = belgeye(ekran).dy;
    // Yüzlerce sayfalık PDF'te her karede baştan aranmaz.
    var a = 0, b = _yerler.length - 1;
    while (a < b) {
      final o = (a + b) >> 1;
      y < _yerler[o].bottom + ara / 2 ? b = o : a = o + 1;
    }
    return a;
  }

  /// Nokta gerçekten bir kâğıdın üstünde mi?
  bool kagitta(Offset ekran) {
    final p = belgeye(ekran);
    return _yerler[sayfaSirasi(ekran)].contains(p);
  }

  /// Ekranın ortasındaki kâğıt.
  int get ortadaki => sayfaSirasi(alan.center(Offset.zero));

  double get altSinir => _yerler.last.bottom * olcek + altBosluk;

  /// Kaydırılabilen toplam yol; sığan belgede sıfırdır.
  double get enCokKayma => math.max(0, altSinir - alan.height);

  /// Belgenin neresinde olunduğu, 0–1.
  double get oran =>
      enCokKayma <= 0 ? 0 : (-kayma.dy / enCokKayma).clamp(0.0, 1.0);

  void oranaGit(double o) {
    kayma = Offset(kayma.dx, -o.clamp(0.0, 1.0) * enCokKayma);
    _sinirla();
    notifyListeners();
  }

  /// Kaydırılabilecek son yere gelindi mi? Savrulma orada durur.
  bool kaydir(Offset d) {
    final once = kayma;
    kayma += d;
    _sinirla();
    if (kayma == once) return false;
    notifyListeners();
    return true;
  }

  /// [odak] ekranda yerinde kalacak biçimde yakınlaştırır.
  void yakinlastir(double yeni, Offset odak, {Offset tasi = Offset.zero}) {
    final p = belgeye(odak);
    yakinlik = yeni.clamp(enAz, enCok);
    kayma = odak + tasi - p * olcek;
    _sinirla();
    notifyListeners();
  }

  void sayfayaGit(int i) {
    if (i < 0 || i >= _yerler.length) return;
    kayma = Offset(kayma.dx, -_yerler[i].top * olcek);
    _sinirla();
    notifyListeners();
  }

  void _sinirla() {
    if (alan.isEmpty) return;
    final en = a4.width * olcek;
    kayma = Offset(
      en <= alan.width
          ? (alan.width - en) / 2
          : kayma.dx.clamp(alan.width - en, 0),
      kayma.dy.clamp(-enCokKayma, 0),
    );
  }
}
