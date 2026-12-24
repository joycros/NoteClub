import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';

const parmakSimgesi = SimgeVeri(
  'M5 8.500A8 8 0 0119.300 9.500M4.500 14v-1.500M19.900 13a30 30 0 01-.4 4M7.500 18.500c.5-1.700.5-3.500.5-5.800a4 4 0 018 0c0 2.900-.1 5-.9 7.500M12 12.700c0 3.200 0 5.300-1 7.800M5 17.500c.3-1.300.3-2.700.3-4.800a6.700 6.700 0 0113.400 0',
  kalinlik: 1.6,
);
const silSimgesi = SimgeVeri(
  'M9 6h10a1.500 1.500 0 011.500 1.500v9A1.500 1.500 0 0119 18H9l-5.500-6zM11.500 9.700l4.600 4.600M16.100 9.700l-4.600 4.600',
);

/// Uygulamanın N işareti; koyu karede beyaz.
class NIsareti extends StatelessWidget {
  const NIsareti({super.key, this.boyut = 78});
  final double boyut;

  @override
  Widget build(BuildContext context) => Container(
    width: boyut,
    height: boyut,
    decoration: BoxDecoration(
      color: const Color(0xFF131313),
      borderRadius: BorderRadius.circular(boyut * .29),
      border: context.renk.koyu
          ? Border.all(color: const Color(0xFF242424))
          : null,
    ),
    child: const CustomPaint(painter: _NBoyaci()),
  );
}

class _NBoyaci extends CustomPainter {
  const _NBoyaci();
  static const _yol =
      'M262.5 743.5L283.4 741.1L303.6 732.8L328.5 715.5L349.8 693.8L366'
      '.7 669.2L376.4 649.4L384.9 621.7L388.7 592.7L388.3 570.3L383.6 5'
      '40.4L376.9 518.7L367.8 498.1L347.3 467.4L301.4 419L286.8 401.6L2'
      '74.5 382.2L268.4 368.2L263.1 346.1L263.8 323.9L271 303.5L284.1 2'
      '86.9L295.5 278.8L308.3 273.6L322.1 271.3L343.2 273.5L356.9 278.4'
      'L370 285.6L382.2 294.7L398.9 310.8L427.1 347.5L453.5 392.2L480 4'
      '44.4L557 606L581.2 651.1L601.2 682.8L614.9 701.4L630.4 718.8L654'
      ' 738.4L667.1 745.6L680.8 750.5L701.9 752.7L715.7 750.4L728.5 745'
      '.2L739.9 737.1L749.2 726.5L756.1 714L760.2 700.1L761.3 685.4L759'
      '.7 670.4L752.8 648.7L741.6 628.6L722.6 605L676.7 556.6L663.7 538'
      '.7L652.9 519.2L644.5 498.2L637.5 468.7L635.3 446.2L636.6 416.6L6'
      '42.7 388.2L650.5 367.9L665.2 342.2L679.2 324.5L701.4 303.6L720.4'
      ' 291.2L740.6 282.9L761.5 280.5';

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 1024);
    canvas.drawPath(
      svgYolu(_yol),
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 84.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_NBoyaci e) => false;
}

/// Rakam tuşları ve üstündeki noktalar. Son hane girilince [onTamam] çağrılır;
/// yanlışsa söylenecek yazı döner, doğruysa boş.
class SifreTuslari extends StatefulWidget {
  const SifreTuslari({
    super.key,
    required this.baslik,
    required this.hane,
    required this.onTamam,
    this.alt,
    this.bekleme,
    this.onParmak,
    this.altDugmeler = const {},
  });

  final String baslik;
  final String? alt;
  final int hane;
  final Future<String?> Function(String) onTamam;

  /// Çok yanlıştan sonra kalan süre; bitene kadar tuşlar çalışmaz.
  final Duration Function()? bekleme;
  final VoidCallback? onParmak;
  final Map<String, VoidCallback> altDugmeler;

  @override
  State<SifreTuslari> createState() => _SifreTuslariState();
}

