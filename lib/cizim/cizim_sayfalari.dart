import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/renkler.dart';
import '../veri/depo.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'cizim_paylas.dart';
import 'kagit.dart';

/// Notun içindeki çizimin bir bakışta görünen hali: kâğıdın tamamı, birden çok
/// kâğıt varsa yana kaydırınca diğerleri, altında noktalar.
class CizimSayfalari extends StatefulWidget {
  const CizimSayfalari({
    super.key,
    required this.cizimId,
    required this.bosYazisi,
    this.ad = '',
    this.onTap,
    this.onMenu,
  });

  final String cizimId;

  /// Hiç çizilmemiş kâğıdın ortasında ve kaydı bulunamayan çizimin yerinde.
  final Widget bosYazisi;

  /// Ekran okuyucunun, adın yanında söyleyeceği açıklama.
  final String ad;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;

  /// Çizimde en son bakılan kâğıt. Not kaydırılınca kutu ekrandan çıkıp
  /// yeniden kurulur; aynı kâğıtta ve aynı boyda gelsin diye burada durur.
  static int sonSayfa(String cizimId) => _bellek[cizimId]?.sayfa ?? 0;

  static final _bellek = <String, ({int sayfa, List<double> oranlar})>{};

  @visibleForTesting
  static void unut() => _bellek.clear();

  @override
  State<CizimSayfalari> createState() => _CizimSayfalariState();
}

/// Notta gösterilen kâğıtlar: sondaki boşlar gösterilmez.
Future<List<CizimSayfa>?> cizimKagitlari(Depo depo, String cizimId) async {
  final k = await depo.cizimOku(cizimId);
  return k == null
      ? null
      : paylasilacaklar(
          CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit()),
        );
}

double _boyOrani(CizimSayfa s) =>
    (s.boyut.height / s.boyut.width).clamp(.05, 40);

class _CizimSayfalariState extends State<CizimSayfalari> {
  late Depo _depo;
  PageController? _kaydirma;
  List<CizimSayfa>? _kagitlar;

  /// Kâğıtların boyunun enine oranı; çizim okunmadan önce de bilinir.
  late List<double> _oranlar;
  late int _sayfa;
  final _resimler = <int, ui.Image>{};

  /// Çizim değişmeden önce hazırlanmış resimler; yenisi gelene kadar görünür.
  final _eskiler = <int>{};
  bool _yok = false;
  int? _sayac;
  double _en = 0;
  double _px = 1;
  Dil? _dil;

  /// Yeni bir okuma başlayınca öncekinin sonucu kullanılmaz.
  int _is = 0;

  @override
  void initState() {
    super.initState();
    _hatirla();
  }

  void _hatirla() {
    final b = CizimSayfalari._bellek[widget.cizimId];
    _oranlar = b?.oranlar ?? [a4.height / a4.width];
    _sayfa = b?.sayfa ?? 0;
    _denetimYenile();
  }

  @override
  void didUpdateWidget(CizimSayfalari eski) {
    super.didUpdateWidget(eski);
    if (eski.cizimId == widget.cizimId) return;
    _sayac = null;
    _yok = false;
    _kagitlar = null;
    _birak(_resimler.keys.toList());
    _hatirla();
  }

  @override
  void dispose() {
    _is++;
    _kaydirma?.dispose();
    _birak(_resimler.keys.toList());
    super.dispose();
  }

  void _birak(Iterable<int> l) {
    for (final i in l) {
      _eskiler.remove(i);
      _resimler.remove(i)?.dispose();
    }
  }

