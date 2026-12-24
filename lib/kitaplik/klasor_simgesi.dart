import 'package:flutter/material.dart';

import '../ortak/renkler.dart';

/// Küçük, renkli klasör çizimi (genişlik : yükseklik = 44 : 34).
class KlasorSimgesi extends StatelessWidget {
  const KlasorSimgesi(this.renk, {super.key, this.genislik = 44});

  final VurguRenk renk;
  final double genislik;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(genislik, genislik * 34 / 44),
    painter: _KlasorBoyaci(renk),
  );
}

class _KlasorBoyaci extends CustomPainter {
  _KlasorBoyaci(this.renk);
  final VurguRenk renk;

  static final _arka = Path()
    ..moveTo(5, 0)
    ..lineTo(15, 0)
    ..cubicTo(18.5, 0, 19, 3.8, 22.5, 3.8)
    ..lineTo(38.5, 3.8)
    ..cubicTo(41.5, 3.8, 44, 6.3, 44, 9.3)
    ..lineTo(44, 26)
    ..lineTo(0, 26)
    ..lineTo(0, 5)
    ..cubicTo(0, 2.2, 2.2, 0, 5, 0)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44);
    canvas
      ..drawPath(_arka, Paint()..color = renk.arka)
      ..drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(6, 7, 32, 12),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        ),
        Paint()..color = Colors.white,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 12, 44, 22),
          const Radius.circular(5.5),
        ),
        Paint()..color = renk.acikTon,
      );
  }

  @override
  bool shouldRepaint(_KlasorBoyaci e) => e.renk != renk;
}

/// Renkli klasörle aynı boyda ve biçimde, yalnız çizgiden klasör; ortasında
/// artı vardır.
class YeniKlasorSimgesi extends StatelessWidget {
  const YeniKlasorSimgesi({super.key, this.genislik = 44, required this.renk});

  final double genislik;
  final Color renk;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(genislik, genislik * 34 / 44),
    painter: _CizgiBoyaci(renk),
  );
}

class _CizgiBoyaci extends CustomPainter {
  _CizgiBoyaci(this.renk);
  final Color renk;

  static final _yol = Path()
    ..moveTo(6.5, 1.3)
    ..lineTo(14.5, 1.3)
    ..cubicTo(18, 1.3, 19, 5, 22.5, 5)
    ..lineTo(37.5, 5)
    ..cubicTo(40.500, 5, 42.7, 7.2, 42.7, 10.2)
    ..lineTo(42.7, 27.5)
    ..cubicTo(42.7, 30.5, 40.5, 32.7, 37.5, 32.7)
    ..lineTo(6.5, 32.7)
    ..cubicTo(3.5, 32.7, 1.3, 30.5, 1.3, 27.5)
    ..lineTo(1.3, 6.5)
    ..cubicTo(1.3, 3.5, 3.5, 1.3, 6.5, 1.3)
    ..close()
    ..moveTo(22, 13)
    ..lineTo(22, 25)
    ..moveTo(16, 19)
    ..lineTo(28, 19);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 44)
      ..drawPath(
        _yol,
        Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_CizgiBoyaci e) => e.renk != renk;
}
