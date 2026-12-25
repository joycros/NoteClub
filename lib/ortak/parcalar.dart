import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import 'renkler.dart';
import 'simgeler.dart';
import 'tema.dart';

/// Basınca hafifçe küçülen, erişilebilir dokunma alanı.
class Dokun extends StatefulWidget {
  const Dokun({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.etiket,
    this.secili,
    this.kucul = .96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? etiket;
  final bool? secili;
  final double kucul;

  @override
  State<Dokun> createState() => _DokunState();
}

class _DokunState extends State<Dokun> {
  bool _basili = false;

  void _bas(bool b) {
    if (mounted && _basili != b) setState(() => _basili = b);
  }

  @override
  Widget build(BuildContext context) {
    final etkin = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      // Ayrı durmazsa komşu yazılarla birleşir, ekran okuyucu düğmeyi bulamaz.
      container: true,
      button: true,
      enabled: etkin,
      label: widget.etiket,
      selected: widget.secili,
      excludeSemantics: widget.etiket != null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // İçindeki yazı düğmenin adı olsun diye dokunma yalnız üstte söylenir.
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onTapDown: etkin ? (_) => _bas(true) : null,
        onTapUp: etkin ? (_) => _bas(false) : null,
        onTapCancel: etkin ? () => _bas(false) : null,
        child: AnimatedScale(
          scale: _basili ? widget.kucul : 1,
          duration: const Duration(milliseconds: 110),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Buzlu cam yüzey.
class Cam extends StatelessWidget {
  const Cam({
    super.key,
    required this.child,
    this.kose = 28,
    this.renk,
    this.bulanik = 24,
    this.golge = false,
    this.dolgu,
  });

  final Widget child;
  final double kose;
  final Color? renk;
  final double bulanik;
  final bool golge;
  final EdgeInsetsGeometry? dolgu;

  @override
  Widget build(BuildContext context) {
    final gecis = CamGecisi._bul(context);
    // İçerideki bir cam dıştakinin geçişini bir daha uygulamasın.
    final ic = CamGecisi(gecis: null, child: child);
    if (gecis == null) return _cam(context, 1, ic);
    return AnimatedBuilder(
      animation: gecis,
      builder: (context, ic) => _cam(context, CamGecisi._gorunme(gecis), ic!),
      child: FadeTransition(opacity: _IcerikGecisi(gecis), child: ic),
    );
  }

  /// [g] camın görünmesi: 1 tam cam, 0 hiç yok.
  Widget _cam(BuildContext context, double g, Widget ic) {
    final r = context.renk;
    final b = BorderRadius.circular(kose);
    Color sol(Color c) => g == 1 ? c : c.withValues(alpha: c.a * g);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: b,
        boxShadow: golge
            ? [
                BoxShadow(
                  color: sol(r.golge),
                  blurRadius: 34,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: b,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: bulanik * g, sigmaY: bulanik * g),
          child: Container(
            padding: dolgu,
            foregroundDecoration: BoxDecoration(
              borderRadius: b,
              border: Border.all(color: sol(r.camKenar)),
            ),
            color: sol(renk ?? r.cam),
            child: ic,
          ),
        ),
      ),
    );
  }
}

/// Açılıp kapanan menülerde [Cam]a geçişi bildirir.
///
/// Bulanıklık, saydamlaşan bir katmanın ([FadeTransition], [Opacity]) içinde
/// arkadaki sayfayı göremez; cam ancak geçiş bitince buzlu olurdu. Bu yüzden
/// menüler saydamlaştırılmaz: cam ilk kareden buzludur, yalnız içindekiler
/// yumuşakça gelir. Kapanırken cam ile içindekiler birlikte gider.
class CamGecisi extends InheritedWidget {
  const CamGecisi({super.key, required this.gecis, required super.child});
  final Animation<double>? gecis;

  static Animation<double>? _bul(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CamGecisi>()?.gecis;

  static bool _kapaniyor(Animation<double> a) =>
      a.status == AnimationStatus.reverse ||
      a.status == AnimationStatus.dismissed;

  static double _gorunme(Animation<double> a) =>
      _kapaniyor(a) ? a.value.clamp(0, 1) : 1;

  @override
  bool updateShouldNotify(CamGecisi e) => e.gecis != gecis;
}

/// Menünün içindekiler: açılırken ilk yarıda gelir, kapanırken camla gider.
class _IcerikGecisi extends Animation<double>
    with AnimationWithParentMixin<double> {
  _IcerikGecisi(this.parent);
  @override
  final Animation<double> parent;

  @override
  double get value {
    final v = parent.value.clamp(0.0, 1.0);
    return CamGecisi._kapaniyor(parent) ? v : math.min(1, .35 + v * 1.3);
  }
}

/// Camın yanında duran, kendisi cam olmayan parça (+ düğmesi gibi) geçişte
/// saydamlaşarak gider gelir.
class GecisteSol extends StatelessWidget {
  const GecisteSol({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CamGecisi._bul(context) ?? kAlwaysCompleteAnimation,
    child: child,
  );
}

/// Üst köşelerdeki yuvarlak düğme.
class YuvarlakDugme extends StatelessWidget {
  const YuvarlakDugme({
    super.key,
    required this.simge,
    required this.etiket,
    required this.onTap,
    this.boyut = 46,
    this.simgeBoyut = 23,
    this.renk,
  });

  final SimgeVeri simge;
  final String etiket;
  final VoidCallback? onTap;
  final double boyut;
  final double simgeBoyut;
  final Color? renk;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      etiket: etiket,
      onTap: onTap,
      child: Container(
        width: boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
          border: Border.all(color: r.camKenar),
        ),
        child: Simge(simge, boyut: simgeBoyut, renk: renk ?? r.yazi),
      ),
    );
  }
}

/// Baloo 2 ile büyük sayfa başlığı.
class BuyukBaslik extends StatelessWidget {
  const BuyukBaslik(this.metin, {super.key, this.boyut = 36});

  final String metin;
  final double boyut;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      metin,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: baslikYazi,
        fontWeight: FontWeight.w700,
        fontSize: boyut,
        height: 1.15,
        color: context.renk.yazi,
      ),
    ),
  );
}

