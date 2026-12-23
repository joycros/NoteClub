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
