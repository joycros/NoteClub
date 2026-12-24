import 'package:flutter/material.dart';

import '../dil/dil.dart';
import 'bolme.dart';
import 'duzen.dart';
import 'parcalar.dart';
import 'renkler.dart';
import 'simgeler.dart';
import 'tema.dart';

const _sure = Duration(milliseconds: 260);
const _egri = Cubic(.16, 1, .3, 1);

/// Ekranın altından çıkan buzlu cam pencere. Klavye açılınca yukarı kayar.
/// [disariKapatir]: geri tuşu pencerenin içinde adım geri gitse de dışına
/// dokunmak hep kapatır.
Future<T?> altPencere<T>(
  BuildContext context, {
  required WidgetBuilder icerik,
  double enFazla = 480,
  Color? karartma,
  bool disariKapatir = false,
}) => Navigator.of(context, rootNavigator: true).push(
  _CamYolu<T>(
    karartma: karartma ?? context.renk.karartma,
    disariKapatir: disariKapatir,
    icerik: (context, a) {
      final m = MediaQuery.of(context);
      return AnimatedPadding(
        duration: const Duration(milliseconds: 120),
        padding: EdgeInsets.fromLTRB(
          12,
          m.padding.top + 12,
          12,
          m.viewInsets.bottom +
              (m.viewInsets.bottom > 0 ? 8 : m.padding.bottom + 12),
        ),
        child: Align(
          // Tablette pencere ekranın ortasında durur.
          alignment: context.duzen.tablet
              ? Alignment.center
              : Alignment.bottomCenter,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .25),
              end: Offset.zero,
            ).animate(a),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: enFazla),
              child: Cam(
                kose: 34,
                golge: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: icerik(context),
                ),
              ),
            ),
          ),
        ),
      );
    },
  ),
);

/// Dokunulan düğmenin yanından açılan buzlu cam menü. [sol] ile [sag],
/// sağdan sola yazılan dillerde yer değiştirir.
Future<T?> ustMenu<T>(
  BuildContext context, {
  required WidgetBuilder icerik,
  required double ust,
  double? sol,
  double? sag,
  double? genislik,
}) {
  // Bölmedeki sayfanın menüsü o bölmenin köşesinde açılır.
  final yer = Bolme.of(context)?.yer;
  if (yer != null) {
    final en = MediaQuery.sizeOf(
      Navigator.of(context, rootNavigator: true).context,
    ).width;
    final sagdan = Directionality.of(context) == TextDirection.rtl;
    final bas = sagdan ? en - yer.right : yer.left;
    final son = sagdan ? yer.left : en - yer.right;
    if (sol != null) sol += bas;
    if (sag != null) sag += son;
  }
  return _ustMenuAc(context, icerik, ust, sol, sag, genislik);
}

