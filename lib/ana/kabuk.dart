import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../gorevler/gorevler_sayfasi.dart';
import '../kitaplik/kitaplik_sayfasi.dart';
import '../kitaplik/secim_cubugu.dart';
import '../kitaplik/secim_denetimi.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import '../ses/kayit_hapi.dart';
import '../takvim/takvim_sayfasi.dart';
import '../veri/depo.dart';
import 'alt_menu.dart';
import 'ana_sayfa.dart';
import 'ekle_menusu.dart';

/// Dört ana sekmeyi, alt menüyü ve + penceresini taşıyan ana iskelet.
class Kabuk extends StatefulWidget {
  Kabuk() : super(key: anahtar);

  static final anahtar = GlobalKey<KabukState>();

  static KabukState of(BuildContext context) =>
      context.findAncestorStateOfType<KabukState>()!;

  @override
  State<Kabuk> createState() => KabukState();
}

enum Sekme { ana, kitaplik, gorevler, takvim }

class KabukState extends State<Kabuk> {
  final _sayfa = PageController();
  Sekme _sekme = Sekme.ana;
  Widget? _pencere;

  /// Kitaplıkta açık olan klasör; yeni sayfa için hazır seçenek olur.
  final ValueNotifier<String?> acikKlasor = ValueNotifier(null);

  /// Takvimde seçili gün; boşsa bugün. Yeni iş bu güne eklenir.
  final ValueNotifier<DateTime?> takvimGunu = ValueNotifier(null);

  final secim = SecimDenetimi();

  Sekme get sekme => _sekme;

  /// Açık klasör; silinmiş ya da başka alanda kalmışsa boş.
  String? get gecerliKlasor {
    final d = context.depoOku;
    final yol = d.klasorYolu(acikKlasor.value);
    if (yol.isEmpty ||
        yol.last.alanId != d.alan.id ||
        yol.any((k) => k.silinme != null)) {
      return null;
    }
    return yol.last.id;
  }

  void klasorAc(String? id) {
    acikKlasor.value = id;
    sekmeSec(Sekme.kitaplik);
  }

  @override
  void initState() {
    super.initState();
    acikKlasor.addListener(secim.bitir);
    secim.addListener(() => setState(() {}));
  }

  void _tumunuSec() {
    final d = context.depoOku;
    final k = gecerliKlasor;
    secim.hepsi(
      d.klasorSayfalari(k).map((s) => s.id),
      d.klasorler(ustId: k).map((k) => k.id),
    );
  }

  void sekmeSec(Sekme s) {
    pencereKapat();
    secim.bitir();
    if (s == _sekme) return;
    setState(() => _sekme = s);
    _sayfa.animateToPage(
      s.index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  /// Alt menünün üstünde duran pencereyi açar; + düğmesi X olur.
  void pencereAc(Widget pencere) {
    // Kısa bildirim pencerenin düğmelerini örtmesin.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _pencere = pencere);
  }

  void pencereKapat() {
    if (_pencere == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _pencere = null);
  }

  @override
  void dispose() {
    _sayfa.dispose();
    acikKlasor.dispose();
    takvimGunu.dispose();
    secim.dispose();
    super.dispose();
  }

  void _geri() {
    if (_pencere != null) return pencereKapat();
    if (secim.acik) return secim.bitir();
    if (_sekme == Sekme.kitaplik && gecerliKlasor != null) {
      acikKlasor.value = context.depoOku.klasorBul(gecerliKlasor)?.ustId;
      return;
    }
    if (_sekme != Sekme.ana) return sekmeSec(Sekme.ana);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final m = MediaQuery.of(context);
    final altBosluk = m.padding.bottom + 20;
    final klavye = m.viewInsets.bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: PopScope(
        canPop: _pencere == null && _sekme == Sekme.ana,
        onPopInvokedWithResult: (cikti, _) {
          if (!cikti) _geri();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              PageView(
                controller: _sayfa,
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  _Canli(AnaSayfa()),
                  _Canli(KitaplikSayfasi()),
                  _Canli(GorevlerSayfasi()),
                  _Canli(TakvimSayfasi()),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: AltGecis(yukseklik: altBosluk + 84),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: altBosluk + 66 + 12,
                child: const Center(child: KayitHapi()),
              ),
              _karartma(r),
              Positioned(
                left: 12,
                right: 12,
                top: m.padding.top + 8,
                bottom: klavye > 0 ? klavye + 8 : altBosluk + 66 + 16,
                child: _pencereYeri(),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: altBosluk,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: secim.acik
                      ? SecimCubugu(secim, tumunuSec: _tumunuSec)
                      : AltMenu(
                          sekme: _sekme,
                          onSekme: sekmeSec,
                          acik: _pencere != null,
                          onArti: () => _pencere == null
                              ? pencereAc(const EkleMenusu())
                              : pencereKapat(),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _karartma(Renkler r) => Positioned.fill(
    child: IgnorePointer(
      ignoring: _pencere == null,
      child: Semantics(
        label: 'Kapat',
        button: true,
        hidden: _pencere == null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: pencereKapat,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            color: _pencere == null
                ? r.karartma.withValues(alpha: 0)
                : r.karartma,
          ),
        ),
      ),
    ),
  );

  Widget _pencereYeri() => IgnorePointer(
    ignoring: _pencere == null,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        reverseDuration: const Duration(milliseconds: 130),
        switchInCurve: const Cubic(.16, 1, .3, 1),
        layoutBuilder: (yeni, eski) => Stack(
          alignment: Alignment.bottomCenter,
          children: [...eski, ?yeni],
        ),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .12),
              end: Offset.zero,
            ).animate(a),
            child: c,
          ),
        ),
        child: _pencere == null
            ? const SizedBox.shrink()
            : ConstrainedBox(
                key: ValueKey(_pencere.runtimeType),
                constraints: const BoxConstraints(maxWidth: 480),
                child: Cam(
                  kose: 34,
                  golge: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: _pencere,
                  ),
                ),
              ),
      ),
    ),
  );
}

/// Sekme değişince sayfanın kaydırma yeri korunsun.
class _Canli extends StatefulWidget {
  const _Canli(this.child);
  final Widget child;

  @override
  State<_Canli> createState() => _CanliState();
}

class _CanliState extends State<_Canli> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// Ana sayfaların altında menü için bırakılan boşluk.
double altMenuBoslugu(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 110;
