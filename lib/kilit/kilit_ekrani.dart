import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kilit.dart';
import 'sifre_tuslari.dart';

/// Şifre soran ekran: parmak izi, şifre ve "Şifremi unuttum".
class KilitEkrani extends StatefulWidget {
  const KilitEkrani({
    super.key,
    required this.acildi,
    this.alt,
    this.cik,
    this.cikYazisi,
  });

  final VoidCallback acildi;
  final String? alt;

  /// Şifre girmeden çıkış yolu; uygulama kilidinde yoktur.
  final VoidCallback? cik;
  final String? cikYazisi;

  @override
  State<KilitEkrani> createState() => _KilitEkraniState();
}

class _KilitEkraniState extends State<KilitEkrani> with WidgetsBindingObserver {
  final _kilit = Kilit.ornek!;
  bool _parmakVar = false;
  bool _soruldu = false;

  /// Unutulan şifrenin yerine yenisi konuyor.
  bool _yeni = false;
  String? _uyari;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_hazirla());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _hazirla() async {
    if (!_kilit.parmakIzi) return;
    final v = await KilitKapisi.ornek.parmakVar();
    if (!mounted || !v) return;
    setState(() => _parmakVar = true);
    _kendiligindenSor();
  }

  /// Parmak izi penceresi yalnız uygulama öndeyken açılabilir.
  void _kendiligindenSor() {
    final s = WidgetsBinding.instance.lifecycleState;
    if (_soruldu || !_parmakVar || _yeni) return;
    if (s != null && s != AppLifecycleState.resumed) return;
    _soruldu = true;
    unawaited(_parmak());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _soruldu = false;
    if (state == AppLifecycleState.resumed) _kendiligindenSor();
  }

  Future<void> _parmak() async {
    final s = await KilitKapisi.ornek.parmak('{uygulama} kilidini aç'.tr);
    if (!mounted) return;
    if (s == 'tamam') return widget.acildi();
    if (s == 'cok') {
      setState(() => _uyari = 'Parmak izi çok denendi, şifreni gir'.tr);
    }
  }

  Future<String?> _dene(String s) async {
    switch (await _kilit.dene(s)) {
      case Deneme.dogru:
        widget.acildi();
        return null;
      case Deneme.yanlis:
        return 'Şifre yanlış'.tr;
      case Deneme.bekle:
        return '';
    }
  }

  Future<void> _unuttum() async {
    if (!await KilitKapisi.ornek.telefonKilidiVar()) {
      if (mounted) {
        setState(
          () => _uyari =
              'Telefonunda ekran kilidi yok, bu yüzden şifre sıfırlanamıyor'.tr,
        );
      }
      return;
    }
    if (await KilitKapisi.ornek.telefonKilidi('Yeni şifre koymak için'.tr) &&
        mounted) {
      setState(() => _yeni = true);
    }
  }

  @override
  Widget build(BuildContext context) => _Zemin(
    kapat: _yeni ? null : widget.cik,
    child: _yeni
        ? YeniSifre(
            bitti: (s) async {
              await _kilit.sifreKoy(s);
              widget.acildi();
            },
          )
        : SifreTuslari(
            baslik: 'Şifreni gir'.tr,
            alt: _uyari ?? widget.alt,
            hane: _kilit.hane,
            bekleme: () => _kilit.kalanBekleme,
            onTamam: _dene,
            onParmak: _parmakVar ? _parmak : null,
            altDugmeler: {
              'Şifremi unuttum'.tr: _unuttum,
              ?widget.cikYazisi: widget.cik ?? () {},
            },
          ),
  );
}