  void _denetimYenile() {
    final eski = _kaydirma;
    _kaydirma = _oranlar.length > 1
        ? PageController(initialPage: _sayfa)
        : null;
    if (eski != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => eski.dispose());
    }
  }

  void _yaz() => CizimSayfalari._bellek[widget.cizimId] = (
    sayfa: _sayfa,
    oranlar: _oranlar,
  );

  Future<void> _oku() async {
    final is_ = ++_is;
    List<CizimSayfa>? l;
    try {
      l = await cizimKagitlari(_depo, widget.cizimId);
    } on Object catch (e) {
      debugPrint('Nottaki çizim okunamadı: $e');
    }
    if (is_ != _is || !mounted) return;
    if (l == null) {
      setState(() {
        _yok = true;
        _kagitlar = null;
        _birak(_resimler.keys.toList());
      });
      return;
    }
    final kagitlar = l;
    final oranlar = [for (final s in kagitlar) _boyOrani(s)];
    // İlk kez bakılıyorsa üstünde bir şey olan ilk kâğıt görünür.
    final ilk = CizimSayfalari._bellek.containsKey(widget.cizimId)
        ? _sayfa
        : math.max(0, l.indexWhere((s) => !s.bos || s.arka != null));
    setState(() {
      final adet = _oranlar.length;
      _yok = false;
      _kagitlar = kagitlar;
      _oranlar = oranlar;
      final yeni = ilk.clamp(0, kagitlar.length - 1);
      if (yeni != _sayfa || adet != kagitlar.length) {
        _sayfa = yeni;
        _denetimYenile();
      }
      _yaz();
      _eskiler.addAll(_resimler.keys);
    });
    await _resimle(is_);
  }

  /// Görünen kâğıdı, sonra iki yanındakileri hazırlar; uzaktakileri bırakır.
  Future<void> _resimle(int is_) async {
    final l = _kagitlar;
    if (l == null) return;
    for (final i in [_sayfa, _sayfa + 1, _sayfa - 1]) {
      if (i < 0 || i >= l.length) continue;
      if (_resimler.containsKey(i) && !_eskiler.contains(i)) continue;
      final bellek = ResimBellegi(_depo.dosyalar);
      ui.Image? r;
      try {
        // Çok uzun kâğıdın resmi ekran kartının sınırını aşmasın.
        final en = math.min(_en * _px, math.min(1600.0, 8000 / _oranlar[i]));
        r = await kagitResmi(l[i], bellek, en: math.max(60, en));
      } on Object catch (e) {
        debugPrint('Nottaki çizim hazırlanamadı: $e');
      } finally {
        bellek.dispose();
      }
      if (is_ != _is || !mounted) {
        r?.dispose();
        return;
      }
      if (r == null) continue;
      final hazir = r;
      setState(() {
        _eskiler.remove(i);
        _resimler[i]?.dispose();
        _resimler[i] = hazir;
      });
    }
    if (is_ != _is || !mounted) return;
    setState(() {
      _birak(
        _resimler.keys
            .where((i) => _eskiler.contains(i) || (i - _sayfa).abs() > 2)
            .toList(),
      );
    });
  }

  void _degisti(int i) {
    setState(() => _sayfa = i);
    _yaz();
    unawaited(_resimle(_is));
  }

  void _git(int fark) => _kaydirma?.animateToPage(
    (_sayfa + fark).clamp(0, _oranlar.length - 1),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
  );

  /// Kâğıtların boyu farklıysa kutu, kaydırdıkça sıradakinin boyunu alır.
  double _simdikiOran() {
    final k = _kaydirma;
    final yer = k != null && k.hasClients && k.position.haveDimensions
        ? k.page!.clamp(0.0, _oranlar.length - 1.0)
        : _sayfa.toDouble();
    final a = yer.floor(), b = yer.ceil();
    return ui.lerpDouble(_oranlar[a], _oranlar[b], yer - a)!;
  }

  Widget _kagit(int i, double en) {
    final r = _resimler[i];
    final resim = r == null
        ? const SizedBox.expand()
        : OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: 0,
            maxHeight: double.infinity,
            child: RawImage(
              image: r,
              width: en,
              height: en * _oranlar[i],
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
          );
    final bos = _kagitlar?.every((s) => s.bos && s.arka == null) ?? false;
    if (!bos) return resim;
    return Stack(
      fit: StackFit.expand,
      children: [
        resim,
        Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: widget.bosYazisi),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    _depo = context.depo;
    final sayac = _depo.cizimSayaci(widget.cizimId);
    _px = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, k) {
        final en = k.maxWidth;
        if (sayac != _sayac || _dil != Dil.simdi || (en - _en).abs() > 40) {
          // Haftalık ve günlük kâğıtta gün adları yazar; dil de yeniletir.
          _dil = Dil.simdi;
          _sayac = sayac;
          _en = en;
          // Çizim yerleşim sırasında okunmaya başlar, sonucu sonra gelir.
          unawaited(_oku());
        }
        final adet = _yok ? 1 : _oranlar.length;
        final sira = '${_sayfa + 1} / $adet';
        final cok = adet > 1;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              container: true,
              button: true,
              label: [
                'Çizim'.tr,
                if (widget.ad.isNotEmpty) widget.ad,
              ].join(', '),
              value: cok ? sira : null,
              increasedValue: cok
                  ? '${math.min(_sayfa + 2, adet)} / $adet'
                  : null,
              decreasedValue: cok ? '${math.max(_sayfa, 1)} / $adet' : null,
              onIncrease: cok ? () => _git(1) : null,
              onDecrease: cok ? () => _git(-1) : null,
              onTap: widget.onTap,
              onLongPress: widget.onMenu,
              excludeSemantics: true,
              child: GestureDetector(
                excludeFromSemantics: true,
                onTap: widget.onTap,
                onLongPress: widget.onMenu,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  width: double.infinity,
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: r.vurgu.withValues(alpha: .16)),
                  ),
                  decoration: BoxDecoration(
                    color: r.panelKutu,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _yok
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 110),
                          child: Center(
                            heightFactor: 1,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: widget.bosYazisi,
                            ),
                          ),
                        )
                      : _govde(en, cok, sira),
                ),
              ),
            ),
            if (cok)
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(top: 9, bottom: 1),
                  child: _Noktalar(adet: adet, secili: _sayfa),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _govde(double en, bool cok, String sira) {
    if (!cok) {
      return SizedBox(height: en * _oranlar.first, child: _kagit(0, en));
    }
    final kaydirma = _kaydirma!;
    return ListenableBuilder(
      listenable: kaydirma,
      builder: (_, c) => SizedBox(height: en * _simdikiOran(), child: c),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            key: ObjectKey(kaydirma),
            controller: kaydirma,
            itemCount: _oranlar.length,
            onPageChanged: _degisti,
            itemBuilder: (_, i) => _kagit(i, en),
          ),
          PositionedDirectional(
            end: 9,
            bottom: 9,
            child: IgnorePointer(child: _SayfaSirasi(sira)),
          ),
        ],
      ),
    );
  }
}

