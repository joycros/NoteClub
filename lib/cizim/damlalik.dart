import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../dil/dil.dart';
import '../ortak/renkler.dart';
import 'murekkep.dart';

/// Kâğıttan renk alma: parmağın altındaki renk büyüteçte görünür, parmak
/// kalkınca alınır.
class Damlalik extends StatefulWidget {
  const Damlalik({
    super.key,
    required this.kagit,
    required this.kagitRengi,
    required this.al,
    required this.vazgec,
  });

  /// Rengi alınacak çizimin [RepaintBoundary] anahtarı.
  final GlobalKey kagit;

  /// Noktanın durduğu kâğıdın rengi; uygulama renkleri ona göre tanınır.
  final KagitRengi Function(Offset) kagitRengi;
  final ValueChanged<int> al;
  final VoidCallback vazgec;

  @override
  State<Damlalik> createState() => _DamlalikState();
}

class _DamlalikState extends State<Damlalik> {
  ByteData? _b;
  int _en = 0, _boy = 0;
  Offset? _yer;
  bool _kalkti = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _cek());
  }

  Future<void> _cek() async {
    if (!mounted) return;
    final s =
        widget.kagit.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (s == null) return widget.vazgec();
    final ui.Image r;
    final ByteData? b;
    try {
      r = await s.toImage();
      b = await r.toByteData();
    } on Object catch (e) {
      debugPrint('Renk alınamadı: $e');
      if (mounted) widget.vazgec();
      return;
    }
    if (mounted && b != null) {
      setState(() {
        _b = b;
        _en = r.width;
        _boy = r.height;
      });
      if (_kalkti) _bitir();
    }
    r.dispose();
  }

  Color? _renk() {
    final b = _b, p = _yer;
    if (b == null || p == null || _en == 0 || _boy == 0) return null;
    final x = p.dx.round().clamp(0, _en - 1);
    final y = p.dy.round().clamp(0, _boy - 1);
    final i = (y * _en + x) * 4;
    return Color.fromARGB(
      255,
      b.getUint8(i),
      b.getUint8(i + 1),
      b.getUint8(i + 2),
    );
  }

  void _oyna(Offset p) => setState(() => _yer = p);

  void _bitir() {
    final c = _renk(), p = _yer;
    if (p == null) return;
    // Resim daha hazır değilse hazır olunca alınır.
    if (c == null) {
      _kalkti = true;
      return;
    }
    widget.al(taninanRenk(c, widget.kagitRengi(p)));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, c = _renk(), p = _yer;
    return Semantics(
      label: 'Renk almak için kâğıda dokun'.tr,
      child: LayoutBuilder(
        builder: (_, k) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _oyna(d.localPosition),
          onPanUpdate: (d) => _oyna(d.localPosition),
          onPanEnd: (_) => _bitir(),
          onPanCancel: _bitir,
          child: Stack(
            children: [
              const SizedBox.expand(),
              if (p != null) ...[
                Positioned(
                  left: p.dx - 6,
                  top: p.dy - 6,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x99000000), blurRadius: 3),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: (p.dx - 34).clamp(4, k.maxWidth - 72),
                  // Üstte yer yoksa parmağın altında durur.
                  top: p.dy > 110 ? p.dy - 104 : p.dy + 40,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c ?? r.panel,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [BoxShadow(color: r.golge, blurRadius: 14)],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Alınan renk uygulama renklerinden biriyse o seçilir; böylece kâğıt rengi
/// değişince tonu da değişir.
int taninanRenk(Color c, KagitRengi k) {
  for (var i = 0; i < Murekkep.adlar.length; i++) {
    final o = Murekkep.kagitta(i, k);
    if (((o.r - c.r).abs() + (o.g - c.g).abs() + (o.b - c.b).abs()) < .012) {
      return i;
    }
  }
  return c.toARGB32();
}
