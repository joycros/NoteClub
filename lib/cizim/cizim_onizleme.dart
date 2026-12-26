import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../veri/depo.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'kagit.dart';

/// Çizimin kitaplık kutusundaki küçük resmi: ilk dolu kâğıdın üst kısmı.
class CizimOnizleme extends StatefulWidget {
  const CizimOnizleme({super.key, required this.cizimId, required this.yoksa});

  final String cizimId;

  /// Boş ya da okunamayan çizimin yerinde görünen.
  final Widget yoksa;

  @override
  State<CizimOnizleme> createState() => _CizimOnizlemeState();
}

/// Çizimi resme çevirir; boşsa sonuç da boştur. Sahibi resmi bırakmalıdır.
Future<ui.Image?> cizimResmi(Depo depo, String cizimId, double en) async {
  final k = await depo.cizimOku(cizimId);
  if (k == null) return null;
  final b = CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit());
  // PDF'in kendisi görünür, üstüne ilk yazılan sayfa değil.
  final s = b.sayfalar.first.arka == null
      ? b.sayfalar.where((s) => !s.bos).firstOrNull
      : null;
  final sayfa = s ?? b.sayfalar.first;
  if (s == null && sayfa.arka == null && sayfa.kagit.desen == KagitDeseni.duz) {
    return null;
  }
  final resimler = ResimBellegi(depo.dosyalar);
  try {
    var ust = 0.0;
    var alt = math.min(sayfa.boyut.width * 1.1, sayfa.boyut.height);
    if (s != null) {
      final dolu = s.ogeler
          .map((o) => o.sinir)
          .reduce((a, b) => a.expandToInclude(b));
      final yer = dolu.top.clamp(0.0, sayfa.boyut.height - 40);
      ust = yer > alt * .7 ? math.min(yer - 30, sayfa.boyut.height - alt) : 0;
      alt += ust;
    }
    return await kagitResmi(
      sayfa,
      resimler,
      en: en.clamp(60, 1600),
      bolge: Rect.fromLTRB(0, ust, sayfa.boyut.width, alt),
    );
  } finally {
    resimler.dispose();
  }
}

class _CizimOnizlemeState extends State<CizimOnizleme> {
  ui.Image? _r;
  bool _bos = false;
  int? _sayac;
  double _en = 0;

  /// Haftalık ve günlük kâğıtta gün adları yazar; dil değişince yenilenir.
  Dil? _dil;
  int _is = 0;

  @override
  void didUpdateWidget(CizimOnizleme eski) {
    super.didUpdateWidget(eski);
    if (eski.cizimId != widget.cizimId) _sayac = null;
  }

  @override
  void dispose() {
    _is++;
    _r?.dispose();
    super.dispose();
  }

  Future<void> _hazirla(Depo depo, double en, double oran) async {
    final is_ = ++_is;
    ui.Image? r;
    try {
      r = await cizimResmi(depo, widget.cizimId, en * oran);
    } on Object catch (e) {
      debugPrint('Çizim önizlemesi hazırlanamadı: $e');
    }
    if (is_ != _is || !mounted) {
      r?.dispose();
      return;
    }
    setState(() {
      _r?.dispose();
      _r = r;
      _bos = r == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final depo = context.depo, sayac = depo.cizimSayaci(widget.cizimId);
    final oran = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, k) {
        if (sayac != _sayac ||
            _dil != Dil.simdi ||
            (k.maxWidth - _en).abs() > 40) {
          _dil = Dil.simdi;
          _sayac = sayac;
          _en = k.maxWidth;
          _hazirla(depo, _en, oran);
        }
        final r = _r;
        if (r == null) return _bos ? widget.yoksa : const SizedBox();
        return RawImage(
          image: r,
          width: k.maxWidth,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
        );
      },
    );
  }
}