/// Kutunun köşesindeki "1 / 2".
class _SayfaSirasi extends StatelessWidget {
  const _SayfaSirasi(this.yazi);
  final String yazi;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 3.5),
    decoration: BoxDecoration(
      color: const Color(0xE62E2E31),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      yazi,
      // "1 / 2" sağdan sola yazılan dillerde ters dönmesin.
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
      style: const TextStyle(
        fontSize: 12.7,
        height: 1.25,
        fontWeight: FontWeight.w500,
        color: Colors.white,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    ),
  );
}

/// Hangi kâğıtta olunduğu. Çok kâğıtta yalnız yakındakiler görünür, devamı
/// olan uçtaki nokta küçülür.
class _Noktalar extends StatelessWidget {
  const _Noktalar({required this.adet, required this.secili});
  final int adet;
  final int secili;

  static const _enCok = 7;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final gorunen = math.min(adet, _enCok);
    final ilk = (secili - _enCok ~/ 2).clamp(0, adet - gorunen);
    final son = ilk + gorunen - 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = ilk; i <= son; i++)
          SizedBox(
            width: 11.3,
            height: 6,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: (i == ilk && ilk > 0) || (i == son && son < adet - 1)
                    ? 3.5
                    : 5.5,
                height: 5.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == secili
                      ? r.yazi
                      : r.silik.withValues(alpha: r.koyu ? .65 : .5),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
