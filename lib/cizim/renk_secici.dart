import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';

const renkCarki = SweepGradient(
  colors: [
    Color(0xFFFF5C5C),
    Color(0xFFFFD84D),
    Color(0xFF5FD68A),
    Color(0xFF5AC8F5),
    Color(0xFF6D6DFF),
    Color(0xFFE36DF0),
    Color(0xFFFF5C5C),
  ],
);

/// Serbest renk seçme penceresi. Seçilen rengi ARGB sayı olarak döndürür.
Future<int?> renkSec(
  BuildContext context,
  Color ilk, {
  List<int> sonlar = const [],
}) => altPencere<int>(
  context,
  icerik: (_) => _RenkSecici(ilk: ilk, sonlar: sonlar),
);

class _RenkSecici extends StatefulWidget {
  const _RenkSecici({required this.ilk, required this.sonlar});
  final Color ilk;
  final List<int> sonlar;

  @override
  State<_RenkSecici> createState() => _RenkSeciciState();
}

class _RenkSeciciState extends State<_RenkSecici> {
  late HSVColor _c = HSVColor.fromColor(widget.ilk);

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi(
            'Renk'.tr,
            sag: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _c.toColor(),
                border: Border.all(color: r.camKenar),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 190,
            child: _Alan(
              etiket: 'Doygunluk ve parlaklık'.tr,
              boyaci: _TonBoyaci(_c),
              degisti: (o) => setState(
                () => _c = _c.withSaturation(o.dx).withValue(1 - o.dy),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 34,
            child: _Alan(
              etiket: 'Renk tonu'.tr,
              boyaci: _SeritBoyaci(_c.hue),
              degisti: (o) =>
                  setState(() => _c = _c.withHue((o.dx * 360).clamp(0, 359.9))),
            ),
          ),
          if (widget.sonlar.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Son renkler'.tr,
              style: TextStyle(fontSize: 13.5, color: r.ikincil),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final (i, s) in widget.sonlar.indexed)
                  Dokun(
                    etiket: 'Son renk {0}'.trp([i + 1]),
                    onTap: () => Navigator.pop(context, s),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        0,
                        8,
                        12,
                        8,
                      ),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(s),
                          border: Border.all(color: r.camKenar),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          AnaDugme(
            'Tamam'.tr,
            onTap: () => Navigator.pop(context, _c.toColor().toARGB32()),
          ),
        ],
      ),
    );
  }
}

class _Alan extends StatelessWidget {
  const _Alan({
    required this.etiket,
    required this.boyaci,
    required this.degisti,
  });
  final String etiket;
  final CustomPainter boyaci;

  /// 0–1 arası yer.
  final ValueChanged<Offset> degisti;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, k) {
      void yaz(Offset p) => degisti(
        Offset(
          (p.dx / k.maxWidth).clamp(0, 1),
          (p.dy / k.maxHeight).clamp(0, 1),
        ),
      );
      return Semantics(
        label: etiket,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => yaz(d.localPosition),
          onPanUpdate: (d) => yaz(d.localPosition),
          child: CustomPaint(size: Size.infinite, painter: boyaci),
        ),
      );
    },
  );
}

void _isaret(Canvas t, Offset o) => t
  ..drawCircle(
    o,
    11,
    Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5,
  )
  ..drawCircle(
    o,
    11,
    Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

class _TonBoyaci extends CustomPainter {
  _TonBoyaci(this.c);
  final HSVColor c;

  @override
  void paint(Canvas t, Size b) {
    final r = Offset.zero & b;
    final k = RRect.fromRectAndRadius(r, const Radius.circular(18));
    t
      ..drawRRect(
        k,
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFFFFFFF),
              HSVColor.fromAHSV(1, c.hue, 1, 1).toColor(),
            ],
          ).createShader(r),
      )
      ..drawRRect(
        k,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0xFF000000)],
          ).createShader(r),
      );
    _isaret(
      t,
      Offset(
        (c.saturation * b.width).clamp(12, b.width - 12),
        ((1 - c.value) * b.height).clamp(12, b.height - 12),
      ),
    );
  }

  @override
  bool shouldRepaint(_TonBoyaci e) => e.c != c;
}

class _SeritBoyaci extends CustomPainter {
  _SeritBoyaci(this.ton);
  final double ton;

  @override
  void paint(Canvas t, Size b) {
    final r = Rect.fromLTWH(0, b.height / 2 - 8, b.width, 16);
    t.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(8)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            for (var i = 0; i <= 6; i++)
              HSVColor.fromAHSV(1, i * 60 % 360, 1, 1).toColor(),
          ],
        ).createShader(r),
    );
    _isaret(
      t,
      Offset((ton / 360 * b.width).clamp(12, b.width - 12), b.height / 2),
    );
  }

  @override
  bool shouldRepaint(_SeritBoyaci e) => e.ton != ton;
}
