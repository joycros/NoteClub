import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../dil/dil.dart';
import '../ortak/cihaz.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import 'kamera.dart';
import 'kenar_bul.dart';
import 'kose_duzelt.dart';
import 'tarama.dart';

const _sari = Color(0xFFFFC247);
const _isikSimgesi = SimgeVeri('M13 3.500L6 13.500h5l-1 7 7-10h-5z');

/// Belge tarama: kamera, bulunan kenarlar, sayfa sayfa çekim. İki temada da
/// koyudur. Vazgeçilirse boş, bitince sayfaları döndürür.
class TaraSayfasi extends StatefulWidget {
  const TaraSayfasi({super.key});

  static Route<List<TarananSayfa>> yol() =>
      MaterialPageRoute(builder: (_) => const TaraSayfasi());

  @override
  State<TaraSayfasi> createState() => _TaraSayfasiState();
}

enum _Hal { aciliyor, acik, izinYok, kameraYok }

class _TaraSayfasiState extends State<TaraSayfasi> with WidgetsBindingObserver {
  final _sayfalar = <TarananSayfa>[];
  Directory? _klasor;

  _Hal _hal = _Hal.aciliyor;
  KameraGoruntusu? _g;
  bool _isik = false;
  bool _mesgul = false;
  bool _onde = true;

  /// Çekim bir kez takıldıysa kamera netleme beklemeden çeker.
  bool _hizli = false;

