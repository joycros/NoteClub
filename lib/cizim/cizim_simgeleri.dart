import 'package:flutter/widgets.dart';

import '../ortak/simgeler.dart';

/// Çizim şeridinin simgeleri: not şeridindekiler gibi ince çizgili, içi boş.
/// Rengi olan aracın altında seçili renk bir çizgi olarak durur.
enum CizimSimgesi {
  kalem([
    'M4.500 17.300l.9-3.900L15.200 3.600a1.900 1.900 0 012.700 0l.9.9a1.900 1.900 0 010 2.700L9 17z',
    'M13.400 5.400l3.600 3.600',
  ]),
  fosforlu([
    'M8.300 10.300l5.700-6.800a1.500 1.500 0 012.100-.2l3 2.500a1.500 1.500 0 01.2 2.100l-5.700 6.800z',
    'M8.300 10.300l-.8 3.400 2.600 2.200 3.500-.7M7.500 13.700l-3 3.300h4.300l1.300-1.100',
  ]),
  silgi([
    'M9.500 19H20M13.300 5.200l5.500 5.500a1.500 1.500 0 010 2.100L12.600 19H8.400l-3.200-3.200a1.500 1.500 0 010-2.100l6-8.500a1.500 1.500 0 012.100 0zM9 9.500l6.500 6.500',
  ]),
  kement([
    'M5.200 7.100A8.500 6.300 0 018 5.300M10.700 4.550A8.500 6.300 0 0113.700 4.600M16.300 5.250A8.500 6.300 0 0118.900 7.100M20.200 9.300A8.500 6.300 0 0120.200 12.300M18.800 14.600A8.500 6.300 0 0116.300 16.300M13.700 17A8.500 6.300 0 0110.500 17M7.900 16.400A8.500 6.300 0 015.200 14.500M3.800 12.300A8.500 6.300 0 013.800 9.300',
    'M8 17.500c-1.500 1-1.300 2.500.5 3',
  ]),
  dikdortgen([
    'M4.500 8V7A1.500 1.500 0 016 5.500h1M10 5.500h4M17 5.500h1A1.500 1.500 0 0119.500 7v1M19.500 10.500v3M19.500 16v1a1.500 1.500 0 01-1.500 1.500h-1M14 18.500h-4M7 18.500H6A1.500 1.500 0 014.500 17v-1M4.500 13.500v-3',
  ]),
  sekil([
    'M9 3.500a5.500 5.500 0 110 11 5.500 5.500 0 010-11z',
    'M16 12h3a1.500 1.500 0 011.500 1.500V19a1.500 1.500 0 01-1.500 1.500h-5.500A1.500 1.500 0 0112 19v-2',
  ]),
  cetvel([
    'M3.800 8h16.400A1.800 1.800 0 0122 9.800v4.400a1.800 1.800 0 01-1.800 1.800H3.800A1.800 1.800 0 012 14.200V9.800A1.800 1.800 0 013.800 8z',
    'M6 8v3.200M9.500 8v2.200M13 8v3.200M16.500 8v2.200',
  ], aci: -45),
  lazer(['M9 6a3 3 0 016 0v11.500H9z', 'M9 13.500h6'], aci: 45),
  stil(['M5 17L11 4.500h2L19 17M7.500 12.500h9']),
  kilit([
    'M10 20.500H6.500A1.500 1.500 0 015 19V5a1.500 1.500 0 011.500-1.500h10A1.500 1.500 0 0118 5v5',
    'M14.300 15.500h5.400a1.300 1.300 0 011.300 1.300v2.900a1.300 1.300 0 01-1.300 1.300h-5.400a1.300 1.300 0 01-1.300-1.300v-2.900a1.300 1.300 0 011.300-1.300z',
    'M15 15.500V14a2 2 0 014 0v1.500',
  ]);

  const CizimSimgesi(this._yollar, {double aci = 0}) : _aci = aci;
  final List<String> _yollar;
  final double _aci;
}

const gokkusagi = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFFB07CF5), Color(0xFF5AD6C4), Color(0xFFF5E14A)],
);

class CizimSimge extends StatelessWidget {
  const CizimSimge(
    this.simge, {
    super.key,
    required this.yazi,
    this.renk,
    this.gecis,
    this.zemin,
    this.boyut = 24,
  });

  final CizimSimgesi simge;
  final Color yazi;

  /// Seçili renk; boşsa simgenin altında çizgi olmaz.
  final Color? renk;
  final Gradient? gecis;

  /// Simgenin üstünde durduğu renk: renk çizgisi ona karışırsa kenarı çizilir.
  final Color? zemin;
  final double boyut;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(boyut),
    painter: _Boyaci(simge, yazi, renk, gecis, zemin),
  );
}

class _Boyaci extends CustomPainter {
  _Boyaci(this.simge, this.yazi, this.renk, this.gecis, this.zemin);
  final CizimSimgesi simge;
  final Color yazi;
  final Color? renk;
  final Gradient? gecis;
  final Color? zemin;

  static const _altta = RRect.fromLTRBXY(2.7, 20.2, 21.3, 22.8, 1.3, 1.3);

  bool get _karisir {
    final z = zemin;
    if (z == null || gecis != null) return false;
    final a = renk!.computeLuminance() + .05, b = z.computeLuminance() + .05;
    return (a > b ? a / b : b / a) < 1.6;
  }

  @override
  void paint(Canvas t, Size b) {
    t.scale(b.width / 24);
    final p = Paint()
      ..color = yazi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    t.save();
    if (simge == CizimSimgesi.lazer) {
      // Işığı ve altındaki renk çizgisi sığsın diye biraz küçük.
      t
        ..translate(2.16, -.48)
        ..scale(.86);
      p.strokeWidth = 2.05;
      t.drawPath(
        svgYolu('M3 18.500l1.800.2M5.500 21l-.2-1.800M2.500 21.500l1-1'),
        p,
      );
    }
    if (simge._aci != 0) {
      t
        ..translate(12, 12)
        ..rotate(simge._aci * 3.14159265 / 180)
        ..translate(-12, -12);
    }
    for (final y in simge._yollar) {
      t.drawPath(svgYolu(y), p);
    }
    t.restore();
    if (renk == null) return;
    t.drawRRect(
      _altta,
      Paint()
        ..color = renk!
        ..shader = gecis?.createShader(_altta.outerRect),
    );
    if (_karisir) {
      t.drawRRect(
        _altta,
        Paint()
          ..color = yazi.withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9,
      );
    }
  }

  @override
  bool shouldRepaint(_Boyaci e) =>
      e.simge != simge ||
      e.yazi != yazi ||
      e.renk != renk ||
      e.gecis != gecis ||
      e.zemin != zemin;
}
