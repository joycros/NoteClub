import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../ortak/simgeler.dart';
import 'cizim_boyaci.dart';
import 'kalem_hissi.dart';
import 'kalem_izi.dart';
import 'kursun_dokusu.dart';
import 'ogeler.dart';

/// Kalem kutusundaki gerçekçi kalemler. 50x130'luk alanda çizilir.
class KalemResmi extends StatelessWidget {
  const KalemResmi(
    this.tur, {
    super.key,
    required this.renk,
    required this.secili,
  });

  final CizgiTuru tur;
  final Color renk;
  final bool secili;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: secili ? 1 : 0),
    duration: const Duration(milliseconds: 280),
    curve: const Cubic(.2, 1.3, .4, 1),
    builder: (_, s, _) =>
        // Altı kalem dar kutuya sığsın diye resim yerinden biraz taşabilir.
        SizedBox(
          width: 34,
          height: 98,
          child: OverflowBox(
            minWidth: 50,
            maxWidth: 50,
            child: CustomPaint(
              size: const Size(50, 98),
              painter: _Boyaci(tur, renk, s),
            ),
          ),
        ),
  );
}

const _metal = LinearGradient(
  colors: [
    Color(0xFF6D6D70),
    Color(0xFFB4B4B7),
    Color(0xFF98989B),
    Color(0xFF5C5C5F),
  ],
  stops: [0, .35, .6, 1],
);
const _golge = LinearGradient(
  colors: [
    Color(0x38000000),
    Color(0x29FFFFFF),
    Color(0x00000000),
    Color(0x57000000),
  ],
  stops: [0, .28, .6, 1],
);
const _kil = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF161617), Color(0xFF2B2B2D), Color(0xFF8B8B8E)],
  stops: [0, .45, 1],
);

/// Paneldeki örnek çizgi: kâğıtta parmakla çizilmiş gibi, kalemin kendi iziyle.
void ornekCiz(
  Canvas t,
  Path yol,
  CizgiTuru tur,
  Color renk,
  double kalinlik, {
  double hiz = .5,
}) {
  if (tur.fosforlu) {
    t.drawPath(
      yol,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = kalinlik,
    );
    return;
  }
  final his = KalemHissi()..basla(null);
  var n = <double>[];
  for (final m in yol.computeMetrics()) {
    final adet = (m.length / 1.5).ceil();
    for (var i = 0; i <= adet; i++) {
      final o = m.getTangentForOffset(m.length * i / adet)!.position;
      if (n.isNotEmpty) {
        final once = Offset(n[n.length - 3], n[n.length - 2]);
        final adim = (o - once).distance;
        if (adim < .01) continue;
        his.ilerle(tur, adim: adim, ms: adim / hiz, inis: o.dy - once.dy);
      }
      n.addAll([o.dx, o.dy, his.basinc]);
    }
  }
  n = uclariIncelt(n, tur, kalinlik);
  final c = Cizgi(
    tur: tur,
    renk: 0,
    kalinlik: kalinlik,
    noktalar: Float32List.fromList(n),
    gercek: gercekKalemler.contains(tur),
  );
  if (!c.gercek) {
    t.drawPath(c.cizim.yol, Paint()..color = renk);
    return;
  }
  izCiz(
    t,
    c,
    renk,
    tur == CizgiTuru.kursun ? KursunDokusu.al(renk, _bosver) : null,
  );
}

void _bosver() {}

class _Boyaci extends CustomPainter {
  _Boyaci(this.tur, this.renk, this.secili)
    : super(repaint: KursunDokusu.degisti);
  final CizgiTuru tur;
  final Color renk;
  final double secili;

