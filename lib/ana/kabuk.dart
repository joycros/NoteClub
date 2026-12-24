import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../kimlik.dart';
import '../gorevler/gorevler_sayfasi.dart';
import '../kilit/kilit.dart';
import '../kilit/kilit_ekrani.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../kitaplik/kitaplik_sayfasi.dart';
import '../kitaplik/secim_cubugu.dart';
import '../kitaplik/secim_denetimi.dart';
import '../ortak/bolme.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../ses/kayit_hapi.dart';
import '../takvim/takvim_sayfasi.dart';
import '../veri/depo.dart';
import 'alt_menu.dart';
import 'ana_sayfa.dart';
import 'ekle_menusu.dart';
import 'sol_menu.dart';
import 'sekme.dart';

export 'sekme.dart';

/// Dört ana sekmeyi, alt menüyü ve + penceresini taşıyan ana iskelet.
class Kabuk extends StatefulWidget {
  Kabuk() : super(key: anahtar);

  static final anahtar = GlobalKey<KabukState>();

  static KabukState of(BuildContext context) =>
      context.findAncestorStateOfType<KabukState>()!;

  @override
  State<Kabuk> createState() => KabukState();
}

class KabukState extends State<Kabuk> {
  final _sayfa = PageController(initialPage: acilisSekmesi.index);
  Sekme _sekme = acilisSekmesi;
  Widget? _pencere;

  /// Kitaplıkta açık olan klasör; yeni sayfa için hazır seçenek olur.
  final ValueNotifier<String?> acikKlasor = ValueNotifier(null);

  /// Takvimde seçili gün; boşsa bugün. Yeni iş bu güne eklenir.
  final ValueNotifier<DateTime?> takvimGunu = ValueNotifier(null);

  /// Açık pencere geri tuşunu kendisi kullandıysa doğru döner.
  bool Function()? pencereGerisi;

  final secim = SecimDenetimi();

  final _bolme = GlobalKey<BolmeState>();
  BolmeState? get bolmeOku => _bolme.currentState;
  BolmeState get bolme => _bolme.currentState!;

  /// Bölmedeki sayfa değişince artar; liste açık olanı işaretler.
  final ValueNotifier<int> bolmeSayaci = ValueNotifier(0);

  /// Tablette Kitaplık'tan açılan sayfa bölmede durur: yatayda listenin
  /// yanında, dikeyde bütün ekranda. Döndürünce böylece yerini bulur.
  bool get bolmeli => _sekme == Sekme.kitaplik && context.duzenOku.tablet;

  /// Bu geçmişten açılacak sayfa bölmeye mi gelmeli?
  bool bolmedeAcilir(NavigatorState n) =>
      mounted &&
      bolmeli &&
      n == Navigator.of(context) &&
      (ModalRoute.of(context)?.isCurrent ?? false);

  /// Yatay tablette menünün kapladığı en ve Kitaplık listesinin bittiği yer.
  static const menuEni = 88.0;
  static const listeSonu = 494.0;

  Sekme get sekme => _sekme;

  /// Açık klasör; silinmiş ya da başka alanda kalmışsa boş.
  String? get gecerliKlasor {
    final d = context.depoOku;
    final yol = d.klasorYolu(acikKlasor.value);
    if (yol.isEmpty ||
        yol.last.alanId != d.alan.id ||
        yol.any((k) => k.silinme != null) ||
        (Kilit.ornek?.klasorSorulur(yol.last.id) ?? false)) {
      return null;
    }
    return yol.last.id;
  }

  /// Kilitli klasörse önce şifre sorar.
  Future<void> klasorAc(String? id) async {
    if (id != null && (Kilit.ornek?.klasorSorulur(id) ?? false)) {
      final ad = context.depoOku.klasorBul(id)?.ad;
      if (!await (Kilit.ornek!.sifreVar
          ? sifreSor(context, alt: '“{0}” kilitli'.trp([ad]))
          : sifreOlustur(context))) {
        return;
      }
      if (!mounted) return;
      Kilit.ornek!.klasorAcildi(id);
    }
    acikKlasor.value = id;
    sekmeSec(Sekme.kitaplik);
  }

  @override
  void initState() {
    super.initState();
    acikKlasor
      ..addListener(secim.bitir)
      ..addListener(() => Kilit.ornek?.yalnizYol(acikKlasor.value));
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
    // Kitaplık'tan çıkınca kilitli klasör yeniden kilitlenir.
    if (_sekme == Sekme.kitaplik) Kilit.ornek?.yalnizYol(null);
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
    bolmeSayaci.dispose();
    secim.dispose();
    super.dispose();
  }

