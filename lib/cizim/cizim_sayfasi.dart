import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../dil/dil.dart';
import '../kitaplik/ad_penceresi.dart';
import '../kilit/kilit_ekrani.dart';
import '../kitaplik/kitaplik_islemleri.dart';
import '../kitaplik/sil_onayi.dart';
import '../kitaplik/yan_yana.dart';
import '../notlar/not_menusu.dart';
import '../ortak/duzen.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/resim_goster.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'arac_kutusu.dart';
import 'cetvel.dart';
import 'cizim_alani.dart';
import 'cizim_araclari.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'cizim_denetimi.dart';
import 'cizim_kodu.dart';
import 'cizim_menusu.dart';
import 'cizim_paylas.dart';
import 'cizim_seridi.dart';
import 'kagit.dart';
import 'kagit_penceresi.dart';
import 'murekkep.dart';
import 'ogeler.dart';
import 'sayfalar_penceresi.dart';
import 'serit_duzeni.dart';
import 'yazi_penceresi.dart';

/// Çizim sayfası. Notun içindeki çizim de aynı ekranda açılır; o zaman
/// [cizimId] sayfanınkinden farklıdır.
class CizimSayfasi extends StatefulWidget {
  const CizimSayfasi({
    super.key,
    required this.id,
    String? cizimId,
    this.yeni = false,
  }) : cizimId = cizimId ?? id;

  final String id;
  final String cizimId;
  final bool yeni;

  bool get gomulu => id != cizimId;

  /// Notun içindeki çizimden dönünce: çizim boş kaldıysa doğru döner.
  static Route<bool> yol(String id, {String? cizimId, bool yeni = false}) =>
      MaterialPageRoute(
        builder: (_) => CizimSayfasi(id: id, cizimId: cizimId, yeni: yeni),
      );

  @override
  State<CizimSayfasi> createState() => _CizimSayfasiState();
}

enum _Panel { arac, ekle }

enum _HapYeri { cubuk, ust, alt }

