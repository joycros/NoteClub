import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';

const calSimgesi = SimgeVeri('M8.500 6.200v11.600l9-5.800z');
const durSimgesi = SimgeVeri('M9 6.500v11M15 6.500v11', kalinlik: 2.6);
const bitirSimgesi = SimgeVeri(
  '',
  dolu:
      'M9 7.500h6a1.500 1.500 0 011.500 1.500v6a1.500 1.500 0 01-1.500 1.500H9A1.500 1.500 0 017.500 15V9A1.500 1.500 0 019 7.500z',
);
const bayrakSimgesi = SimgeVeri('M7 20V5h9.500l-2 3.300 2 3.200H7');

/// Sesin neresinde olunduğunu gösteren, sürüklenen çizgi; işaretler sarı
/// noktadır.
class SesCizgisi extends StatefulWidget {
  const SesCizgisi({
    super.key,
    required this.yer,
    required this.sure,
    required this.git,
    this.isaretler = const [],
  });
  final Duration yer;
  final Duration sure;
  final ValueChanged<Duration> git;
  final List<Duration> isaretler;

  @override
  State<SesCizgisi> createState() => _SesCizgisiState();
}

class _SesCizgisiState extends State<SesCizgisi> {
  double? _tutulan;

  double get _toplam => math.max(1, widget.sure.inMilliseconds).toDouble();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final oran =
        _tutulan ?? (widget.yer.inMilliseconds / _toplam).clamp(0.0, 1.0);
    Duration an(double o) => Duration(milliseconds: (o * _toplam).round());
    void kay(int sn) => widget.git(widget.yer + Duration(seconds: sn));
    return Semantics(
      slider: true,
      label: 'Sesin yeri'.tr,
      value: sureYazisi(an(oran)),
      increasedValue: sureYazisi(an(oran) + const Duration(seconds: 10)),
      decreasedValue: sureYazisi(
        an(oran) > const Duration(seconds: 10)
            ? an(oran) - const Duration(seconds: 10)
            : Duration.zero,
      ),
      onIncrease: () => kay(10),
      onDecrease: () => kay(-10),
      child: LayoutBuilder(
        builder: (context, k) {
          double o(Offset p) => (p.dx / k.maxWidth).clamp(0, 1);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (e) => widget.git(an(o(e.localPosition))),
            onHorizontalDragStart: (e) =>
                setState(() => _tutulan = o(e.localPosition)),
            onHorizontalDragUpdate: (e) =>
                setState(() => _tutulan = o(e.localPosition)),
            onHorizontalDragEnd: (_) {
              widget.git(an(_tutulan!));
              setState(() => _tutulan = null);
            },
            onHorizontalDragCancel: () => setState(() => _tutulan = null),
            child: SizedBox(
              height: 30,
              width: double.infinity,
              child: CustomPaint(
                painter: _CizgiBoyaci(r, oran, [
                  for (final i in widget.isaretler)
                    (i.inMilliseconds / _toplam).clamp(0.0, 1.0),
                ], tutulu: _tutulan != null),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CizgiBoyaci extends CustomPainter {
  _CizgiBoyaci(this.r, this.oran, this.isaretler, {required this.tutulu});
  final Renkler r;
  final double oran;
  final List<double> isaretler;
  final bool tutulu;

  @override
  void paint(Canvas c, Size b) {
    final y = b.height / 2;
    final p = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = r.vurgu.withValues(alpha: r.koyu ? .28 : .18);
    c.drawLine(Offset(2, y), Offset(b.width - 2, y), p);
    final x = 2 + (b.width - 4) * oran;
    if (oran > 0) c.drawLine(Offset(2, y), Offset(x, y), p..color = r.vurgu);
    for (final i in isaretler) {
      c.drawCircle(
        Offset(2 + (b.width - 4) * i, y),
        6,
        Paint()..color = VurguRenk.sari.acikTon,
      );
    }
    if (oran > 0 || tutulu) {
      c.drawCircle(Offset(x, y), tutulu ? 9 : 7, Paint()..color = r.vurgu);
    }
  }

  @override
  bool shouldRepaint(_CizgiBoyaci e) => true;
}

/// Kayıt sürerken son saniyelerin ses dalgası.
class SesDalgasi extends StatelessWidget {
  const SesDalgasi(this.dalga, {super.key, this.renk});
  final List<double> dalga;
  final Color? renk;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, 34),
      painter: _DalgaBoyaci(
        [...dalga],
        renk ?? context.renk.ton(VurguRenk.mercan),
        context.renk.silik.withValues(alpha: .5),
      ),
    ),
  );
}

class _DalgaBoyaci extends CustomPainter {
  _DalgaBoyaci(this.l, this.renk, this.bos);
  final List<double> l;
  final Color renk;
  final Color bos;

  @override
  void paint(Canvas c, Size b) {
    const adim = 5.0;
    final n = (b.width / adim).floor();
    final p = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final j = l.length - n + i;
      final v = j < 0 ? 0.0 : l[j];
      final h = math.max(2.6, v * b.height * .95);
      final x = i * adim + 2;
      c.drawLine(
        Offset(x, (b.height - h) / 2),
        Offset(x, (b.height + h) / 2),
        p..color = j < 0 ? bos : renk,
      );
    }
  }

  @override
  bool shouldRepaint(_DalgaBoyaci e) => true;
}

/// Büyük yuvarlak çal / durdur düğmesi.
class CalDugmesi extends StatelessWidget {
  const CalDugmesi({
    super.key,
    required this.caliyor,
    required this.onTap,
    this.boyut = 56,
  });
  final bool caliyor;
  final VoidCallback? onTap;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      etiket: caliyor ? 'Durdur'.tr : 'Dinle'.tr,
      onTap: onTap,
      child: Container(
        width: boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: r.vurgu),
        child: Simge(
          caliyor ? durSimgesi : calSimgesi,
          boyut: boyut * .46,
          kalinlik: 2.2,
          renk: r.vurguUstu,
        ),
      ),
    );
  }
}

/// "5:12" yazan sarı işaret düğmesi.
class IsaretCipi extends StatelessWidget {
  const IsaretCipi(
    this.metin, {
    super.key,
    required this.onTap,
    this.onBasili,
    this.etiket,
    this.sade = false,
  });
  final String metin;
  final String? etiket;
  final VoidCallback onTap;
  final VoidCallback? onBasili;

  /// Henüz işaret olmayan "İşaretle" düğmesi.
  final bool sade;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final c = sade
        ? r.yazi
        : r.koyu
        ? const Color(0xFFFFD27A)
        : const Color(0xFF8A5A00);
    return Dokun(
      etiket: etiket ?? 'İşaret {0}'.trp([metin]),
      onTap: onTap,
      onLongPress: onBasili,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: sade
              ? r.cip
              : r.koyu
              ? const Color(0xFF4A3C1B)
              : const Color(0xFFFFF0CC),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Simge(bayrakSimgesi, boyut: 17, renk: c),
            const SizedBox(width: 7),
            Text(
              metin,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
