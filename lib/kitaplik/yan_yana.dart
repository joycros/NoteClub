import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/bolme.dart';
import '../ortak/duzen.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kitaplik_parcalari.dart';
import 'sayfa_ac.dart';

const yanYanaSimgesi = SimgeVeri(
  'M5.500 4.500h13a2 2 0 012 2v11a2 2 0 01-2 2h-13a2 2 0 01-2-2v-11a2 2 0 012-2zM12 4.500v15',
  kalinlik: 1.700,
);
const tamEkranSimgesi = SimgeVeri(
  'M9 4.500H6.500a2 2 0 00-2 2V9M15 4.500h2.500a2 2 0 012 2V9M9 19.500H6.500a2 2 0 01-2-2V15M15 19.500h2.500a2 2 0 002-2V15',
  kalinlik: 1.700,
);

/// Tablette ⋯ menüsüne eklenen pencere işleri.
enum PencereIsi {
  tamEkran(tamEkranSimgesi, 'Tam ekran'),
  yanYana(yanYanaSimgesi, 'Yan yana aç');

  const PencereIsi(this.simge, this._ad);
  final SimgeVeri simge;
  final String _ad;
  String get ad => _ad.tr;
}

/// Bu sayfanın menüsünde görünecek pencere işleri; telefonda boştur.
List<PencereIsi> pencereIsleri(BuildContext context) {
  if (context.duzenOku != Duzen.yatay) return const [];
  if (context.findAncestorStateOfType<_YanYanaState>() != null) return const [];
  return [
    if (Bolme.of(context) != null) PencereIsi.tamEkran,
    PencereIsi.yanYana,
  ];
}

/// Sayfa kaydedildikten sonra çağrılır; sayfa bulunduğu yerde kapanıp
/// istenen biçimde yeniden açılır.
Future<void> pencereIsiYap(
  BuildContext context,
  PencereIsi is_,
  String id,
) async {
  final depo = context.depoOku;
  final kok = Navigator.of(context, rootNavigator: true);
  final yol = Navigator.of(context);
  final s = depo.sayfa(id);
  if (s == null) return;
  if (is_ == PencereIsi.tamEkran) {
    yol.pop();
    await kok.push(sayfaYolu(s));
    return;
  }
  final d = await altPencere<Sayfa>(context, icerik: (_) => _SayfaSec(id));
  if (d == null || !yol.mounted || !context.mounted) return;
  final secim = Secim(sayfalar: {d.id});
  if (!await kilitGec(
    context,
    secim,
    alt: '“{0}” kilitli'.trp([d.gorunenAd]),
  )) {
    return;
  }
  if (!yol.mounted) return;
  acikSayfayiKapat(d.id);
  yol.pop();
  await depo.sayfaAcildi(d.id);
  // Çizim solda, not sağda durur.
  bool cizim(Sayfa x) => x.tur == SayfaTuru.cizim || x.tur == SayfaTuru.pdf;
  final sola = cizim(s) || !cizim(d);
  await kok.push(YanYana.yol(sola ? s : d, sola ? d : s));
}

/// İki sayfa yan yana. Biri kapanınca diğeri bütün ekranı kaplar.
class YanYana extends StatefulWidget {
  const YanYana(this.sol, this.sag, {super.key});
  final Sayfa sol;
  final Sayfa sag;

  static Route<void> yol(Sayfa sol, Sayfa sag) =>
      MaterialPageRoute(builder: (_) => YanYana(sol, sag));

  @override
  State<YanYana> createState() => _YanYanaState();
}

class _YanYanaState extends State<YanYana> {
  final _a = [GlobalKey<BolmeState>(), GlobalKey<BolmeState>()];
  final _acik = [true, true];
  double _oran = .5;

  /// Son dokunulan bölme; geri tuşu onu kapatır.
  int _son = 1;

