import 'package:flutter/widgets.dart';

import '../ortak/simgeler.dart';

/// Simgenin bir katmanı: yol, dolgu rengi ve çizgi.
class _Kat {
  const _Kat(this.yol, {this.dolgu = _Dolgu.yok});
  final String yol;
  final _Dolgu dolgu;
}

enum _Dolgu { yok, yazi, renk }

/// Çizim şeridinin iki renkli simgeleri. Kalemin ucu, seçili renkle boyanır.
enum CizimSimgesi {
  kalem(45, [
    _Kat(
      'M9 4.500A1.500 1.500 0 0110.500 3h3A1.500 1.500 0 0115 4.500V15H9z',
      dolgu: _Dolgu.renk,
    ),
    _Kat('M9 15h6l-2 5.500h-2z'),
    _Kat('M12 20.500V23'),
  ]),
  fosforlu(45, [
    _Kat(
      'M8.500 4A1.500 1.500 0 0110 2.500h4A1.500 1.500 0 0115.500 4v9h-7z',
      dolgu: _Dolgu.renk,
    ),
    _Kat('M8.500 13h7l-1.500 4h-4z'),
    _Kat('M10 17h4v2.500L10 22z', dolgu: _Dolgu.yazi),
  ]),
  silgi(45, [
    _Kat(
      'M8 5.500A2.500 2.500 0 0110.500 3h3A2.500 2.500 0 0116 5.500V14H8z',
      dolgu: _Dolgu.yazi,
    ),
    _Kat(
      'M8 14h8v4.500a2.500 2.500 0 01-2.500 2.500h-3A2.500 2.500 0 018 18.500z',
    ),
  ]),
  kement(0, [
    _Kat(
      'M5.200 7.100A8.500 6.300 0 018 5.300M10.700 4.550A8.500 6.300 0 0113.700 4.600M16.300 5.250A8.500 6.300 0 0118.900 7.100M20.200 9.300A8.500 6.300 0 0120.200 12.300M18.800 14.600A8.500 6.300 0 0116.300 16.300M13.700 17A8.500 6.300 0 0110.500 17M7.900 16.400A8.500 6.300 0 015.200 14.500M3.800 12.300A8.500 6.300 0 013.800 9.300',
    ),
    _Kat('M8 17.500c-1.500 1-1.300 2.500.5 3'),
  ]),
  dikdortgen(0, [
    _Kat(
      'M4.500 8V7A1.500 1.500 0 016 5.500h1M10 5.500h4M17 5.500h1A1.500 1.500 0 0119.500 7v1M19.500 10.500v3M19.500 16v1a1.500 1.500 0 01-1.500 1.500h-1M14 18.500h-4M7 18.500H6A1.500 1.500 0 014.500 17v-1M4.500 13.500v-3',
    ),
  ]),
  sekil(0, [
    _Kat('M9 3.500a5.500 5.500 0 110 11 5.500 5.500 0 010-11z'),
    _Kat(
      'M12.500 13H19a1.500 1.500 0 011.500 1.500V19a1.500 1.500 0 01-1.500 1.500h-5a1.500 1.500 0 01-1.500-1.500z',
      dolgu: _Dolgu.yazi,
    ),
  ]),
  cetvel(-45, [
    _Kat(
      'M3.800 8h16.400A1.800 1.800 0 0122 9.800v4.400a1.800 1.800 0 01-1.800 1.800H3.800A1.800 1.800 0 012 14.200V9.800A1.800 1.800 0 013.800 8z',
    ),
    _Kat('M6 8v3.200M9.500 8v2.200M13 8v3.200M16.500 8v2.200'),
  ]),
  lazer(45, [
    _Kat('M9 5a3 3 0 016 0v9H9z', dolgu: _Dolgu.renk),
    _Kat('M9 14h6v3.500H9z'),
  ]),
  stil(0, [
    _Kat(
      'M4 19.500L10.500 5.500a1.700 1.700 0 013 0L20 19.500h-3.600L15 16H9l-1.400 3.500zM10.300 13h3.400L12 9z',
      dolgu: _Dolgu.renk,
    ),
  ]),
  kilit(0, [
    _Kat(
      'M10 20.500H6.500A1.500 1.500 0 015 19V5a1.500 1.500 0 011.500-1.500h10A1.500 1.500 0 0118 5v5',
    ),
    _Kat(
      'M14.300 15.500h5.400a1.300 1.300 0 011.300 1.300v2.900a1.300 1.300 0 01-1.300 1.300h-5.400a1.300 1.300 0 01-1.300-1.300v-2.900a1.300 1.300 0 011.300-1.300z',
      dolgu: _Dolgu.yazi,
    ),
    _Kat('M15 15.500V14a2 2 0 014 0v1.500'),
  ]);

  const CizimSimgesi(this._aci, this._katlar);
  final double _aci;
  final List<_Kat> _katlar;
}

const gokkusagi = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFB07CF5), Color(0xFF5AD6C4), Color(0xFFF5E14A)],
);

class CizimSimge extends StatelessWidget {
  const CizimSimge(
    this.simge, {
    super.key,
    required this.yazi,
    this.renk,
    this.gecis,
    this.boyut = 24,
  });

  final CizimSimgesi simge;
  final Color yazi;
  final Color? renk;
  final Gradient? gecis;
  final double boyut;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(boyut),
    painter: _Boyaci(simge, yazi, renk ?? yazi, gecis),
  );
}

class _Boyaci extends CustomPainter {
  _Boyaci(this.simge, this.yazi, this.renk, this.gecis);
  final CizimSimgesi simge;
  final Color yazi;
  final Color renk;
  final Gradient? gecis;

  @override
  void paint(Canvas t, Size b) {
    t.scale(b.width / 24);
    t.save();
    if (simge._aci != 0) {
      t
        ..translate(12, 12)
        ..rotate(simge._aci * 3.14159265 / 180)
        ..translate(-12, -12);
    }
    for (final k in simge._katlar) {
      final y = svgYolu(k.yol);
      if (k.dolgu != _Dolgu.yok) {
        final p = Paint()..color = k.dolgu == _Dolgu.renk ? renk : yazi;
        if (k.dolgu == _Dolgu.renk && gecis != null) {
          p.shader = gecis!.createShader(y.getBounds());
        }
        t.drawPath(
          simge == CizimSimgesi.stil
              ? (Path.from(y)..fillType = PathFillType.evenOdd)
              : y,
          p,
        );
      }
      t.drawPath(y, _cizgi);
    }
    t.restore();
    if (simge == CizimSimgesi.lazer) {
      t.drawPath(
        svgYolu('M3 18.500l1.800.2M5.500 21l-.2-1.800M2.500 21.500l1-1'),
        _cizgi,
      );
    }
  }

  Paint get _cizgi => Paint()
    ..color = yazi
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.7
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(_Boyaci e) =>
      e.simge != simge || e.yazi != yazi || e.renk != renk || e.gecis != gecis;
}