class _SifreTuslariState extends State<SifreTuslari>
    with SingleTickerProviderStateMixin {
  late final _titre = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  String _girilen = '';
  String? _hata;
  bool _bakiliyor = false;
  Timer? _saniye;

  Duration get _kalan => widget.bekleme?.call() ?? Duration.zero;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_klavye);
    _beklemeyiSay();
  }

  @override
  void didUpdateWidget(SifreTuslari e) {
    super.didUpdateWidget(e);
    if (e.baslik != widget.baslik || e.hane != widget.hane) {
      _girilen = '';
      if (e.baslik != widget.baslik) _hata = null;
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_klavye);
    _saniye?.cancel();
    _titre.dispose();
    super.dispose();
  }

  void _beklemeyiSay() {
    _saniye?.cancel();
    if (_kalan == Duration.zero) return;
    _saniye = Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (_kalan == Duration.zero) {
        t.cancel();
        _hata = null;
      }
      if (mounted) setState(() {});
    });
  }

  /// Tablete bağlı klavyeden de yazılabilir.
  bool _klavye(KeyEvent e) {
    if (e is! KeyDownEvent || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return false;
    }
    if (e.logicalKey == LogicalKeyboardKey.backspace) {
      _sil();
      return true;
    }
    final k = e.character;
    if (k == null || !RegExp(r'^[0-9]$').hasMatch(k)) return false;
    unawaited(_bas(k));
    return true;
  }

  void _sil() {
    if (_girilen.isEmpty || _bakiliyor) return;
    setState(() => _girilen = _girilen.substring(0, _girilen.length - 1));
  }

  Future<void> _bas(String rakam) async {
    if (_bakiliyor ||
        _girilen.length >= widget.hane ||
        _kalan > Duration.zero) {
      return;
    }
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _girilen += rakam;
      _hata = null;
    });
    if (_girilen.length < widget.hane) return;
    _bakiliyor = true;
    String? h;
    try {
      h = await widget.onTamam(_girilen);
    } on Object catch (e) {
      debugPrint('Şifreye bakılamadı: $e');
      h = 'Şifreye bakılamadı, yeniden dene'.tr;
    }
    _bakiliyor = false;
    if (!mounted) return;
    setState(() {
      _girilen = '';
      _hata = h;
    });
    if (h != null) {
      unawaited(HapticFeedback.heavyImpact());
      unawaited(_titre.forward(from: 0));
      _beklemeyiSay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, kalan = _kalan;
    final yazi = kalan > Duration.zero
        ? 'Çok yanlış denendi. {0} saniye bekle'.trp([
            (kalan.inMilliseconds / 1000).ceil(),
          ])
        : _hata ?? widget.alt;

    Widget tus(String rakam) => Dokun(
      etiket: rakam,
      kucul: .93,
      onTap: () => _bas(rakam),
      child: Container(
        width: 78,
        height: 78,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: r.kart,
          border: Border.all(color: r.cizgi.withValues(alpha: .7)),
        ),
        child: Text(
          rakam,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w500,
            color: r.yazi,
          ),
        ),
      ),
    );
    Widget simge(SimgeVeri s, String ad, VoidCallback? f) => f == null
        ? const SizedBox.square(dimension: 78)
        : Dokun(
            etiket: ad,
            onTap: f,
            child: SizedBox.square(
              dimension: 78,
              child: Center(child: Simge(s, boyut: 26, renk: r.yazi)),
            ),
          );
    Widget sira(List<Widget> l) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SoldanSaga(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (i, w) in l.indexed) ...[
              if (i > 0) const SizedBox(width: 26),
              w,
            ],
          ],
        ),
      ),
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const NIsareti(),
            const SizedBox(height: 16),
            Text(
              widget.baslik,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: baslikYazi,
                fontSize: 25,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: r.yazi,
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              label: '{0} hane girildi, {1} hanelik'.trp([
                _girilen.length,
                widget.hane,
              ]),
              liveRegion: true,
              child: AnimatedBuilder(
                animation: _titre,
                builder: (_, c) => Transform.translate(
                  offset: Offset(
                    math.sin(_titre.value * math.pi * 6) *
                        10 *
                        (1 - _titre.value),
                    0,
                  ),
                  child: c,
                ),
                child: Row(
                  textDirection: TextDirection.ltr,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.hane; i++)
                      Container(
                        width: 15,
                        height: 15,
                        margin: EdgeInsets.symmetric(
                          horizontal: widget.hane == 4 ? 9 : 7,
                        ),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _girilen.length ? r.yazi : null,
                          border: Border.all(
                            width: 1.8,
                            color: i < _girilen.length ? r.yazi : r.ikincil,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Center(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    yazi ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: _hata != null || kalan > Duration.zero
                          ? r.sil
                          : r.ikincil,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: kalan > Duration.zero ? .35 : 1,
              child: Column(
                children: [
                  sira([tus('1'), tus('2'), tus('3')]),
                  sira([tus('4'), tus('5'), tus('6')]),
                  sira([tus('7'), tus('8'), tus('9')]),
                  sira([
                    simge(
                      parmakSimgesi,
                      'Parmak izi ile aç'.tr,
                      widget.onParmak,
                    ),
                    tus('0'),
                    simge(silSimgesi, 'Son haneyi sil'.tr, _sil),
                  ]),
                ],
              ),
            ),
            for (final MapEntry(:key, :value) in widget.altDugmeler.entries)
              Dokun(
                etiket: key,
                onTap: value,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  child: Text(
                    key,
                    style: TextStyle(fontSize: 15.5, color: r.ikincil),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