  @override
  void paint(Canvas t, Size b) {
    void d(String y, Color c) => t.drawPath(svgYolu(y), Paint()..color = c);
    void g(String y, Gradient gr) {
      final p = svgYolu(y);
      t.drawPath(p, Paint()..shader = gr.createShader(p.getBounds()));
    }

    // Düz renk ve üstüne yuvarlaklık veren gölge.
    void go(String y, Color c) {
      d(y, c);
      g(y, _golge);
    }

    void c(String y, Color r, [double w = 1]) => t.drawPath(
      svgYolu(y),
      Paint()
        ..color = r
        ..style = PaintingStyle.stroke
        ..strokeWidth = w,
    );

    t
      ..clipRect(const Rect.fromLTRB(-20, -60, 70, 98))
      ..translate(0, 32 - 12 * secili);
    if (secili > .05) {
      ornekCiz(
        t,
        svgYolu('M27 -3c7-9 21-11 21-5 0 5-8 5-6 9 1 3 6 2 10 0'),
        tur,
        renk.withValues(alpha: secili.clamp(0, 1)),
        switch (tur) {
          CizgiTuru.dolma => 3,
          CizgiTuru.tukenmez => 4,
          CizgiTuru.kursun => 3.5,
          CizgiTuru.firca => 5.5,
          CizgiTuru.kaligrafi => 5,
          _ => 6,
        },
      );
    }
    switch (tur) {
      case CizgiTuru.dolma:
        g(
          'M25 0c2 14 9 18 9 28 0 6-3 9-4 14H20c-1-5-4-8-4-14C16 18 23 14 25 0z',
          _metal,
        );
        c('M25 5v15', const Color(0xFF4E4E51));
        t.drawCircle(
          const Offset(25, 22),
          1.9,
          Paint()..color = const Color(0xFF3B3B3E),
        );
        d('M19 41h12v4H19z', const Color(0xFF3B3B3E));
        go('M17 47q0-3 3-3h10q3 0 3 3l.5 12h-17z', const Color(0xFFDEDEE0));
        go('M16.500 59h17v71h-17z', renk);
      case CizgiTuru.kaligrafi:
        g(
          'M18.500 3L31.500 0l2.500 19c.5 7-2.500 12-4 17H20c-1.500-5-4-10-4-17z',
          _metal,
        );
        c('M25 2v17', const Color(0xFF4E4E51));
        c('M21 14v12M29 13v13', const Color(0x55333336));
        d('M19 35.500h12v4H19z', const Color(0xFF3B3B3E));
        go('M17 42q0-3 3-3h10q3 0 3 3l.5 13h-17z', const Color(0xFFDEDEE0));
        go('M16.500 55h17v75h-17z', renk);
      case CizgiTuru.kursun:
        go('M25 0l3.500 11h-7z', renk);
        const ucu =
            'M21.500 11h7L35 35l-3.300-2.500L28.300 35 25 32.500 21.700 35l-3.400-2.500L15 35z';
        go(ucu, const Color(0xFFE8C795));
        go(
          'M15 34.700l3.300-2.200 3.400 2.200 3.300-2.200 3.300 2.200 3.400-2.200 3.300 2.200V130H15z',
          const Color(0xFF77777A),
        );
        go('M15 44h20v13H15z', renk);
        c('M21.700 35v95M28.300 35v95', const Color(0x21000000));
      case CizgiTuru.keceli:
        go('M20 6q0-4 5-5 5 1 5 5v9H20z', renk);
        go('M18.500 15h13v8h-13z', const Color(0xFFC4C4C7));
        g('M18.500 23h13l3.500 15H15z', _metal);
        go('M14.500 40q0-2 2-2h17q2 0 2 2v90h-21z', const Color(0xFFE4E4E6));
        go('M14.500 50h21v13h-21z', renk);
      case CizgiTuru.firca:
        g(
          'M25 0c4 8 8 15 7.500 24-.2 6-2.500 9-2.500 13H20c0-4-2.300-7-2.500-13C17 15 21 8 25 0z',
          _kil,
        );
        d(
          'M25 0c2.500 5 5 9.500 6.300 14.500Q25 19 18.700 14.500C20 9.500 22.500 5 25 0z',
          renk,
        );
        go('M20 37h10l3 17H17z', const Color(0xFF1C1C1E));
        go('M17 54h16l2 76H15z', const Color(0xFF7B7B7E));
      case CizgiTuru.fosforUclu || CizgiTuru.fosforYuvarlak:
        go(
          tur == CizgiTuru.fosforUclu
              ? 'M20 5l10-5v15H20z'
              : 'M19 8q0-6 6-6t6 6v8H19z',
          renk,
        );
        g('M18 15h14l3.500 22h-21z', _metal);
        go('M14.500 37h21v93h-21z', const Color(0xFF77777A));
        go('M14.500 45h21v20h-21z', renk);
      case _:
        d('M24 1.500a1 1 0 012 0l1.500 8h-5z', renk);
        d('M22 9h6l1 5h-8z', const Color(0xFFD0D0D3));
        g('M21 13h8l4.500 21v9h-17v-9z', _metal);
        go('M16 45q0-2 2-2h14q2 0 2 2v85H16z', renk);
    }
  }

  @override
  bool shouldRepaint(_Boyaci e) =>
      e.tur != tur || e.renk != renk || e.secili != secili;
}
