import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import 'gorunum.dart';

/// Sağdaki sayfa numaralı tutamak. Sayfa kayınca görünür, bir süre
/// dokunulmayınca gizlenir. Çekince sayfalar hızla geçer.
class SayfaTutamagi extends StatefulWidget {
  const SayfaTutamagi({
    super.key,
    required this.gorunum,
    required this.sayfa,
    this.ust = 0,
    this.alt = 0,
    this.tutuldu,
  });

  final Gorunum gorunum;

  /// Sayfa sayısı.
  final int sayfa;

  /// Tutamağın üstte ve altta uzak duracağı yer.
  final double ust;
  final double alt;
  final VoidCallback? tutuldu;

  static const en = 72.0;
  static const boy = 44.0;
  static const _pay = 14.0;
  static const bekleme = Duration(milliseconds: 1600);

  @override
  State<SayfaTutamagi> createState() => _SayfaTutamagiState();
}

class _SayfaTutamagiState extends State<SayfaTutamagi> {
  Timer? _saat;
  bool _acik = false;
  bool _tutulu = false;
  double _tutulanYer = 0;
  double _sonY = 0;

  Gorunum get g => widget.gorunum;

  @override
  void initState() {
    super.initState();
    _sonY = g.kayma.dy;
    g.addListener(_kaydi);
  }

  @override
  void dispose() {
    g.removeListener(_kaydi);
    _saat?.cancel();
    super.dispose();
  }

  void _kaydi() {
    final oynadi = g.kayma.dy != _sonY;
    _sonY = g.kayma.dy;
    if (!mounted) return;
    if (oynadi) {
      _goster();
    } else if (_acik) {
      setState(() {});
    }
  }

  void _goster() {
    _saat?.cancel();
    if (!_tutulu) {
      _saat = Timer(SayfaTutamagi.bekleme, () {
        if (mounted) setState(() => _acik = false);
      });
    }
    setState(() => _acik = true);
  }

  double get _ust => widget.ust + SayfaTutamagi._pay;
  double get _yol =>
      g.alan.height -
      _ust -
      widget.alt -
      SayfaTutamagi._pay -
      SayfaTutamagi.boy;

  void _tut(DragStartDetails d) {
    widget.tutuldu?.call();
    _tutulu = true;
    _tutulanYer = d.localPosition.dy;
    _goster();
  }

  void _cek(DragUpdateDetails d) {
    final k = context.findRenderObject()! as RenderBox;
    final y = k.globalToLocal(d.globalPosition).dy;
    if (_yol <= 0) return;
    final once = g.ortadaki;
    g.oranaGit((y - _tutulanYer - _ust) / _yol);
    if (g.ortadaki != once) HapticFeedback.selectionClick();
  }

  void _birak() {
    _tutulu = false;
    _goster();
  }

  @override
  Widget build(BuildContext context) {
    final n = g.ortadaki + 1;
    if (g.enCokKayma <= 0) return const SizedBox.shrink();
    return Stack(
      children: [
        Positioned(
          right: 14,
          top: _ust + _yol.clamp(0, double.infinity) * g.oran,
          child: IgnorePointer(
            ignoring: !_acik,
            child: AnimatedOpacity(
              opacity: _acik ? 1 : 0,
              duration: Duration(milliseconds: _acik ? 120 : 260),
              child: Semantics(
                slider: true,
                label: 'Sayfalar'.tr,
                value: '$n',
                increasedValue: '${(n + 1).clamp(1, widget.sayfa)}',
                decreasedValue: '${(n - 1).clamp(1, widget.sayfa)}',
                onIncrease: () => g.sayfayaGit(n),
                onDecrease: () => g.sayfayaGit(n - 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: _tut,
                  onVerticalDragUpdate: _cek,
                  onVerticalDragEnd: (_) => _birak(),
                  onVerticalDragCancel: _birak,
                  // Sağ üstteki sayfa sayısıyla aynı görünür.
                  child: Container(
                    width: SayfaTutamagi.en,
                    height: SayfaTutamagi.boy,
                    padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
                    decoration: BoxDecoration(
                      color: const Color(0xCC3A3A3C),
                      borderRadius: BorderRadius.circular(
                        SayfaTutamagi.boy / 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$n',
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        const CustomPaint(
                          size: Size(12, 22),
                          painter: _Oklar(Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Oklar extends CustomPainter {
  const _Oklar(this.renk);
  final Color renk;

  @override
  void paint(Canvas t, Size b) {
    final x = b.width / 2, y = b.height / 2;
    final p = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    t
      ..drawPath(
        Path()
          ..moveTo(x - 5, y - 5)
          ..lineTo(x, y - 10)
          ..lineTo(x + 5, y - 5),
        p,
      )
      ..drawPath(
        Path()
          ..moveTo(x - 5, y + 5)
          ..lineTo(x, y + 10)
          ..lineTo(x + 5, y + 5),
        p,
      );
  }

  @override
  bool shouldRepaint(_Oklar e) => e.renk != renk;
}