class _Zemin extends StatelessWidget {
  const _Zemin({required this.child, this.kapat});
  final Widget child;
  final VoidCallback? kapat;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: sistemCubugu(context.renk),
    child: Material(
      color: context.renk.zemin,
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: child,
              ),
            ),
            if (kapat != null)
              PositionedDirectional(
                start: 16,
                top: 10,
                child: YuvarlakDugme(
                  simge: S.geri,
                  etiket: 'Geri'.tr,
                  onTap: kapat!,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Yeni şifre: bir kez girilir, bir kez daha doğrulanır.
class YeniSifre extends StatefulWidget {
  const YeniSifre({super.key, required this.bitti});
  final Future<void> Function(String) bitti;

  @override
  State<YeniSifre> createState() => _YeniSifreState();
}

class _YeniSifreState extends State<YeniSifre> {
  String? _ilk;
  late int _hane = Kilit.ornek!.hane;

  @override
  Widget build(BuildContext context) => SifreTuslari(
    baslik: _ilk == null ? 'Yeni şifre'.tr : 'Şifreyi yeniden gir'.tr,
    alt: _ilk == null ? '{0} haneli bir şifre seç'.trp([_hane]) : null,
    hane: _hane,
    onTamam: (s) async {
      if (_ilk == null) {
        setState(() => _ilk = s);
        return null;
      }
      if (s != _ilk) {
        setState(() => _ilk = null);
        // Başlık değişince yazı silinmesin diye bir kare sonra döner.
        await Future<void>.delayed(const Duration(milliseconds: 60));
        return 'İki şifre aynı değildi, baştan gir'.tr;
      }
      await widget.bitti(s);
      return null;
    },
    altDugmeler: {
      if (_ilk == null)
        _hane == 4 ? '6 haneli yap'.tr : '4 haneli yap'.tr: () =>
            setState(() => _hane = _hane == 4 ? 6 : 4),
    },
  );
}

/// Bütün uygulamanın üstünü örten kilit. Arkadaki sayfalar durduğu yerde
/// bekler, çizilmez, okunmaz.
class KilitPerdesi extends StatelessWidget {
  const KilitPerdesi({super.key, required this.kilit, required this.child});
  final Kilit kilit;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: kilit,
    child: child,
    builder: (context, c) => Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: kilit.kapali,
          child: TickerMode(
            enabled: !kilit.kapali,
            child: ExcludeFocus(excluding: kilit.kapali, child: c!),
          ),
        ),
        if (kilit.kapali)
          KilitEkrani(
            acildi: kilit.ac,
            cik: kilit.sayfadanCikilabilir ? kilit.kilitliYerleriKapat : null,
            cikYazisi: kilit.sayfadanCikilabilir
                ? 'Kilitli sayfayı kapat'.tr
                : null,
          ),
      ],
    ),
  );
}

Future<bool> _ac(BuildContext context, Widget Function(BuildContext) f) async =>
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: f)) ??
    false;

/// Şifreyi sorar; doğru girilirse doğru döner.
Future<bool> sifreSor(BuildContext context, {String? alt}) => _ac(
  context,
  (c) => KilitEkrani(
    alt: alt,
    acildi: () => Navigator.of(c).pop(true),
    cik: () => Navigator.of(c).pop(false),
  ),
);

/// Yeni şifre koydurur. Telefonda ekran kilidi yoksa önce uyarır, çünkü
/// unutulan şifre o zaman sıfırlanamaz.
Future<bool> sifreOlustur(BuildContext context) async {
  if (!await KilitKapisi.ornek.telefonKilidiVar()) {
    if (!context.mounted) return false;
    final devam = await onayla(
      context,
      baslik: 'Telefonunda ekran kilidi yok'.tr,
      metin:
          'Şifreni unutursan kilitli notlarını açmanın yolu olmaz. Önce '
                  'telefonun ayarlarından ekran kilidi koyman daha güvenli.'
              .tr,
      evet: 'Yine de devam et'.tr,
      sil: false,
    );
    if (!devam) return false;
  }
  if (!context.mounted) return false;
  return _ac(
    context,
    (c) => _Zemin(
      kapat: () => Navigator.of(c).pop(false),
      child: YeniSifre(
        bitti: (s) async {
          await Kilit.ornek!.sifreKoy(s);
          if (c.mounted) Navigator.of(c).pop(true);
        },
      ),
    ),
  );
}

/// Seçilenlerde kilitli bir şey varsa şifre sorar. Açık klasörün içindekiler
/// için yeniden sormaz.
Future<bool> kilitGec(BuildContext context, Secim s, {String? alt}) async {
  final k = Kilit.ornek;
  if (k == null || !k.sorulur(s)) return true;
  // Yedekten gelen kilitli sayfanın bu telefonda şifresi henüz olmayabilir.
  return k.sifreVar ? sifreSor(context, alt: alt) : sifreOlustur(context);
}

/// Sayfa menüsündeki kilit satırı. Kilidi klasöründen gelen sayfada yoktur;
/// o klasörden kaldırılır.
String? kilitYazisi(BuildContext context, Sayfa s) {
  if (s.kilitli) return 'Kilidi kaldır'.tr;
  return context.depoOku.klasorKilitli(s.klasorId) ? null : 'Kilitle'.tr;
}

/// Kilitler ya da kilidi kaldırır; gerekirse önce şifre koydurur. [acik]
/// sayfanın kendi menüsünden: şifresi açılırken girilmiştir.
Future<void> kilidiDegistir(
  BuildContext context,
  Secim s,
  bool kilitle, {
  bool acik = false,
}) async {
  final depo = context.depoOku;
  final mesaj = ScaffoldMessenger.of(context);
  if (kilitle) {
    if (!Kilit.ornek!.sifreVar && !await sifreOlustur(context)) return;
  } else if (!acik && !await kilitGec(context, s)) {
    return;
  }
  await depo.kilitle(s, kilitle);
  bildirimGoster(mesaj, kilitle ? 'Kilitlendi'.tr : 'Kilidi kaldırıldı'.tr);
}
