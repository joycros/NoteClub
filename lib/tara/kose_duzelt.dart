import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../dil/dil.dart';
import '../ayarlar/ayar_parcalari.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import 'kenar_bul.dart';
import 'perspektif.dart';
import 'tara_sayfasi.dart';
import 'tarama.dart';

/// Çekilen fotoğrafta köşeleri düzelttirir ve sayfayı hazırlar.
class KoseDuzelt extends StatefulWidget {
  const KoseDuzelt(this.foto, this.klasor, this.tahmin, {super.key});
  final File foto;
  final Directory klasor;

  /// Çekerken görülen çerçeve; fotoğrafta bulunamazsa kullanılır.
  final Dortgen? tahmin;

  static Route<TarananSayfa> yol(File f, Directory k, Dortgen? d) =>
      MaterialPageRoute(builder: (_) => KoseDuzelt(f, k, d));

  /// Son seçilen görünüm bir sonraki sayfada hazır gelir.
  static TaramaHali hal = TaramaHali.belge;

  @override
  State<KoseDuzelt> createState() => _KoseDuzeltState();
}

class _KoseDuzeltState extends State<KoseDuzelt> {
  ui.Image? _r;
  Dortgen _d = Dortgen.tam;
  bool _bulundu = false;
  bool _bozuk = false;
  bool _yaziyor = false;
  int? _tutulan;
  Offset _parmak = Offset.zero;

  @override
  void initState() {
    super.initState();
    unawaited(_ac());
  }

  @override
  void dispose() {
    _r?.dispose();
    super.dispose();
  }

  Future<void> _ac() async {
    try {
      final r = await fotografAc(widget.foto);
      if (!mounted) return r.dispose();
      final d = await compute(belgeBul, await griYap(r));
      if (!mounted) return r.dispose();
      setState(() {
        _r = r;
        _bulundu = d != null || widget.tahmin != null;
        _d = d ?? widget.tahmin ?? Dortgen.tam;
      });
    } on Object catch (e) {
      debugPrint('Fotoğraf açılamadı: $e');
      if (mounted) setState(() => _bozuk = true);
    }
  }

  Future<void> _kullan() async {
    final r = _r;
    if (r == null || _yaziyor) return;
    setState(() => _yaziyor = true);
    try {
      final duz = await duzelt(r, _d);
      final j = await taramaJpeg(duz, KoseDuzelt.hal);
      final f = File(p.join(widget.klasor.path, geciciAd()));
      await f.writeAsBytes(j, flush: true);
      final s = (dosya: f, en: duz.width, boy: duz.height);
      duz.dispose();
      if (mounted) Navigator.pop(context, s);
    } on Object catch (e) {
      debugPrint('Sayfa hazırlanamadı: $e');
      if (!mounted) return;
      setState(() => _yaziyor = false);
      bildir(
        context,
        kayitHatasi(e) ? kayitHatasiYazisi : 'Sayfa hazırlanamadı'.tr,
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: sistemCubugu(Renkler.koyuTema),
    child: Theme(
      data: temaYap(Renkler.koyuTema),
      child: Builder(builder: _ekran),
    ),
  );

  Widget _ekran(BuildContext context) {
    final r = context.renk, m = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0C0C0C),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, m.top + 18, 20, 10),
            child: PencereBasligi(
              _bozuk
                  ? 'Fotoğraf açılamadı'.tr
                  : _r == null || _bulundu
                  ? 'Köşeleri düzelt'.tr
                  : 'Belge bulunamadı'.tr,
              alt: _bozuk
                  ? 'Başka bir fotoğrafla dene'.tr
                  : 'Sarı noktaları belgenin köşelerine sürükle'.tr,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 12, 26, 12),
              child: _r == null
                  ? Center(
                      child: _bozuk
                          ? null
                          : CircularProgressIndicator(color: r.ikincil),
                    )
                  : _alan(_r!),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SecimHapi<TaramaHali>(
              secenekler: {for (final h in TaramaHali.values) h: h.ad},
              secili: KoseDuzelt.hal,
              onSec: (h) => setState(() => KoseDuzelt.hal = h),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, m.bottom + 18),
            child: Row(
              children: [
                Expanded(
                  child: AnaDugme(
                    'Vazgeç'.tr,
                    ikincil: true,
                    onTap: _yaziyor ? null : () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnaDugme(
                    _yaziyor ? 'Hazırlanıyor'.tr : 'Kullan'.tr,
                    onTap: _r == null || _yaziyor ? null : _kullan,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _alan(ui.Image r) => LayoutBuilder(
    builder: (context, k) {
      final kat = math.min(k.maxWidth / r.width, k.maxHeight / r.height);
      final b = Size(r.width * kat, r.height * kat);
      Offset ekranda(int i) =>
          Offset(_d.k[i].dx * b.width, _d.k[i].dy * b.height);
      return Center(
        child: SizedBox.fromSize(
          size: b,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (e) {
                  var enYakin = 0;
                  for (var i = 1; i < 4; i++) {
                    if ((ekranda(i) - e.localPosition).distance <
                        (ekranda(enYakin) - e.localPosition).distance) {
                      enYakin = i;
                    }
                  }
                  setState(() {
                    _tutulan = enYakin;
                    // Parmak köşeyi örtmesin: aradaki uzaklık korunur.
                    _parmak = ekranda(enYakin) - e.localPosition;
                  });
                },
                onPanUpdate: (e) {
                  final p = e.localPosition + _parmak;
                  final y = _d.koseTasi(
                    _tutulan!,
                    Offset(p.dx / b.width, p.dy / b.height),
                  );
                  if (y.gecerli) setState(() => _d = y);
                },
                onPanEnd: (_) => setState(() => _tutulan = null),
                onPanCancel: () => setState(() => _tutulan = null),
                child: Semantics(
                  image: true,
                  label: 'Çekilen fotoğraf'.tr,
                  child: RawImage(image: r, fit: BoxFit.fill),
                ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: DortgenBoyaci(_d, tutulan: _tutulan),
                ),
              ),
              if (_tutulan case final i?) _buyutec(r, ekranda(i), kat, b),
            ],
          ),
        ),
      );
    },
  );

  /// Sürüklenen köşenin büyütülmüş hali; parmağın uzağındaki üst köşede durur.
  Widget _buyutec(ui.Image r, Offset p, double kat, Size b) {
    const cap = 104.0;
    final solda = p.dx > b.width / 2;
    return Positioned(
      left: solda ? 0 : b.width - cap,
      top: p.dy < cap + 30 ? b.height - cap : 0,
      width: cap,
      height: cap,
      child: IgnorePointer(
        child: CustomPaint(painter: _Buyutec(r, p / kat, 2.4 * kat)),
      ),
    );
  }
}

class _Buyutec extends CustomPainter {
  _Buyutec(this.r, this.p, this.kat);
  final ui.Image r;
  final Offset p;
  final double kat;

  @override
  void paint(Canvas c, Size b) {
    final o = b.center(Offset.zero);
    c
      ..save()
      ..clipPath(Path()..addOval(Offset.zero & b))
      ..drawColor(const Color(0xFF0C0C0C), BlendMode.src)
      ..translate(o.dx, o.dy)
      ..scale(kat)
      ..translate(-p.dx, -p.dy)
      ..drawImage(r, Offset.zero, Paint())
      ..restore()
      ..drawCircle(
        o,
        b.width / 2 - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFFFC247),
      )
      ..drawCircle(o, 3.5, Paint()..color = const Color(0xFFFFC247));
  }

  @override
  bool shouldRepaint(_Buyutec e) => e.p != p || e.kat != kat;
}