  /// Ekranda gösterilen, titremesi alınmış köşeler.
  Dortgen? _bulunan;
  int _kac = 0;
  int _bos = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_basla());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(Kamera.ornek.kapat().onError((_, _) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // İzin ayarlardan verilip dönülmüş olabilir.
    if (state == AppLifecycleState.resumed && _hal == _Hal.izinYok) {
      unawaited(_basla(sor: false));
    }
  }

  Future<void> _basla({bool sor = true}) async {
    _klasor ??= await taramaKlasoru();
    final izinli = sor
        ? await Cihaz.ornek.izinIste(Izin.kamera) == IzinDurumu.var_
        : await Cihaz.ornek.izinVar(Izin.kamera);
    if (!mounted) return;
    if (!izinli) return setState(() => _hal = _Hal.izinYok);
    try {
      final g = await Kamera.ornek.ac(_kare, hizli: _hizli);
      if (!mounted) return;
      setState(() {
        _g = g;
        _hal = _Hal.acik;
        _isik = false;
      });
    } on Object catch (e) {
      debugPrint('Kamera açılamadı: $e');
      if (mounted) setState(() => _hal = _Hal.kameraYok);
    }
  }

  Future<void> _kare(GriResim r) async {
    if (!_onde || _mesgul) return;
    final d = await compute(belgeBul, r);
    if (!mounted || !_onde) return;
    if (d == null) {
      // Tek kare kaçırınca çerçeve sönmesin.
      if (++_bos > 4 && _bulunan != null) {
        setState(() {
          _bulunan = null;
          _kac = 0;
        });
      }
      return;
    }
    _bos = 0;
    setState(() {
      final e = _bulunan;
      if (e == null || e.uzaklik(d) > .12) {
        _bulunan = d;
        _kac = 1;
      } else {
        _bulunan = e.yumusat(d, .45);
        _kac++;
      }
    });
  }

  Future<void> _duzelt(File foto) async {
    _onde = false;
    try {
      final s = await Navigator.of(
        context,
      ).push(KoseDuzelt.yol(foto, _klasor!, _bulunan));
      if (s != null && mounted) setState(() => _sayfalar.add(s));
    } finally {
      _onde = true;
      if (foto.existsSync()) await foto.delete();
    }
  }

  Future<void> _cek() async {
    if (_mesgul || _hal != _Hal.acik) return;
    setState(() => _mesgul = true);
    unawaited(HapticFeedback.mediumImpact());
    final f = File(p.join(_klasor!.path, geciciAd()));
    try {
      await Kamera.ornek.cek(f.path).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      await _duzelt(f);
    } on TimeoutException {
      debugPrint('Kamera yanıt vermedi');
      if (!mounted) return;
      _hizli = true;
      await _basla(sor: false);
      if (mounted) bildir(context, 'Fotoğraf çekilemedi, yeniden dene'.tr);
    } on Object catch (e) {
      debugPrint('Fotoğraf çekilemedi: $e');
      if (mounted) bildir(context, 'Fotoğraf çekilemedi, yeniden dene'.tr);
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  Future<void> _galeriden() async {
    if (_mesgul) return;
    setState(() => _mesgul = true);
    try {
      final l = await ImagePicker().pickMultiImage(requestFullMetadata: false);
      _bulunan = null;
      for (final x in l) {
        if (!mounted) return;
        final f = await File(x.path).copy(p.join(_klasor!.path, geciciAd()));
        await _duzelt(f);
      }
    } on Object catch (e) {
      debugPrint('Resim alınamadı: $e');
      if (mounted) {
        bildir(
          context,
          kayitHatasi(e) ? kayitHatasiYazisi : 'Resim alınamadı'.tr,
        );
      }
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  void _geriAl() {
    final s = _sayfalar.removeLast();
    setState(() {});
    bildir(
      context,
      'Son sayfa çıkarıldı'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => mounted ? setState(() => _sayfalar.add(s)) : null,
    );
  }

  Future<void> _cik() async {
    if (_sayfalar.isNotEmpty) {
      final evet = await onayla(
        context,
        baslik: 'Tarama silinsin mi?'.tr,
        metin: 'Çektiğin {0} sayfa kaydedilmeyecek.'.trp([_sayfalar.length]),
        evet: 'Sil'.tr,
      );
      if (!evet || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _bitti() => Navigator.of(context).pop(_sayfalar);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: sistemCubugu(Renkler.koyuTema),
    child: Theme(
      data: temaYap(Renkler.koyuTema),
      child: PopScope(
        canPop: _sayfalar.isEmpty,
        onPopInvokedWithResult: (cikti, _) {
          if (!cikti) _cik();
        },
        child: Builder(builder: _ekran),
      ),
    ),
  );

  Widget _ekran(BuildContext context) {
    final r = context.renk, m = MediaQuery.paddingOf(context);
    final emin = _kac >= 3;
    return Scaffold(
      backgroundColor: const Color(0xFF0C0C0C),
      body: Column(
        children: [
          SizedBox(height: m.top),
          Expanded(
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_g case final g? when _hal == _Hal.acik)
                    _Goruntu(g, emin ? _bulunan : null),
                  if (_hal == _Hal.izinYok || _hal == _Hal.kameraYok)
                    _aciklama(r),
                  if (_hal == _Hal.acik && (_g?.isik ?? false))
                    PositionedDirectional(
                      end: 14,
                      top: 72,
                      child: YuvarlakDugme(
                        simge: _isikSimgesi,
                        etiket: _isik ? 'Işığı kapat'.tr : 'Işığı aç'.tr,
                        renk: _isik ? _sari : null,
                        onTap: () {
                          setState(() => _isik = !_isik);
                          unawaited(Kamera.ornek.isik(_isik));
                        },
                      ),
                    ),
                  PositionedDirectional(
                    start: 14,
                    end: 14,
                    top: 14,
                    child: Row(
                      children: [
                        YuvarlakDugme(
                          simge: S.carpi,
                          etiket: 'Kapat'.tr,
                          onTap: _cik,
                        ),
                        Expanded(
                          child: Center(
                            child: _hal == _Hal.acik
                                ? Semantics(
                                    liveRegion: true,
                                    child: _Hap(
                                      emin
                                          ? 'Belge bulundu'.tr
                                          : 'Belgeyi ekrana sığdır'.tr,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        YuvarlakDugme(
                          simge: S.resim,
                          etiket: 'Galeriden al'.tr,
                          onTap: _mesgul ? null : _galeriden,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 26, 24, m.bottom + 30),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Dokun(
                      etiket: 'Son sayfayı çıkar'.tr,
                      onTap: _sayfalar.isEmpty || _mesgul ? null : _geriAl,
                      child: Container(
                        width: 78,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1C1D),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Simge(
                          S.geriAl,
                          renk: r.yazi.withValues(
                            alpha: _sayfalar.isEmpty ? .35 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Dokun(
                  etiket: 'Çek'.tr,
                  onTap: _hal == _Hal.acik && !_mesgul ? _cek : null,
                  child: Container(
                    width: 80,
                    height: 80,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(
                          alpha: _hal == _Hal.acik && !_mesgul ? 1 : .35,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Dokun(
                      etiket: _sayfalar.isEmpty
                          ? 'Bitti'.tr
                          : 'Bitti, {0} sayfa'.trp([_sayfalar.length]),
                      onTap: _sayfalar.isEmpty || _mesgul ? null : _bitti,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: _sayfalar.isEmpty ? .4 : 1,
                        child: Container(
                          height: 50,
                          constraints: const BoxConstraints(minWidth: 78),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: _sari,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.2,
                              child: Text(
                                _sayfalar.isEmpty
                                    ? 'Bitti'.tr
                                    : 'Bitti  {0}'.trp([_sayfalar.length]),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF161616),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _aciklama(Renkler r) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(34, 80, 34, 24),
      child: Column(
        children: [
          Simge(S.tara, boyut: 42, renk: r.ikincil),
          const SizedBox(height: 16),
          Text(
            _hal == _Hal.izinYok
                ? 'Taramak için kamera izni gerekiyor'.tr
                : 'Kamera açılamadı'.tr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: r.yazi,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _hal == _Hal.izinYok
                ? 'Çektiklerin yalnız bu telefonda kalır. İzin vermeden de '
                          'galerindeki bir fotoğrafı belgeye çevirebilirsin.'
                      .tr
                : 'Başka bir uygulama kullanıyor olabilir. Galerindeki bir '
                          'fotoğrafı da belgeye çevirebilirsin.'
                      .tr,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.45, color: r.ikincil),
          ),
          const SizedBox(height: 22),
          if (_hal == _Hal.izinYok)
            AnaDugme('Ayarları aç'.tr, onTap: Cihaz.ornek.ayarlariAc)
          else
            AnaDugme(
              'Yeniden dene'.tr,
              onTap: () {
                setState(() => _hal = _Hal.aciliyor);
                unawaited(_basla());
              },
            ),
          const SizedBox(height: 10),
          AnaDugme('Galeriden al'.tr, ikincil: true, onTap: _galeriden),
        ],
      ),
    ),
  );
}

class _Hap extends StatelessWidget {
  const _Hap(this.metin);
  final String metin;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 19),
    decoration: BoxDecoration(
      color: const Color(0xD91E1E1F),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        metin,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    ),
  );
}

/// Kamera görüntüsü alanı doldurur; çerçeve görüntüyle aynı yerde büyür.
class _Goruntu extends StatelessWidget {
  const _Goruntu(this.g, this.d);
  final KameraGoruntusu g;
  final Dortgen? d;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) {
      final kat = math.max(k.maxWidth / g.en, k.maxHeight / g.boy);
      final b = Size(g.en * kat, g.boy * kat);
      return OverflowBox(
        maxWidth: b.width,
        maxHeight: b.height,
        child: SizedBox.fromSize(
          size: b,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RotatedBox(
                quarterTurns: g.ceyrek,
                child: Texture(textureId: g.doku),
              ),
              CustomPaint(painter: DortgenBoyaci(d)),
            ],
          ),
        ),
      );
    },
  );
}

/// Bulunan belgenin sarı çerçevesi ve köşe noktaları.
class DortgenBoyaci extends CustomPainter {
  DortgenBoyaci(this.d, {this.tutulan});
  final Dortgen? d;
  final int? tutulan;

  @override
  void paint(Canvas c, Size b) {
    final d = this.d;
    if (d == null) return;
    final l = [for (final p in d.k) Offset(p.dx * b.width, p.dy * b.height)];
    final yol = Path()..addPolygon(l, true);
    c
      ..drawPath(yol, Paint()..color = _sari.withValues(alpha: .12))
      ..drawPath(
        yol,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..color = _sari,
      );
    for (final (i, p) in l.indexed) {
      c.drawCircle(p, i == tutulan ? 15 : 10, Paint()..color = _sari);
      if (i == tutulan) {
        c.drawCircle(p, 6, Paint()..color = const Color(0xFF161616));
      }
    }
  }

  @override
  bool shouldRepaint(DortgenBoyaci e) => e.d != d || e.tutulan != tutulan;
}