/// Pencerelerdeki tam genişlik ana düğme.
class AnaDugme extends StatelessWidget {
  const AnaDugme(
    this.metin, {
    super.key,
    required this.onTap,
    this.ikincil = false,
    this.renk,
    this.yaziRengi,
  });

  final String metin;
  final VoidCallback? onTap;
  final bool ikincil;
  final Color? renk;
  final Color? yaziRengi;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final etkin = onTap != null;
    return Dokun(
      onTap: onTap,
      etiket: metin,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: etkin ? 1 : .4,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:
                renk ??
                (ikincil ? r.panelSecili.withValues(alpha: .6) : r.vurgu),
            borderRadius: BorderRadius.circular(27),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          // Uzun yazı (başka dil, büyük harf) iki satıra taşmaz, küçülür.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              metin,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
                color: yaziRengi ?? (ikincil ? r.yazi : r.vurguUstu),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aç/kapa tuşu: açıkken koyu temada beyaz, açık temada siyah; kapalıyken gri.
class Anahtar extends StatelessWidget {
  const Anahtar({
    super.key,
    required this.acik,
    required this.etiket,
    required this.onDegis,
  });

  final bool acik;
  final String etiket;
  final ValueChanged<bool> onDegis;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Semantics(
      toggled: acik,
      label: etiket,
      onTap: () => onDegis(!acik),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => onDegis(!acik),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 50,
            height: 30,
            padding: const EdgeInsets.all(3),
            alignment: acik
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: acik ? r.vurgu : r.silik.withValues(alpha: .55),
            ),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: r.koyu && acik ? const Color(0xFF111111) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Süzgeç ve gün seçiminde kullanılan hap düğme.
class Cip extends StatelessWidget {
  const Cip(
    this.metin, {
    super.key,
    required this.secili,
    required this.onTap,
    this.zemin,
  });

  final String metin;
  final bool secili;
  final VoidCallback onTap;
  final Color? zemin;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      etiket: metin,
      secili: secili,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: secili ? r.vurgu : zemin ?? r.cip,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            metin,
            style: TextStyle(
              fontSize: 15,
              fontWeight: secili ? FontWeight.w600 : FontWeight.w500,
              color: secili ? r.vurguUstu : r.yazi,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sığarsa eşit aralıklı, dar ekranda yana kayan sıra.
class KayanSira extends StatelessWidget {
  const KayanSira({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: k.maxWidth),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: children,
        ),
      ),
    ),
  );
}

/// Kayan bir sayfanın üstünde, saatin ve pil göstergesinin altını dolduran
/// perde: sayfa kaydırılınca yazılar saatin üstüne binmez.
class UstPerde extends StatelessWidget {
  const UstPerde({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final zemin = context.renk.zemin;
    final ust = MediaQuery.paddingOf(context).top;
    const gecis = 9.0;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        PositionedDirectional(
          start: 0,
          end: 0,
          top: 0,
          height: ust == 0 ? 0 : ust + gecis,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [zemin, zemin, zemin.withValues(alpha: 0)],
                  stops: [0, ust / (ust + gecis), 1],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Çizim yüzeyi, saat, şifre tuşları ve kaydırma çubukları her dilde soldan
/// sağa durur.
class SoldanSaga extends StatelessWidget {
  const SoldanSaga({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.ltr, child: child);
}

/// [SoldanSaga] içindeki bir kutuyu yeniden dilin yönüne çevirir.
class DilinYonu extends StatelessWidget {
  const DilinYonu({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: Dil.simdi.sagdan ? TextDirection.rtl : TextDirection.ltr,
    child: child,
  );
}

/// En uzun sözcüğü sığmazsa yazıyı küçültür; sözcük ortadan bölünmez.
/// Telefonun yazısı çok büyükken dar yerlerde kullanılır.
class SiganYazi extends StatelessWidget {
  const SiganYazi(this.metin, this.bicim, {super.key});
  final String metin;
  final TextStyle bicim;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) {
      final olcek = MediaQuery.textScalerOf(context);
      final p = TextPainter(
        text: TextSpan(
          text: metin,
          style: DefaultTextStyle.of(context).style.merge(bicim),
        ),
        textDirection: Directionality.of(context),
        textScaler: olcek,
      )..layout();
      final enUzun = p.minIntrinsicWidth;
      p.dispose();
      final oran = enUzun <= k.maxWidth ? 1.0 : (k.maxWidth - .5) / enUzun;
      return Text(
        metin,
        textScaler: oran == 1
            ? olcek
            : TextScaler.linear(
                olcek.scale(bicim.fontSize!) / bicim.fontSize! * oran,
              ),
        style: bicim,
      );
    },
  );
}