class _CizimSayfasiState extends State<CizimSayfasi>
    with WidgetsBindingObserver {
  late final Depo _depo = context.depoOku;
  late final _resimler = ResimBellegi(_depo.dosyalar);
  final _cetvel = Cetvel();
  CizimDenetimi? _d;
  Sayfa? get _sayfa => _depo.sayfa(widget.id);

  /// En son yazılan belge; ondan farklı kâğıtlar yazılacak demektir.
  CizimBelgesi? _yazili;

  /// Sayfa olduğu yerde sabit mi? Kaydedilmez: sayfa hep baştan açıldığı için
  /// kilitli açılan bir PDF ilk sayfasında takılı kalırdı.
  bool _kilitli = false;

  /// Sayfaya bakılıyor, elde araç yok: parmak kaydırır, ekran kalemi çizer.
  /// PDF ve üstünde çizim olan sayfa hep böyle açılır ki kaydırırken
  /// yanlışlıkla çizilmesin; boş çizim kalem elde açılır.
  late bool _okuma = _pdf;

  /// Gezinme düğmesi açık: [_okuma]dan farkı, ekran kaleminin de çizmemesi.
  bool _gezinme = false;

  /// Araç seçilmeden kilitlenmişti; kilit açılınca yine seçimsiz kalınır.
  bool _kilittenOnceOkuma = false;
  Timer? _kayitSaati;
  Future<void>? _suren;
  bool _yazilamadi = false;
  bool _bitti = false;

  _Panel? _panel;
  String _balon = '';
  bool _balonVurgu = false;
  bool _balonAcik = false;
  Timer? _balonSaati;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ac();
  }

  Future<void> _ac() async {
    final koyu = Theme.of(
      Navigator.of(context, rootNavigator: true).context,
    ).brightness;
    final yoksa = Kagit(
      renk: koyu == Brightness.dark ? KagitRengi.koyu : KagitRengi.beyaz,
    );
    final k = await _depo.cizimOku(widget.cizimId);
    if (!mounted) return;
    final b = k == null
        ? CizimBelgesi.yeni(yoksa)
        : CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: yoksa);
    final d = CizimDenetimi(b, AracAyarlari.oku(_depo));
    _okuma = _pdf || !b.bos;
    if (_okuma) _kalemiHazirla(d);
    d.addListener(_degisti);
    if (b.sayfalar.any((s) => s.ogeler.any((o) => o is BilinmeyenOge))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bilgi('Bir kısmı daha yeni sürümden; görünmüyor ama duruyor'.tr);
        }
      });
    }
    setState(() {
      _d = d;
      if (k != null) {
        _yazili = b;
      }
    });
  }

  // Kayıt

  bool get _pdf => !widget.gomulu && _sayfa?.tur == SayfaTuru.pdf;

  bool get _kirli {
    final d = _d;
    if (d == null) return false;
    if (_yazili == null) return d.geriVar || d.ileriVar;
    return !identical(d.belge, _yazili);
  }

  void _degisti() {
    if (mounted) setState(() {});
    if (!_kirli || _bitti) return;
    // Hiç durmadan çizilse de en geç bir saniyede bir yazılır.
    _kayitSaati ??= Timer(const Duration(milliseconds: 900), _kaydet);
  }

  Future<void> _kaydet() async {
    _kayitSaati?.cancel();
    _kayitSaati = null;
    if (_suren != null) await _suren;
    if (!_kirli || _bitti) return;
    final is_ = _suren = _yaz();
    await is_;
    _suren = null;
  }

  Future<void> _yaz() async {
    final d = _d!, b = d.belge;
    final eski = {
      for (final s in _yazili?.sayfalar ?? const <CizimSayfa>[]) s.id: s,
    };
    final degisen = <String, Uint8List>{
      for (final s in b.sayfalar)
        if (!identical(eski[s.id]?.ogeler, s.ogeler))
          s.id: ogeleriYaz(s.ogeler),
    };
    try {
      await _depo.cizimKaydet(
        widget.cizimId,
        sayfaId: widget.id,
        yapi: b.yapi(),
        degisen: degisen,
        kalan: [for (final s in b.sayfalar) s.id],
        ozet: widget.gomulu ? null : b.ozet,
      );
      _yazili = b;
      if (_pdf && _sayfa?.ek['sayfa'] != b.sayfalar.length) {
        await _depo.sayfaKaydet(widget.id, ek: {'sayfa': b.sayfalar.length});
      }
      if (mounted && _yazilamadi) setState(() => _yazilamadi = false);
    } on Object catch (hata) {
      // Çizim bellekte durur; yer açılınca kendiliğinden yazılır.
      if (!kayitHatasi(hata)) rethrow;
      if (!mounted) return;
      _kayitSaati = Timer(const Duration(seconds: 4), _kaydet);
      if (!_yazilamadi) {
        setState(() => _yazilamadi = true);
        bildir(context, kayitHatasiYazisi);
      }
    }
  }

  void _aracYaz() => unawaited(_d!.araclar.yaz(_depo));

  Future<void> _cik() async {
    await _kaydet();
    if (!mounted) return;
    if (_yazilamadi) {
      final evet = await onayla(
        context,
        baslik: 'Kaydedilmeden çıkılsın mı?'.tr,
        metin:
            'Telefonda yer kalmamış olabilir. Çıkarsan son çizdiklerin '
                    'kaybolur.'
                .tr,
        evet: 'Yine de çık'.tr,
      );
      if (!evet || !mounted) return;
    }
    Navigator.of(context).pop(_d?.belge.bos ?? true);
  }

  /// Hiç dokunulmamış yeni çizim listede yer tutmasın.
  Future<void> _kapat() async {
    final d = _d;
    if (_bitti || d == null) return;
    await _suren;
    if (!widget.gomulu &&
        widget.yeni &&
        d.belge.bos &&
        (_sayfa?.baslik ?? '').isEmpty) {
      _bitti = true;
      _kayitSaati?.cancel();
      await _depo.sayfaYokEt(widget.id);
      return;
    }
    await _kaydet();
    _bitti = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_kaydet());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _balonSaati?.cancel();
    final d = _d;
    d?.removeListener(_degisti);
    unawaited(_kapat().whenComplete(() => d?.dispose()));
    _resimler.dispose();
    _renkAlma.dispose();
    super.dispose();
  }

  // Balon ve paneller

  void _bilgi(String metin, {bool vurgulu = false}) {
    _balonSaati?.cancel();
    setState(() {
      _balon = metin;
      _balonVurgu = vurgulu;
      _balonAcik = true;
    });
    _balonSaati = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _balonAcik = false);
    });
  }

  bool _panelKapat() {
    if (_panel == null) return false;
    setState(() => _panel = null);
    return true;
  }

  void _aracaDokun(Arac a) {
    final d = _d!;
    if (d.araclar.arac == a && !_okuma) {
      setState(() => _panel = _panel == _Panel.arac ? null : _Panel.arac);
      return;
    }
    if (d.araclar.arac != a) d.aracSec(a);
    setState(() {
      _okuma = _gezinme = _kilittenOnceOkuma = false;
      _panel = null;
    });
    _aracYaz();
  }

  /// Hiçbir araç seçili görünmezken ekran kalemi silgi ya da kement gibi
  /// davranmasın: değince yazar.
  void _kalemiHazirla(CizimDenetimi d) {
    final a = d.araclar.arac;
    if (a != Arac.kalem && a != Arac.fosforlu) d.araclar.arac = Arac.kalem;
  }

  /// Gezinme açılınca araç bırakılır, sayfa kilidi de kalkar: kilitli sayfa
  /// kaymaz. Bir daha dokununca kapanır, hiçbir araç seçili kalmaz.
  void _gezinmeyeDokun() {
    _d!.secimiBirak();
    _kalemiHazirla(_d!);
    setState(() {
      _panel = null;
      _kilitli = _kilittenOnceOkuma = false;
      _okuma = true;
      _gezinme = !_gezinme;
    });
    _bilgi(
      _gezinme ? 'Gezinme açık, hiçbir şey çizilmez'.tr : 'Gezinme kapandı'.tr,
    );
  }

  void _cetveleDokun() {
    final d = _d!;
    setState(() {
      _panel = null;
      _cetvel.acik ? _cetvel.acik = false : _cetvel.ac(d.gorunum.alan);
    });
    d.canli.ver();
    _bilgi(
      _cetvel.acik ? 'Cetvelin kenarına yakın çiz'.tr : 'Cetvel kapandı'.tr,
    );
  }

  void _kilideDokun() {
    final oku = _kilitli && (_pdf || _kilittenOnceOkuma);
    // Okumaya dönülüyorsa seçim elde kalmaz.
    if (oku) {
      _d!.secimiBirak();
      _kalemiHazirla(_d!);
    }
    setState(() {
      _panel = null;
      _kilittenOnceOkuma = !_kilitli && _okuma;
      _kilitli = !_kilitli;
      // Sabit sayfada parmağa kalan tek iş çizmektir.
      _okuma = oku;
      _gezinme = false;
    });
    _bilgi(_kilitli ? 'Sayfa kilitlendi, çizebilirsin'.tr : 'Kilit açıldı'.tr);
  }

  /// Gizlenen araç elde kalmaz: kaleme dönülür, cetvel kalkar, kilit açılır.
  Future<void> _seridiDuzenle() async {
    _panelKapat();
    final d = _d!;
    await seridiDuzenle(context, d.araclar, () {
      d.ayarDegisti();
      _aracYaz();
    });
    if (!mounted) return;
    final l = seritteki(d.araclar);
    if (!l.any((x) => x.arac == d.araclar.arac)) {
      d.aracSec(Arac.kalem);
      _aracYaz();
    }
    setState(() {
      if (!l.contains(SeritAraci.cetvel)) _cetvel.acik = false;
      if (_kilitli && !l.contains(SeritAraci.kilit)) {
        _okuma = _pdf || _kilittenOnceOkuma;
        _kilitli = _kilittenOnceOkuma = false;
      }
    });
    d.canli.ver();
  }

  final _renkAlma = ValueNotifier<ValueChanged<int>?>(null);

  /// Kutu kapanır, kâğıttan alınan renkle geri açılır.
  void _renkAl(ValueChanged<int> al) {
    final d = _d!;
    setState(() => _panel = null);
    _bilgi('Renk almak için kâğıda dokun'.tr);
    _renkAlma.value = (c) {
      _renkAlma.value = null;
      al(c);
      d.ayarDegisti();
      _aracYaz();
      if (mounted) setState(() => _panel = _Panel.arac);
    };
  }

  // Ekleme

  /// Yeni öğe ekranda görünen yerin ortasına gelir.
  (String, Offset, Size) _orta() {
    final g = _d!.gorunum, i = g.ortadaki, s = _d!.belge.sayfalar[i];
    final o = g.belgeye(g.alan.center(Offset.zero)) - g.yerler[i].topLeft;
    return (
      s.id,
      Offset(
        o.dx.clamp(60, s.boyut.width - 60),
        o.dy.clamp(60, s.boyut.height - 60),
      ),
      s.boyut,
    );
  }

  void _secimeGec(String sayfaId, List<Oge> l) {
    final d = _d!;
    if (l.isEmpty) return;
    setState(() => _okuma = _gezinme = _kilittenOnceOkuma = false);
    d
      ..aracSec(Arac.sec)
      ..ogeEkle(sayfaId, l)
      ..sec(sayfaId, l);
  }

  Future<void> _resimEkle() async {
    setState(() => _panel = null);
    try {
      final l = await ImagePicker().pickMultiImage(
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (!mounted || l.isEmpty) return;
      final (sayfa, orta, kagit) = _orta();
      final yeni = <Oge>[];
      for (final (i, x) in l.indexed) {
        final f = File(x.path);
        final b = await resimBoyutu(f);
        final ad = await _depo.dosyalar.ekle(f);
        var en = kagit.width * .6;
        var boy = en * b.height / b.width;
        final enCok = kagit.height * .6;
        if (boy > enCok) {
          en *= enCok / boy;
          boy = enCok;
        }
        yeni.add(
          ResimOge(
            dosya: ad,
            merkez: orta + Offset(14.0 * (i % 8), 14.0 * (i % 8)),
            en: en,
            boy: boy,
          ),
        );
      }
      if (mounted) _secimeGec(sayfa, yeni);
    } on Object catch (hata, iz) {
      debugPrint('Resim eklenemedi: $hata\n$iz');
      if (mounted) {
        bildir(
          context,
          kayitHatasi(hata) ? kayitHatasiYazisi : 'Resim eklenemedi'.tr,
        );
      }
    }
  }

  Future<void> _yaziEkle() async {
    setState(() => _panel = null);
    final (sayfa, orta, _) = _orta();
    final y = await yaziSor(context);
    if (y == null || y.isEmpty || !mounted) return;
    _secimeGec(sayfa, [
      YaziOge(
        metin: y,
        renk: Murekkep.ana,
        boyut: 20,
        merkez: orta,
        enFazla: 340,
      ),
    ]);
  }

  Future<void> _yaziDuzenle(YaziOge o) async {
    final d = _d!, sayfa = d.secimSayfasi;
    if (sayfa == null) return;
    final y = await yaziSor(context, ilk: o.metin);
    if (y == null || y == o.metin || !mounted) return;
    d.secimiBirak();
    final yeni = [if (y.isNotEmpty) o.degistir(metin: y)];
    d
      ..ogeDegistir(sayfa, {o: yeni})
      ..sec(sayfa, yeni);
  }

  void _sayfaEkle({bool sonda = false}) {
    final d = _d!;
    setState(() => _panel = null);
    final i = d.sayfaEkle(sonra: sonda ? d.belge.sayfalar.length - 1 : null);
    d.gorunum.sayfayaGit(i);
  }

  // Menü

  Future<void> _menu() async {
    final d = _d!, s = _sayfa;
    if (s == null) return;
    d.secimiBirak();
    setState(() => _panel = null);
    final is_ = await cizimMenusu(
      context,
      s,
      gomulu: widget.gomulu,
      kagit: d.belge.sayfalar[d.gorunum.ortadaki].arka == null,
      parmakla: d.araclar.parmakCizer,
      ust: MediaQuery.paddingOf(context).top + 64,
    );
    if (is_ == null || !mounted) return;
    await _kaydet();
    if (!mounted) return;
    final secim = Secim(sayfalar: {widget.id});
    switch (is_) {
      case CizimIsi.tamEkran || CizimIsi.yanYana:
        await pencereIsiYap(context, is_.pencere!, widget.id);
        return;
      case CizimIsi.kagit:
        final i = d.gorunum.ortadaki;
        d.isBasla();
        await kagitSec(
          context,
          ilk: d.belge.sayfalar[i].kagit,
          degisti: (k) => d.kagitYaz(i, k),
        );
        d.isBitir();
      case CizimIsi.sayfalar:
        await sayfalariGoster(context, d, _resimler);
      case CizimIsi.parmak:
        d.araclar.parmakla = !d.araclar.parmakCizer;
        if (d.araclar.parmakCizer) _okuma = _gezinme = false;
        d.ayarDegisti();
        _aracYaz();
        _bilgi(
          d.araclar.parmakCizer
              ? 'Parmak da çiziyor'.tr
              : 'Parmak yalnız kaydırıyor'.tr,
        );
      case CizimIsi.simge:
        await sayfaSimgesiSec(context, widget.id);
      case CizimIsi.sabitle:
        await _depo.sayfaSabitle(widget.id, !s.sabit);
        if (mounted) {
          bildir(
            context,
            s.sabit ? 'Sabitleme kaldırıldı'.tr : 'Sabitlendi'.tr,
          );
        }
      case CizimIsi.tasi:
        await secimiTasi(context, secim, acik: true);
      case CizimIsi.kilit:
        await kilidiDegistir(context, secim, !s.kilitli, acik: true);
      case CizimIsi.paylas:
        await cizimiPaylas(
          context,
          d.belge,
          _resimler,
          ad: s.gorunenAd,
          sayfa: d.gorunum.ortadaki,
          ozgun: _pdf ? _ozgunPdf(d.belge) : null,
        );
      case CizimIsi.yazdir:
        await cizimiYazdir(context, d.belge, _resimler, ad: s.gorunenAd);
      case CizimIsi.kopyala:
        // Hiç yazılmamış boş çizimin kopyası da kâğıdıyla olsun.
        await secimiKopyala(context, secim);
      case CizimIsi.sil:
        await _sil();
    }
    if (mounted) setState(() {});
  }

  /// Üstüne yazılmamış, telefondan alındığı haliyle PDF.
  File? _ozgunPdf(CizimBelgesi b) {
    final a = b.sayfalar.map((s) => s.arka).nonNulls.firstOrNull;
    return a == null ? null : _depo.dosyalar.dosya(a.dosya);
  }

  Future<void> _sil() async {
    final depo = _depo, id = widget.id;
    final mesaj = ScaffoldMessenger.of(context);
    if (!await copeOnayi(context, Secim(sayfalar: {id}))) return;
    await depo.sayfaSil(id);
    if (!mounted) return;
    Navigator.of(context).pop();
    bildirimGoster(
      mesaj,
      _pdf ? 'PDF çöpe atıldı'.tr : 'Çizim çöpe atıldı'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => depo.sayfaGeriGetir(id),
    );
  }

  Future<void> _adDegistir() async {
    if (widget.gomulu) return;
    _panelKapat();
    final y = await adSor(
      context,
      baslik: _pdf ? 'PDF\'in adı'.tr : 'Çizimin adı'.tr,
      ilk: _sayfa?.baslik ?? '',
      ipucu: 'Ad'.tr,
    );
    if (y == null || !mounted) return;
    await _depo.sayfaKaydet(widget.id, baslik: y.trim());
    if (mounted) setState(() {});
  }

  // Görünüm

  @override
  Widget build(BuildContext context) {
    final r = context.renk, d = _d, y = _hapYeri(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (cikti, _) {
          if (cikti) return;
          if (_renkAlma.value != null) {
            _renkAlma.value = null;
            return;
          }
          if (_panelKapat()) return;
          _cik();
        },
        child: SoldanSaga(
          child: _KagitlaAyniTon(
            d: d,
            child: Scaffold(
              resizeToAvoidBottomInset: false,
              body: Column(
                children: [
                  if (y == _HapYeri.cubuk && d != null)
                    Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        _ustCubuk(r, d, ortaBos: true),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: SizedBox(
                            width: CizimSeridi.hapEni,
                            child: _serit(d, hap: true),
                          ),
                        ),
                      ],
                    )
                  else
                    _ustCubuk(r, d),
                  Expanded(
                    child: d == null
                        ? const SizedBox.expand()
                        : Stack(
                            children: [
                              Positioned.fill(
                                child: CizimAlani(
                                  denetim: d,
                                  resimler: _resimler,
                                  kilitli: _kilitli,
                                  okuma: _okuma,
                                  gezinme: _gezinme,
                                  ustPay: y == _HapYeri.ust
                                      ? 12 + CizimSeridi.hapBoyu
                                      : 0,
                                  altPay: y == _HapYeri.alt
                                      ? MediaQuery.paddingOf(context).bottom +
                                            20 +
                                            CizimSeridi.hapBoyu
                                      : 0,
                                  cetvel: _cetvel,
                                  bildir: _bilgi,
                                  dokunuldu: _panelKapat,
                                  sayfaEkle: () => _sayfaEkle(sonda: true),
                                  yaziDuzenle: _yaziDuzenle,
                                  ayarYaz: _aracYaz,
                                  renkAlma: _renkAlma,
                                ),
                              ),
                              _balonCiz(r, y),
                              if (y != null && y != _HapYeri.cubuk)
                                _hapCiz(d, y),
                              _panelCiz(d, y),
                            ],
                          ),
                  ),
                  if (y == null) ...[
                    if (d != null) _serit(d),
                    Container(
                      height: MediaQuery.paddingOf(context).bottom,
                      color: r.panel,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _balonCiz(Renkler r, _HapYeri? y) => Positioned(
    // PDF'in sağ üstündeki sayfa sayısının altında durur.
    top:
        (y == _HapYeri.ust ? 82 : 14) +
        (_pdf && (_d?.belge.sayfalar.length ?? 0) > 1 ? 40 : 0),
    left: 0,
    right: 0,
    child: IgnorePointer(
      child: AnimatedOpacity(
        opacity: _balonAcik ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: _balonVurgu ? const Color(0xFF5B8DF5) : r.baloncuk,
                borderRadius: BorderRadius.circular(17),
                boxShadow: [BoxShadow(color: r.golge, blurRadius: 12)],
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  _balon,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _balonVurgu ? Colors.white : r.yazi,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Tablette araç hapının yeri: geniş ekranda üst çubuğun ortasında, dikeyde
  /// onun hemen altında, yan yana bölmede altta.
  _HapYeri? _hapYeri(BuildContext context) {
    if (!context.duzen.tablet) return null;
    final en = MediaQuery.sizeOf(context).width;
    if (en >= 1080) return _HapYeri.cubuk;
    return context.duzen == Duzen.dikey ? _HapYeri.ust : _HapYeri.alt;
  }

  Widget _serit(CizimDenetimi d, {bool hap = false}) => CizimSeridi(
    hap: hap,
    araclar: d.araclar,
    cetvel: _cetvel.acik,
    kilitli: _kilitli,
    ekle: () =>
        setState(() => _panel = _panel == _Panel.ekle ? null : _Panel.ekle),
    arac: _aracaDokun,
    cetvelDegis: _cetveleDokun,
    kilitDegis: _kilideDokun,
    gez: _gezinmeyeDokun,
    gezinme: _gezinme,
    okuma: _okuma,
    duzenle: _seridiDuzenle,
  );

  /// Yüzen araç hapı.
  Widget _hapCiz(CizimDenetimi d, _HapYeri y) {
    final en = MediaQuery.sizeOf(context).width;
    return Positioned(
      left: 16,
      right: 16,
      top: y == _HapYeri.ust ? 12 : null,
      bottom: y == _HapYeri.alt
          ? MediaQuery.paddingOf(context).bottom + 20
          : null,
      child: Center(
        child: SizedBox(
          width: math.min(CizimSeridi.hapEni, en - 32),
          child: _serit(d, hap: true),
        ),
      ),
    );
  }

  Widget _panelCiz(CizimDenetimi d, _HapYeri? y) {
    if (y == null) {
      return _panelYeri(
        d,
        sol: 0,
        sag: 0,
        ust: 8,
        alt: 16,
        yer: Alignment.bottomCenter,
      );
    }
    // Kutu, açan düğmenin yanında durur.
    final en = MediaQuery.sizeOf(context).width;
    final hap = math.min(CizimSeridi.hapEni, en - 32);
    final x =
        (en - hap) / 2 +
        CizimSeridi.aracYeri(d.araclar, ekle: _panel == _Panel.ekle);
    return _panelYeri(
      d,
      sol: (x - (y == _HapYeri.ust ? 22 : 108)).clamp(
        16,
        math.max(16, en - 306 - 16),
      ),
      ust: switch (y) {
        _HapYeri.cubuk => 14,
        _HapYeri.ust => 12 + CizimSeridi.hapBoyu + 12,
        _HapYeri.alt => 8,
      },
      alt: y == _HapYeri.alt
          ? MediaQuery.paddingOf(context).bottom + 20 + CizimSeridi.hapBoyu + 12
          : 16,
      yer: y == _HapYeri.alt ? Alignment.bottomLeft : Alignment.topLeft,
    );
  }

  Widget _panelYeri(
    CizimDenetimi d, {
    required double sol,
    double? sag,
    required double ust,
    required double alt,
    required Alignment yer,
  }) => Positioned(
    left: sol,
    right: sag,
    bottom: alt,
    top: ust,
    child: Align(
      alignment: yer,
      child: DilinYonu(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          reverseDuration: const Duration(milliseconds: 140),
          switchInCurve: const Cubic(.16, 1, .3, 1),
          transitionBuilder: (w, a) => CamGecisi(
            gecis: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .05),
                end: Offset.zero,
              ).animate(a),
              child: w,
            ),
          ),
          child: switch (_panel) {
            null => const SizedBox.shrink(),
            _Panel.arac => SingleChildScrollView(
              key: ValueKey(d.araclar.arac),
              child: AracKutusu(
                araclar: d.araclar,
                degisti: () {
                  d.ayarDegisti();
                  _aracYaz();
                },
                kapat: _panelKapat,
                hepsiniSil: () {
                  final i = d.gorunum.ortadaki;
                  final bos = d.belge.sayfalar[i].bos;
                  d.sayfayiBosalt(i);
                  _panelKapat();
                  _bilgi(
                    bos
                        ? 'Sayfa zaten boş'.tr
                        : 'Hepsi silindi, geri al ile dönebilirsin'.tr,
                  );
                },
                bildir: _bilgi,
                damlalik: _renkAl,
              ),
            ),
            _Panel.ekle => CizimEkleKutusu(
              key: const ValueKey('ekle'),
              resim: _resimEkle,
              yazi: _yaziEkle,
              sayfa: _sayfaEkle,
            ),
          },
        ),
      ),
    ),
  );

  Widget _ustCubuk(Renkler r, CizimDenetimi? d, {bool ortaBos = false}) {
    final s = _sayfa;
    final sagBosluk = ortaBos
        ? MediaQuery.sizeOf(context).width / 2 +
              CizimSeridi.hapEni / 2 +
              14 -
              170
        : 0.0;
    Widget dugme(SimgeVeri i, String ad, bool acik, VoidCallback f) => Dokun(
      etiket: ad,
      onTap: acik ? f : null,
      child: SizedBox(
        width: 44,
        height: 46,
        child: Center(
          child: Simge(i, renk: r.yazi.withValues(alpha: acik ? 1 : .35)),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.paddingOf(context).top + 10,
        12,
        10,
      ),
      child: Row(
        children: [
          YuvarlakDugme(
            simge: S.geri,
            etiket: 'Geri'.tr,
            onTap: () {
              _panelKapat();
              _cik();
            },
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Dokun(
              etiket: widget.gomulu
                  ? 'Notun içindeki çizim'.tr
                  : 'Ad: {0}'.trp([s?.gorunenAd ?? '']),
              kucul: .98,
              onTap: widget.gomulu ? null : _adDegistir,
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Container(
                  height: ortaBos ? 46 : null,
                  alignment: Alignment.centerLeft,
                  // Ortadaki araç hapının altına girmesin.
                  padding: EdgeInsets.only(right: sagBosluk),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.gomulu ? 'Çizim'.tr : s?.gorunenAd ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: baslikYazi,
                          fontWeight: FontWeight.w600,
                          fontSize: 19,
                          height: 20 / 19,
                          color: r.yazi,
                        ),
                      ),
                      Text(
                        widget.gomulu
                            ? s?.gorunenAd ?? ''
                            : '${_pdf ? 'PDF · '.tr : ''}'
                                  '${_depo.yolYazisi(s?.alanId ?? '', s?.klasorId)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: r.ikincil),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: r.camKenar),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dugme(
                  S.geriAl,
                  'Geri al'.tr,
                  d?.geriVar ?? false,
                  () => d!.geriAl(),
                ),
                dugme(
                  S.yinele,
                  'Yinele'.tr,
                  d?.ileriVar ?? false,
                  () => d!.yinele(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          YuvarlakDugme(
            simge: S.ucNokta,
            etiket: 'Menü'.tr,
            onTap: d == null ? null : _menu,
          ),
        ],
      ),
    );
  }
}

/// Araçların renkleri öndeki kâğıda göre görünür; başka renkte bir kâğıda
/// kaydırınca değişir.
class _KagitlaAyniTon extends StatelessWidget {
  const _KagitlaAyniTon({required this.d, required this.child});
  final CizimDenetimi? d;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final d = this.d;
    return ListenableBuilder(
      listenable: Listenable.merge([d, d?.gorunum]),
      builder: (context, child) => KagitTonu(
        koyu: d == null
            ? context.renk.koyu
            : d.belge.sayfalar[d.gorunum.ortadaki].kagit.renk.koyuMu,
        child: child!,
      ),
      child: child,
    );
  }
}

/// + düğmesinin açtığı küçük kutu.
class CizimEkleKutusu extends StatelessWidget {
  const CizimEkleKutusu({
    super.key,
    required this.resim,
    required this.yazi,
    required this.sayfa,
  });
  final VoidCallback resim;
  final VoidCallback yazi;
  final VoidCallback sayfa;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget dugme(SimgeVeri s, String ad, VoidCallback f) => Expanded(
      child: Dokun(
        etiket: ad,
        onTap: f,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: r.panelKutu,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Simge(s, renk: r.yazi),
            ),
            const SizedBox(height: 6),
            Text(ad, style: TextStyle(fontSize: 13.5, color: r.yazi)),
          ],
        ),
      ),
    );
    return SizedBox(
      width: math.min(306, MediaQuery.sizeOf(context).width - 24),
      child: Cam(
        kose: 30,
        golge: true,
        dolgu: const EdgeInsets.all(16),
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              dugme(S.resim, 'Resim'.tr, resim),
              const SizedBox(width: 10),
              dugme(
                const SimgeVeri('M5 7V5h14v2M12 5v14M9 19h6'),
                'Yazı'.tr,
                yazi,
              ),
              const SizedBox(width: 10),
              dugme(S.notKagidi, 'Sayfa'.tr, sayfa),
            ],
          ),
        ),
      ),
    );
  }
}