  void _geri() {
    if (_pencere != null) {
      if (!(pencereGerisi?.call() ?? false)) pencereKapat();
      return;
    }
    if (secim.acik) return secim.bitir();
    if (_sekme == Sekme.kitaplik && (bolmeOku?.dolu ?? false)) {
      bolme.geri();
      return;
    }
    if (_sekme == Sekme.kitaplik && gecerliKlasor != null) {
      acikKlasor.value = context.depoOku.klasorBul(gecerliKlasor)?.ustId;
      return;
    }
    if (_sekme != Sekme.ana) return sekmeSec(Sekme.ana);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: PopScope(
        canPop: _pencere == null && _sekme == Sekme.ana,
        onPopInvokedWithResult: (cikti, _) {
          if (!cikti) _geri();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(builder: _govde),
        ),
      ),
    );
  }

  Widget _govde(BuildContext context, BoxConstraints k) {
    final r = context.renk;
    final m = MediaQuery.of(context);
    final altBosluk = m.padding.bottom + 20;
    final klavye = m.viewInsets.bottom;
    final yatay = context.duzen == Duzen.yatay;
    final kitaplikta = _sekme == Sekme.kitaplik;
    final dolu = bolmeOku?.dolu ?? false;
    final listeSagi = yatay && kitaplikta ? k.maxWidth - listeSonu : 0.0;
    void arti() =>
        _pencere == null ? pencereAc(const EkleMenusu()) : pencereKapat();
    final menu = AltMenu(
      dikey: yatay,
      sekme: _sekme,
      onSekme: sekmeSec,
      acik: _pencere != null,
      onArti: arti,
    );
    return Stack(
      children: [
        PositionedDirectional(
          start: yatay ? menuEni : 0,
          end: 0,
          top: 0,
          bottom: 0,
          // Bölme bütün ekranı kaplıyorsa altındaki liste okunmaz.
          child: ExcludeSemantics(
            excluding: !yatay && kitaplikta && dolu,
            child: UstPerde(
              child: PageView(
                controller: _sayfa,
                physics: const NeverScrollableScrollPhysics(),
                children: const [
                  _Canli(AnaSayfa()),
                  _Canli(KitaplikSayfasi()),
                  _Canli(GorevlerSayfasi()),
                  _Canli(TakvimSayfasi()),
                ],
              ),
            ),
          ),
        ),
        if (!yatay)
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: AltGecis(yukseklik: altBosluk + 84),
          ),
        if (yatay && kitaplikta)
          PositionedDirectional(
            start: listeSonu - 1,
            top: 0,
            bottom: 0,
            width: 1,
            child: ColoredBox(color: r.cizgi),
          ),
        // Tablet döndürülünce açık sayfa kaybolmaz: dikeyde bütün ekranı
        // kaplar, yatayda listenin yanına geçer.
        if (context.duzen.tablet || dolu)
          PositionedDirectional(
            key: const ValueKey('bolme'),
            start: yatay ? listeSonu : 0,
            end: 0,
            top: 0,
            bottom: 0,
            child: Offstage(
              offstage: !kitaplikta || (!yatay && !dolu),
              child: TickerMode(
                enabled: kitaplikta,
                child: ExcludeFocus(
                  excluding: !kitaplikta || (!yatay && !dolu),
                  child: Bolme(
                    key: _bolme,
                    bosalinca: () => setState(() {}),
                    degisince: () => setState(() => bolmeSayaci.value++),
                    bos: const _BosBolme(),
                  ),
                ),
              ),
            ),
          ),
        if (yatay) ...[
          PositionedDirectional(
            start: 25,
            top: m.padding.top + 10,
            child: Builder(
              builder: (context) => YuvarlakDugme(
                simge: S.kutucuk,
                etiket: 'Menü'.tr,
                boyut: 51,
                simgeBoyut: 27,
                onTap: () => solMenuAc(context, ust: m.padding.top + 70),
              ),
            ),
          ),
          _karartma(r),
          PositionedDirectional(
            start: 18,
            top: m.padding.top + 72,
            bottom: m.padding.bottom + 12,
            width: 66,
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: menu),
            ),
          ),
        ] else if (!(kitaplikta && dolu))
          _karartma(r),
        PositionedDirectional(
          start: yatay ? menuEni : 16,
          end: 16 + listeSagi,
          bottom: yatay ? altBosluk : altBosluk + 66 + 12,
          child: const Center(child: KayitHapi()),
        ),
        PositionedDirectional(
          start: yatay ? 98 : 12,
          end: 12,
          top: m.padding.top + 8,
          bottom: klavye > 0
              ? klavye + 8
              : yatay
              ? altBosluk
              : altBosluk + 66 + 16,
          child: _pencereYeri(yatay),
        ),
        if (yatay)
          PositionedDirectional(
            start: menuEni + 16,
            end: 16 + listeSagi,
            bottom: altBosluk,
            child: secim.acik
                ? SecimCubugu(secim, tumunuSec: _tumunuSec)
                : const SizedBox.shrink(),
          )
        else if (!(kitaplikta && dolu))
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: altBosluk,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => CamGecisi(gecis: a, child: c),
              child: secim.acik
                  ? SecimCubugu(secim, tumunuSec: _tumunuSec)
                  : menu,
            ),
          ),
      ],
    );
  }

  Widget _karartma(Renkler r) => Positioned.fill(
    child: IgnorePointer(
      ignoring: _pencere == null,
      child: Semantics(
        label: 'Kapat'.tr,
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

  Widget _pencereYeri(bool yatay) => IgnorePointer(
    ignoring: _pencere == null,
    child: Align(
      alignment: yatay ? const Alignment(-1, .35) : Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        reverseDuration: const Duration(milliseconds: 130),
        switchInCurve: const Cubic(.16, 1, .3, 1),
        layoutBuilder: (yeni, eski) => Stack(
          alignment: Alignment.bottomCenter,
          children: [...eski, ?yeni],
        ),
        transitionBuilder: (c, a) => CamGecisi(
          gecis: a,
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
    MediaQuery.paddingOf(context).bottom +
    (context.duzen == Duzen.yatay ? 28 : 110);

/// Bölmede açık sayfa yokken.
class _BosBolme extends StatelessWidget {
  const _BosBolme();

  @override
  Widget build(BuildContext context) => Center(
    child: BosYazi(
      simge: S.notKagidi,
      baslik: 'Açık sayfa yok'.tr,
      alt: 'Soldan bir sayfa seç'.tr,
    ),
  );
}