Future<T?> _ustMenuAc<T>(
  BuildContext context,
  WidgetBuilder icerik,
  double ust,
  double? sol,
  double? sag,
  double? genislik,
) => Navigator.of(context, rootNavigator: true).push(
  _CamYolu<T>(
    karartma: context.renk.karartma,
    icerik: (context, a) => Stack(
      children: [
        PositionedDirectional(
          top: ust,
          start: sol,
          end: sag,
          width: genislik,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
          child: Align(
            alignment: Alignment.topCenter,
            child: ScaleTransition(
              alignment:
                  (sol == null
                          ? AlignmentDirectional.topEnd
                          : (sag == null
                                ? AlignmentDirectional.topStart
                                : AlignmentDirectional.topCenter))
                      .resolve(Directionality.of(context)),
              scale: Tween(begin: .86, end: 1.0).animate(a),
              child: Cam(
                kose: 28,
                golge: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: icerik(context),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

/// [kaynak]ın yanında açılan küçük cam menü; altında yer yoksa üstüne çıkar.
/// Klavyeye ve imlece dokunmaz, ekranı karartmaz.
Future<T?> yanMenu<T>(
  BuildContext context, {
  required Rect kaynak,
  required WidgetBuilder icerik,
  double genislik = 250,
}) {
  final en = MediaQuery.textScalerOf(context).scale(genislik);
  return Navigator.of(context, rootNavigator: true).push(
    _CamYolu<T>(
      karartma: Colors.transparent,
      odakAl: false,
      icerik: (context, a) {
        final m = MediaQuery.of(context);
        return CustomSingleChildLayout(
          delegate: _YanYeri(
            kaynak,
            en,
            EdgeInsets.fromLTRB(
              12,
              m.padding.top + 8,
              12,
              (m.viewInsets.bottom > 0
                      ? m.viewInsets.bottom
                      : m.padding.bottom) +
                  8,
            ),
          ),
          child: ScaleTransition(
            scale: Tween(begin: .9, end: 1.0).animate(a),
            child: Cam(
              kose: 26,
              golge: true,
              renk: context.renk.koyu
                  ? const Color(0xF2202021)
                  : const Color(0xF7FFFFFF),
              child: Material(
                type: MaterialType.transparency,
                child: icerik(context),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _YanYeri extends SingleChildLayoutDelegate {
  _YanYeri(this.kaynak, this.en, this.kenar);
  final Rect kaynak;
  final double en;
  final EdgeInsets kenar;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => BoxConstraints(
    minWidth: en.clamp(0, c.maxWidth - kenar.horizontal),
    maxWidth: en.clamp(0, c.maxWidth - kenar.horizontal),
    maxHeight: (c.maxHeight - kenar.vertical).clamp(0, double.infinity),
  );

  @override
  Offset getPositionForChild(Size alan, Size kutu) {
    final x = (kaynak.center.dx - kutu.width / 2).clamp(
      kenar.left,
      (alan.width - kenar.right - kutu.width).clamp(kenar.left, alan.width),
    );
    final altSinir = alan.height - kenar.bottom - kutu.height;
    final alt = kaynak.bottom + 10, ust = kaynak.top - 10 - kutu.height;
    final y = alt <= altSinir
        ? alt
        // Menü açıkken uzarsa (renkler) yer değiştirmesin, yukarı dayansın.
        : ust.clamp(kenar.top, double.infinity);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_YanYeri e) =>
      e.kaynak != kaynak || e.en != en || e.kenar != kenar;
}

class _CamYolu<T> extends PopupRoute<T> {
  _CamYolu({
    required this.icerik,
    required this.karartma,
    this.disariKapatir = false,
    bool odakAl = true,
  }) : super(requestFocus: odakAl ? null : false);

  final Color karartma;
  final bool disariKapatir;

  final Widget Function(BuildContext, Animation<double>) icerik;

  @override
  Color? get barrierColor => karartma;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Kapat'.tr;
  @override
  Widget buildModalBarrier() => disariKapatir
      ? AnimatedBuilder(
          animation: animation!,
          builder: (_, _) => ModalBarrier(
            color: karartma.withValues(alpha: karartma.a * animation!.value),
            semanticsLabel: barrierLabel,
            barrierSemanticsDismissible: semanticsDismissible,
            onDismiss: () {
              if (isCurrent) navigator?.pop();
            },
          ),
        )
      : super.buildModalBarrier();
  @override
  Duration get transitionDuration => _sure;
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => icerik(
    context,
    CurvedAnimation(
      parent: animation,
      curve: _egri,
      reverseCurve: Curves.easeIn,
    ),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CamGecisi(gecis: animation, child: child);
}

/// Menü satırı: solda simge, ortada ad, istenirse sağda küçük bilgi.
class MenuSatiri extends StatelessWidget {
  const MenuSatiri({
    super.key,
    required this.simge,
    required this.ad,
    required this.onTap,
    this.bilgi,
    this.sil = false,
    this.yukseklik = 50,
  });

  final SimgeVeri simge;
  final String ad;
  final String? bilgi;
  final bool sil;
  final double yukseklik;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final c = sil ? r.sil : r.yazi;
    return Dokun(
      onTap: onTap,
      etiket: bilgi == null ? ad : '$ad, $bilgi',
      kucul: .98,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: yukseklik),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Simge(simge, renk: c),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  ad,
                  style: TextStyle(fontSize: 16, color: c, height: 1.25),
                ),
              ),
              if (bilgi != null)
                Text(bilgi!, style: TextStyle(fontSize: 14, color: r.ikincil)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pencere başlığı; altında isteğe bağlı küçük yazı, sağında ek parça.
class PencereBasligi extends StatelessWidget {
  const PencereBasligi(this.metin, {super.key, this.alt, this.sag});

  final String metin;
  final String? alt;
  final Widget? sag;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  metin,
                  style: TextStyle(
                    fontFamily: baslikYazi,
                    fontWeight: FontWeight.w700,
                    fontSize: 23,
                    height: 1.25,
                    color: r.yazi,
                  ),
                ),
              ),
              if (alt != null)
                Text(
                  alt!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: r.ikincil),
                ),
            ],
          ),
        ),
        ?sag,
      ],
    );
  }
}

/// Geri alınamayacak ya da önemli bir iş öncesi soru.
Future<bool> onayla(
  BuildContext context, {
  required String baslik,
  required String metin,
  required String evet,
  bool sil = true,
}) async =>
    await altPencere<bool>(
      context,
      icerik: (context) {
        final r = context.renk;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PencereBasligi(baslik),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    metin,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.45,
                      color: r.ikincil,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: AnaDugme(
                      'Vazgeç'.tr,
                      ikincil: true,
                      onTap: () => Navigator.pop(context, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnaDugme(
                      evet,
                      renk: sil ? r.sil : null,
                      yaziRengi: sil
                          ? (r.koyu ? const Color(0xFF2A0F0A) : Colors.white)
                          : null,
                      onTap: () => Navigator.pop(context, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ) ??
    false;

/// Yuvarlak köşeli yazı kutusu.
class YaziKutusu extends StatelessWidget {
  const YaziKutusu({
    super.key,
    required this.denetleyici,
    required this.ipucu,
    this.odak = false,
    this.bitince,
    this.degisince,
    this.enFazla,
    this.odakDugumu,
    this.duzYazi = false,
  });

  final TextEditingController denetleyici;
  final String ipucu;
  final bool odak;
  final ValueChanged<String>? bitince;
  final ValueChanged<String>? degisince;
  final int? enFazla;
  final FocusNode? odakDugumu;

  /// Adres ve formül gibi yazılar: büyük harf, düzeltme ve öneri yok.
  final bool duzYazi;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return TextField(
      controller: denetleyici,
      focusNode: odakDugumu,
      autofocus: odak,
      onSubmitted: bitince,
      onChanged: degisince,
      maxLength: enFazla,
      textCapitalization: duzYazi
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      autocorrect: !duzYazi,
      enableSuggestions: !duzYazi,
      smartDashesType: SmartDashesType.disabled,
      smartQuotesType: SmartQuotesType.disabled,
      textInputAction: TextInputAction.done,
      style: TextStyle(fontSize: 17, color: r.yazi),
      decoration: InputDecoration(
        hintText: ipucu,
        hintStyle: TextStyle(color: r.silik),
        counterText: '',
        filled: true,
        fillColor: r.koyu ? const Color(0x59000000) : const Color(0x12000000),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// Altta kısa süre görünen bilgi; istenirse tek düğmesi olur.
void bildir(
  BuildContext context,
  String metin, {
  String? eylem,
  VoidCallback? onEylem,
}) => bildirimGoster(
  ScaffoldMessenger.of(context),
  metin,
  eylem: eylem,
  onEylem: onEylem,
);

void bildirimGoster(
  ScaffoldMessengerState m,
  String metin, {
  String? eylem,
  VoidCallback? onEylem,
}) {
  final en = MediaQuery.sizeOf(m.context).width;
  // Tablette ortada, kısa durur.
  final yan = en > 520 ? (en - 480) / 2 : 16.0;
  m
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(metin),
        duration: Duration(
          // Uzun yazı okunacak kadar durur.
          seconds: eylem != null ? 7 : (metin.length > 24 ? 4 : 2),
        ),
        persist: false,
        margin: EdgeInsets.fromLTRB(yan, 0, yan, 100),
        action: eylem == null
            ? null
            : SnackBarAction(label: eylem, onPressed: onEylem ?? () {}),
      ),
    );
}

/// Alt menünün arkasındaki listeyi yumuşakça karartan geçiş.
class AltGecis extends StatelessWidget {
  const AltGecis({super.key, required this.yukseklik});
  final double yukseklik;

  @override
  Widget build(BuildContext context) {
    final z = context.renk.zemin;
    return IgnorePointer(
      child: Container(
        height: yukseklik,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [z.withValues(alpha: 0), z.withValues(alpha: .85)],
          ),
        ),
      ),
    );
  }
}