  void _kapandi(int i) {
    if (!mounted) return;
    setState(() => _acik[i] = false);
    if (_acik.contains(true)) {
      _son = _acik.indexOf(true);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_acik.contains(true),
    onPopInvokedWithResult: (cikti, _) {
      if (!cikti) _a[_son].currentState?.geri();
    },
    child: Scaffold(
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(builder: _govde),
    ),
  );

  Widget _govde(BuildContext context, BoxConstraints k) {
    final yatay = k.maxWidth >= k.maxHeight;
    final ikisi = !_acik.contains(false), m = MediaQuery.of(context);
    const ara = 5.0;
    // Dikeyde klavye alttaki sayfayı örtmesin diye ikisi birden kısalır.
    final klavye = yatay ? 0.0 : m.viewInsets.bottom;
    final boy = (yatay ? k.maxWidth : k.maxHeight - klavye) - ara;
    final ilk = (boy * _oran).roundToDouble();

    Widget bolme(int i) => Listener(
      onPointerDown: (_) => _son = i,
      child: MediaQuery(
        data: yatay || !ikisi
            ? m
            : m.copyWith(
                viewInsets: EdgeInsets.zero,
                padding: i == 0
                    ? m.padding.copyWith(bottom: 0)
                    : m.padding.copyWith(top: 0),
              ),
        child: Bolme(
          key: _a[i],
          ilk: () => sayfaYolu(i == 0 ? widget.sol : widget.sag),
          bosalinca: () => _kapandi(i),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: ikisi ? klavye : 0),
      child: Flex(
        direction: yatay ? Axis.horizontal : Axis.vertical,
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i == 1 && ikisi) _ayrac(context, yatay, boy, ara),
            if (_acik[i])
              ikisi
                  ? SizedBox(
                      width: yatay ? (i == 0 ? ilk : boy - ilk) : null,
                      height: yatay ? null : (i == 0 ? ilk : boy - ilk),
                      child: bolme(i),
                    )
                  : Expanded(child: bolme(i)),
          ],
        ],
      ),
    );
  }

  /// İki sayfanın arası; sürüklenerek genişlikler değişir.
  Widget _ayrac(BuildContext context, bool yatay, double boy, double ara) {
    void tasi(double d) =>
        setState(() => _oran = (_oran + d / boy).clamp(.3, .7));
    return Semantics(
      label: 'Sayfaların genişliğini ayarla'.tr,
      onIncrease: () => tasi(boy * .1),
      onDecrease: () => tasi(-boy * .1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: yatay
            ? (d) => tasi(
                Directionality.of(context) == TextDirection.rtl
                    ? -d.delta.dx
                    : d.delta.dx,
              )
            : null,
        onVerticalDragUpdate: yatay ? null : (d) => tasi(d.delta.dy),
        onDoubleTap: () => setState(() => _oran = .5),
        child: SizedBox(
          width: yatay ? ara : null,
          height: yatay ? null : ara,
          child: ColoredBox(
            color: context.renk.koyu
                ? const Color(0xFF000000)
                : const Color(0xFFD9D9DD),
            child: Center(
              child: OverflowBox(
                maxWidth: 60,
                maxHeight: 60,
                child: Container(
                  width: yatay ? 5 : 60,
                  height: yatay ? 60 : 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8E8E93),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yanda açılacak sayfayı seçtirir.
class _SayfaSec extends StatefulWidget {
  const _SayfaSec(this.haric);
  final String haric;

  @override
  State<_SayfaSec> createState() => _SayfaSecState();
}

class _SayfaSecState extends State<_SayfaSec> {
  final _yazi = TextEditingController();

  @override
  void dispose() {
    _yazi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final depo = context.depo, aranan = _yazi.text.trim();
    final l = [
      for (final s
          in aranan.isEmpty ? depo.sayfalar : depo.ara(aranan).sayfalar)
        if (s.id != widget.haric && !s.yabanci) s,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: PencereBasligi('Yanında ne açılsın?'.tr),
          ),
          const SizedBox(height: 12),
          YaziKutusu(
            denetleyici: _yazi,
            ipucu: 'Sayfa ara'.tr,
            degisince: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          if (l.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                aranan.isEmpty ? 'Başka sayfan yok'.tr : 'Sayfa bulunamadı'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: context.renk.ikincil),
              ),
            ),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: l.length,
                itemBuilder: (_, i) => SayfaSatiri(
                  l[i],
                  altYazi: TextSpan(
                    text: depo.yolYazisi(l[i].alanId, l[i].klasorId),
                  ),
                  onTap: () => Navigator.pop(context, l[i]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
