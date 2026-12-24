import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../veri/depo.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'kagit.dart';

/// Çizimin küçük resmi. Kitaplık kutusunda ilk kâğıdın üstü, notta ilk dolu
/// kâğıdın çizili kısmı görünür.
class CizimOnizleme extends StatefulWidget {
  const CizimOnizleme({
    super.key,
    required this.cizimId,
    required this.yoksa,
    this.kutu = false,
  });

  final String cizimId;
  final bool kutu;

  /// Boş ya da okunamayan çizimin yerinde görünen.
  final Widget yoksa;

  @override
  State<CizimOnizleme> createState() => _CizimOnizlemeState();
}

typedef CizimResmi = ({ui.Image resim, int sayfa});

/// Çizimi resme çevirir; boşsa sonuç da boştur. Sahibi resmi bırakmalıdır.
Future<CizimResmi?> cizimResmi(
  Depo depo,
  String cizimId,
  double en, {
  bool kutu = false,
}) async {
  final k = await depo.cizimOku(cizimId);
  if (k == null) return null;
  final b = CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit());
  // PDF'in kendisi görünür, üstüne ilk yazılan sayfa değil.
  final s = b.sayfalar.first.arka == null
      ? b.sayfalar.where((s) => !s.bos).firstOrNull
      : null;
  if (s == null && !kutu) return null;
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
      if (kutu) {
        ust = yer > alt * .7 ? math.min(yer - 30, sayfa.boyut.height - alt) : 0;
        alt += ust;
      } else {
        ust = yer < 60 ? 0 : yer - 24;
        alt = (dolu.bottom + 24).clamp(ust + 130, sayfa.boyut.height);
        ust = math.max(0, math.min(ust, alt - 130));
      }
    }
    return (
      resim: await kagitResmi(
        sayfa,
        resimler,
        en: en.clamp(60, 1600),
        bolge: Rect.fromLTRB(0, ust, sayfa.boyut.width, alt),
      ),
      sayfa: b.sayfalar.length,
    );
  } finally {
    resimler.dispose();
  }
}

class _CizimOnizlemeState extends State<CizimOnizleme> {
  CizimResmi? _r;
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
    _r?.resim.dispose();
    super.dispose();
  }

  Future<void> _hazirla(Depo depo, double en, double oran) async {
    final is_ = ++_is;
    CizimResmi? r;
    try {
      r = await cizimResmi(depo, widget.cizimId, en * oran, kutu: widget.kutu);
    } on Object catch (e) {
      debugPrint('Çizim önizlemesi hazırlanamadı: $e');
    }
    if (is_ != _is || !mounted) {
      r?.resim.dispose();
      return;
    }
    setState(() {
      _r?.resim.dispose();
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
        if (r == null) {
          return _bos
              ? widget.yoksa
              : SizedBox(height: widget.kutu ? null : 160);
        }
        final w = RawImage(
          image: r.resim,
          width: k.maxWidth,
          fit: widget.kutu ? BoxFit.cover : BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
        );
        if (widget.kutu || r.sayfa < 2) return w;
        return Stack(
          children: [
            w,
            PositionedDirectional(
              end: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xB3222224),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '{0} sayfa'.trp([r.sayfa]),
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
