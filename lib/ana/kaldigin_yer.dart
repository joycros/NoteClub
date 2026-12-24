import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'ana_sayfa.dart';

/// Son açılan sayfaların renkli kartları.
class KaldiginYer extends StatelessWidget {
  const KaldiginYer({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.depo.kaldiginYer;
    return Column(
      children: [
        BolumBasligi('Kaldığın yer'.tr),
        if (l.isEmpty)
          BolumBos('Açtığın son sayfalar burada görünür'.tr)
        else
          LayoutBuilder(
            builder: (context, k) {
              // Tablette kartlar satıra tam oturur: yatayda iki, dikeyde üç.
              final n = switch (context.duzen) {
                Duzen.telefon => 0,
                Duzen.dikey => 3,
                Duzen.yatay => k.maxWidth > 800 ? 4 : 2,
              };
              final ara = n == 0 ? 10.0 : 12.0;
              final en = n == 0 ? 206.0 : (k.maxWidth - 32 - ara * (n - 1)) / n;
              return SizedBox(
                height: n == 0 ? 164 : 190,
                child: ListView.separated(
                  clipBehavior: Clip.none,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: l.length,
                  separatorBuilder: (_, _) => SizedBox(width: ara),
                  itemBuilder: (_, i) => _Kart(l[i], en),
                ),
              );
            },
          ),
        const SizedBox(height: 26),
      ],
    );
  }
}

class _Kart extends StatelessWidget {
  const _Kart(this.sayfa, this.en);
  final Sayfa sayfa;
  final double en;

  static const _yazi = Color(0xFF141414);

  @override
  Widget build(BuildContext context) => Dokun(
    onTap: () => sayfaAc(context, sayfa.id),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: en,
        color: sayfa.tur.renk.acikTon,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -8,
              bottom: -14,
              child: _KagitResmi(sayfa.tur),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 15, 34, 0),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sayfa.tur.ad}, ${gunYazisi(sayfa.acilma ?? sayfa.degisme)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, color: _yazi),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sayfa.gorunenAd,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: baslikYazi,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        height: 1.18,
                        color: _yazi,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Kartın köşesindeki hafif eğik kâğıt; üstünde türe göre küçük çizim.
class _KagitResmi extends StatelessWidget {
  const _KagitResmi(this.tur);
  final SayfaTuru tur;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: .12,
    child: Container(
      width: 106,
      height: 94,
      decoration: BoxDecoration(
        color: const Color(0xFFFCFCFC),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x2E000000), offset: Offset(6, 5)),
        ],
      ),
      child: CustomPaint(painter: _KagitBoyaci(tur)),
    ),
  );
}

class _KagitBoyaci extends CustomPainter {
  _KagitBoyaci(this.tur);
  final SayfaTuru tur;

  @override
  void paint(Canvas canvas, Size size) {
    final gri = Paint()
      ..color = const Color(0xFFB9BFC6)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final ince = Paint()
      ..color = const Color(0xFFDFE4EA)
      ..strokeWidth = 1.3;
    final kalem = Paint()
      ..color = const Color(0xFF161616)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    void simge(SimgeVeri v) {
      canvas
        ..save()
        ..translate(30, 18)
        ..scale(1.85)
        ..drawPath(svgYolu(v.cizgi), kalem..strokeWidth = 1.5)
        ..restore();
    }

    switch (tur) {
      case SayfaTuru.not || SayfaTuru.pdf:
        for (final (i, w) in const [62.0, 66.0, 58.0, 66.0, 34.0].indexed) {
          final y = 17 + i * 13.0;
          canvas.drawLine(Offset(14, y), Offset(14 + w, y), gri);
        }
      case SayfaTuru.cizim:
        for (var x = 22.0; x < size.width; x += 29) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), ince);
        }
        for (var y = 20.0; y < size.height; y += 29) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), ince);
        }
        canvas
          ..drawPath(
            Path()
              ..moveTo(31, 46)
              ..lineTo(31, 22)
              ..lineTo(62, 22)
              ..lineTo(62, 28)
              ..lineTo(56, 31)
              ..lineTo(67, 36)
              ..lineTo(56, 41)
              ..lineTo(67, 46)
              ..lineTo(62, 49)
              ..lineTo(62, 62)
              ..lineTo(31, 62)
              ..lineTo(31, 56)
              ..moveTo(62, 55)
              ..lineTo(73, 55),
            kalem,
          )
          ..drawCircle(const Offset(31, 51), 5, kalem);
      case SayfaTuru.ses:
        for (final (i, h) in const [8, 20, 34, 16, 28, 40, 22, 12].indexed) {
          final x = 20 + i * 9.0;
          canvas.drawLine(Offset(x, 42 - h / 2), Offset(x, 42 + h / 2), gri);
        }
      case SayfaTuru.resim:
        simge(S.resim);
    }
  }

  @override
  bool shouldRepaint(_KagitBoyaci e) => e.tur != tur;
}
