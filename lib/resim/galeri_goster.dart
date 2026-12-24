import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/dosyalar.dart';
import 'resim_icerigi.dart';

/// Resimleri tam ekran gösterir: yana kaydırınca sıradaki, iki parmakla
/// yakınlaşma, altta açıklama.
class GaleriGoster extends StatefulWidget {
  const GaleriGoster(this.resimler, this.dosyalar, this.ilk, {super.key});
  final List<GaleriResmi> resimler;
  final Dosyalar dosyalar;
  final int ilk;

  static Route<void> yol(List<GaleriResmi> l, Dosyalar d, int ilk) =>
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => GaleriGoster(l, d, ilk),
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
      );

  @override
  State<GaleriGoster> createState() => _GaleriGosterState();
}

class _GaleriGosterState extends State<GaleriGoster> {
  late final _sayfa = PageController(initialPage: widget.ilk);
  late int _i = widget.ilk;
  bool _yakin = false;

  @override
  void dispose() {
    _sayfa.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.paddingOf(context);
    final x = widget.resimler[_i];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: Colors.black,
        child: Theme(
          data: Theme.of(
            context,
          ).copyWith(extensions: const [Renkler.koyuTema]),
          child: Stack(
            children: [
              PageView.builder(
                controller: _sayfa,
                // Yakınken parmak resmi gezdirir, sayfa çevirmez.
                physics: _yakin ? const NeverScrollableScrollPhysics() : null,
                itemCount: widget.resimler.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) => _Buyutulen(
                  widget.dosyalar,
                  widget.resimler[i],
                  (y) => setState(() => _yakin = y),
                ),
              ),
              PositionedDirectional(
                start: 16,
                top: m.top + 10,
                child: YuvarlakDugme(
                  simge: S.carpi,
                  etiket: 'Kapat'.tr,
                  onTap: () => Navigator.pop(context),
                ),
              ),
              if (widget.resimler.length > 1)
                PositionedDirectional(
                  top: m.top + 20,
                  start: 0,
                  end: 0,
                  child: IgnorePointer(
                    child: Text(
                      '${_i + 1} / ${widget.resimler.length}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, color: Colors.white),
                    ),
                  ),
                ),
              if (x.aciklama.isNotEmpty)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Container(
                      padding: EdgeInsets.fromLTRB(22, 26, 22, m.bottom + 22),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xCC000000)],
                        ),
                      ),
                      child: Text(
                        x.aciklama,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Buyutulen extends StatefulWidget {
  const _Buyutulen(this.dosyalar, this.resim, this.yakinlasti);
  final Dosyalar dosyalar;
  final GaleriResmi resim;
  final ValueChanged<bool> yakinlasti;

  @override
  State<_Buyutulen> createState() => _BuyutulenState();
}

class _BuyutulenState extends State<_Buyutulen> {
  final _d = TransformationController();
  bool _yakin = false;

  @override
  void initState() {
    super.initState();
    _d.addListener(() {
      final y = _d.value.getMaxScaleOnAxis() > 1.02;
      if (y == _yakin) return;
      _yakin = y;
      widget.yakinlasti(y);
    });
  }

  @override
  void dispose() {
    _d.dispose();
    super.dispose();
  }

  Offset _dokunulan = Offset.zero;

  void _ikiKez() {
    _d.value = _yakin
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_dokunulan.dx * 1.5,
              -_dokunulan.dy * 1.5,
              0,
              1,
            )
            ..scaleByDouble(2.5, 2.5, 1, 1));
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onDoubleTapDown: (e) => _dokunulan = e.localPosition,
    onDoubleTap: _ikiKez,
    child: InteractiveViewer(
      transformationController: _d,
      maxScale: 6,
      child: Center(
        child: Image.file(
          widget.dosyalar.dosya(widget.resim.dosya),
          fit: BoxFit.contain,
          width: double.infinity,
          height: double.infinity,
          semanticLabel: widget.resim.aciklama.isEmpty
              ? 'Resim'.tr
              : widget.resim.aciklama,
          errorBuilder: (_, _, _) => Center(
            child: Text(
              'Resim bulunamadı'.tr,
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    ),
  );
}
