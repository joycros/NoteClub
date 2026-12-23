import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Ekranın üstünde duran cetvel. Yeri ekran birimindedir; kâğıt kayınca
/// yerinde kalır.
class Cetvel {
  static const boy = 58.0;

  bool acik = false;
  Offset merkez = Offset.zero;
  double aci = 0;
  double en = 420;

  Offset get _yon => Offset(math.cos(aci), math.sin(aci));
  Offset get _dik => Offset(-_yon.dy, _yon.dx);

  double _boyunca(Offset p) {
    final v = p - merkez;
    return v.dx * _yon.dx + v.dy * _yon.dy;
  }

  double _uzak(Offset p) {
    final v = p - merkez;
    return v.dx * _dik.dx + v.dy * _dik.dy;
  }

  void ac(Size alan) {
    en = math.max(alan.width, alan.height) * 1.1;
    merkez = Offset(alan.width / 2, alan.height * .55);
    aci = 0;
    acik = true;
  }

  /// Gövdeden tutuldu mu? Kenarın ilk 8 birimi çizime ayrılır.
  bool govdede(Offset p) =>
      acik && _boyunca(p).abs() < en / 2 && _uzak(p).abs() < boy / 2 - 8;

  /// Kenara yakın başlayan çizginin hangi kenarı izleyeceği: -1 üst, 1 alt.
  int? kenar(Offset p) {
    if (!acik || _boyunca(p).abs() > en / 2) return null;
    final u = _uzak(p);
    return u.abs() <= boy / 2 + 30 && u.abs() >= boy / 2 - 8
        ? (u < 0 ? -1 : 1)
        : null;
  }

  /// Noktayı kenarın [pay] kadar dışına indirir.
  Offset uydur(Offset p, int kenar, double pay) =>
      merkez + _yon * _boyunca(p) + _dik * (kenar * (boy / 2 + pay));

  void ciz(Canvas t, {required bool koyu}) {
    t
      ..save()
      ..translate(merkez.dx, merkez.dy)
      ..rotate(aci);
    final r = Rect.fromCenter(center: Offset.zero, width: en, height: boy);
    final c = koyu ? const Color(0xFFE6E6E8) : const Color(0xFF3A3A3D);
    t
      ..drawRect(
        r,
        Paint()
          ..color = koyu ? const Color(0x806D6D72) : const Color(0x80C9C9CE),
      )
      ..drawRect(
        r,
        Paint()
          ..color = koyu ? const Color(0xFFA5A5AA) : const Color(0xFF8A8A8E)
          ..style = PaintingStyle.stroke,
      );
    final p = Paint()
      ..color = c
      ..strokeWidth = 1.2;
    final n = (en / 9).floor();
    for (var i = 0; i <= n; i++) {
      final x = -en / 2 + 6 + i * 9.0, h = i % 5 == 0 ? 14.0 : 8.0;
      t
        ..drawLine(Offset(x, -boy / 2), Offset(x, -boy / 2 + h), p)
        ..drawLine(Offset(x, boy / 2), Offset(x, boy / 2 - h), p);
    }
    t.restore();
  }
}
