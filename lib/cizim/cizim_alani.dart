import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cetvel.dart';
import 'cizim_araclari.dart';
import 'cizim_boyaci.dart';
import 'cizim_denetimi.dart';
import 'damlalik.dart';
import 'gorunum.dart';
import 'metin_bandi.dart';
import 'kalem_hissi.dart';
import 'kalem_izi.dart';
import 'murekkep.dart';
import 'ogeler.dart';
import 'sayfa_tutamagi.dart';
import 'sekiller.dart';

/// Kâğıtların durduğu, çizilen alan. Bütün dokunuşlar burada yorumlanır:
/// kalem çizer, parmak çizer ya da kaydırır, iki parmak yakınlaştırır.
class CizimAlani extends StatefulWidget {
  const CizimAlani({
    super.key,
    required this.denetim,
    required this.resimler,
    required this.kilitli,
    this.okuma = false,
    this.gezinme = false,
    this.ustPay = 0,
    this.altPay = 0,
    required this.cetvel,
    required this.bildir,
    required this.dokunuldu,
    required this.sayfaEkle,
    required this.yaziDuzenle,
    required this.ayarYaz,
    required this.renkAlma,
  });

  final CizimDenetimi denetim;
  final ResimBellegi resimler;

  /// Sayfa olduğu yerde durur: kaymaz, büyümez. Çizmeye engel olmaz.
  final bool kilitli;

  /// PDF okunuyor: parmak kaydırır, yalnız ekran kalemi çizer.
  final bool okuma;

  /// Hiçbir şey çizilmez; ekran kalemi de parmak gibi kaydırır.
  final bool gezinme;

  /// Tablette kâğıdın üstünde yüzen araç hapının örttüğü yer.
  final double ustPay;
  final double altPay;
  final Cetvel cetvel;

  /// Üstte kısa bilgi balonu; [vurgulu] mavi olur.
  final void Function(String metin, {bool vurgulu}) bildir;

  /// Çizmeye başlanınca açık panel kapanır; açık bir panel vardıysa doğru
  /// döner ve o dokunuş nokta bırakmaz.
  final bool Function() dokunuldu;
  final VoidCallback sayfaEkle;
  final ValueChanged<YaziOge> yaziDuzenle;
  final VoidCallback ayarYaz;

  /// Doluyken kâğıda dokunmak çizmez, renk alır.
  final ValueNotifier<ValueChanged<int>?> renkAlma;

  @override
  State<CizimAlani> createState() => _CizimAlaniState();
}

enum _Is { yok, ciz, sil, kement, lazer, sekil, tasi, cevir, boyutla, cetvel }

class _Lazer {
  _Lazer(this.noktalar, this.renk);
  final List<Offset> noktalar;
  final Color? renk;
}

class _CizimAlaniState extends State<CizimAlani> with TickerProviderStateMixin {
  CizimDenetimi get d => widget.denetim;
  Gorunum get g => d.gorunum;
  AracAyarlari get a => d.araclar;

  late final _onbellek = KagitOnbellegi(() => d.canli.ver());
  final _parmaklar = <int, Offset>{};
  final _yoksay = <int>{};

  // Süren çizim
  _Is _is = _Is.yok;
  int? _cizen;
  PointerDeviceKind? _cizenTur;
  int _sayfa = 0;
  final _n = <double>[];
  Offset _ilk = Offset.zero;
  Offset _son = Offset.zero;
  DateTime _basi = DateTime(0);
  Duration _sonAn = Duration.zero;
  final _his = KalemHissi();

  /// Kurşun kalem değdiği anda ne kadar yatıktı.
  double _egim = 0;
  bool _basincli = false;
  double _yol = 0;
  bool _panelKapandi = false;
  bool _geciciSilgi = false;
  int? _kenar;
  Offset? _silgiYeri;

  /// Fosforlunun uyduğu yazı satırı; PDF'te arkada aranır.
  MetinBandi? _bant;
  Future<MetinBandi?>? _bantIsi;
  final _kagitAnahtari = GlobalKey();

  // Kaydırma, yakınlaştırma ve iki parmakla çevirme
  bool _kaydiriyor = false;
  Offset _orta = Offset.zero;
  double _aralik = 1;
  double _acik = 0;
  double _ilkYakinlik = 1;

  /// Hız, parmağın yerinden değil kaymanın toplamından ölçülür; parmak sayısı
  /// değişince sıçramaz, iki parmakla kaydırıp bırakınca da sayfa akar.
  VelocityTracker? _hiz;
  Offset _toplamKayma = Offset.zero;
  bool _buyudu = false;

  /// Parmaklardan biri kalktığı andaki hız.
  Velocity? _ilkKalkisHizi;
  Duration _ilkKalkis = Duration.zero;
  ({Offset orta, double aralik, double aci, Offset merkez})? _ikili;
  late final Ticker _savrulma;
  FrictionSimulation? _sx, _sy;
  Offset _savrulanKayma = Offset.zero;

  // Seçim çerçevesi sürüklenirken
  int _kose = -1;
  Rect _ilkCerceve = Rect.zero;
  bool _cercevesiz = false;
  Offset? _yapistirYeri;

  // Lazer
  final _lazerler = <_Lazer>[];
  Offset? _lazerNokta;
  Timer? _lazerSaati;
  double _ton = 0;
  late final AnimationController _solma;

  /// Kement çizgisinin bırakılınca solması.
  late final AnimationController _kementSolma;

  DateTime _sonKalem = DateTime(0);

  @override
  void initState() {
    super.initState();
    // Gecikmeli kurulsalardı, hiç kullanılmadan kapanışta kurulurlardı.
    _savrulma = createTicker(_savrul);
    _solma = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..addListener(d.canli.ver);
    _kementSolma = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    )..addListener(d.canli.ver);
    widget.resimler.addListener(_resimGeldi);
  }

  void _resimGeldi() {
    _onbellek.ayikla(const {});
    d.canli.ver();
  }

  @override
  void didUpdateWidget(CizimAlani eski) {
    super.didUpdateWidget(eski);
    if (widget.kilitli && !eski.kilitli) {
      _savrulma.stop();
      if (_kaydiriyor) {
        _kaydiriyor = false;
        _yoksay.addAll(_parmaklar.keys);
        _parmaklar.clear();
      }
    }
  }

  @override
  void dispose() {
    widget.resimler.removeListener(_resimGeldi);
    _lazerSaati?.cancel();
    _savrulma.dispose();
    _solma.dispose();
    _kementSolma.dispose();
    _onbellek.dispose();
    super.dispose();
  }

  Offset _sayfada(Offset ekran) => g.belgeye(ekran) - g.yerler[_sayfa].topLeft;
  String get _sayfaId => d.belge.sayfalar[_sayfa].id;
  KagitRengi get _kagitRengi => d.belge.sayfalar[_sayfa].kagit.renk;

  // Dokunuşlar

  bool _kalemMi(PointerEvent e) =>
      e.kind == PointerDeviceKind.stylus ||
      e.kind == PointerDeviceKind.invertedStylus;

  void _indi(PointerDownEvent e) {
    _savrulma.stop();
    final kalem = _kalemMi(e) && !widget.gezinme;
    if (kalem) {
      _sonKalem = DateTime.now();
      if (!a.kalemGoruldu) {
        a.kalemGoruldu = true;
        widget.ayarYaz();
      }
      // Avuç kalemden önce değdiyse kaydırma başlamıştır; bırakılır.
      if (_kaydiriyor || (_cizen != null && _cizenTur != e.kind)) {
        _vazgec();
        _kaydiriyor = false;
        _yoksay.addAll(_parmaklar.keys);
        _parmaklar.clear();
      }
      return _basla(e);
    }
    final kalemVar =
        _cizenTur == PointerDeviceKind.stylus && _cizen != null ||
        DateTime.now().difference(_sonKalem) <
            const Duration(milliseconds: 500);
    if (kalemVar) {
      _yoksay.add(e.pointer);
      return;
    }
    _parmaklar[e.pointer] = e.localPosition;
    if (_parmaklar.length == 1) {
      final fare = e.kind == PointerDeviceKind.mouse;
      final cizer = widget.kilitli
          // Kilitte parmak da çizer; "Parmakla çiz" elle kapatıldıysa çizmez.
          ? a.parmakla ?? true
          : !widget.okuma && (a.parmakCizer || fare);
      if (cizer ||
          _secimdeTutuldu(e.localPosition) ||
          widget.cetvel.govdede(e.localPosition)) {
        _basla(e);
      } else {
        widget.dokunuldu();
        _kaydirmaBasla(e);
      }
      return;
    }
    if (_parmaklar.length != 2) return;
    if (_cizen != null) {
      final secim = d.secili.isNotEmpty && a.arac == Arac.sec;
      final yeniBasladi =
          DateTime.now().difference(_basi) <
              const Duration(milliseconds: 250) ||
          _yol < 24;
      if (_is == _Is.cetvel) return _cetvelIkiliBasla();
      if (secim && (_is == _Is.tasi || _is == _Is.cevir)) {
        return _ikiliBasla();
      }
      if (!yeniBasladi) {
        _yoksay.add(e.pointer);
        _parmaklar.remove(e.pointer);
        return;
      }
      // Kilitte ikinci parmak (çoğu kez avuç) süren çizgiyi bozmaz.
      if (widget.kilitli) {
        _yoksay.add(e.pointer);
        _parmaklar.remove(e.pointer);
        return;
      }
      _vazgec();
    }
    _kaydirmaBasla(e);
  }

  /// Kalem modunda da parmak seçimi sürükleyebilir.
  bool _secimdeTutuldu(Offset p) =>
      a.arac == Arac.sec && d.secili.isNotEmpty && _tutamak(p) != null;

  void _oynadi(PointerMoveEvent e) {
    if (_yoksay.contains(e.pointer)) return;
    if (_kalemMi(e) && !widget.gezinme) _sonKalem = DateTime.now();
    if (_parmaklar.containsKey(e.pointer)) {
      _parmaklar[e.pointer] = e.localPosition;
    }
    if (_ikili != null) return _ikiliOyna();
    if (_kaydiriyor) return _kaydir(e);
    if (e.pointer == _cizen) _surdur(e);
  }

  void _kalkti(PointerUpEvent e) => _son_(e, iptal: false);
  void _iptal(PointerCancelEvent e) => _son_(e, iptal: true);

  void _son_(PointerEvent e, {required bool iptal}) {
    if (_yoksay.remove(e.pointer)) return;
    if (_kalemMi(e) && !widget.gezinme) _sonKalem = DateTime.now();
    _parmaklar.remove(e.pointer);
    if (_ikili != null) {
      _ikili = null;
      _cizen = null;
      _is = _Is.yok;
      _cercevesiz = false;
      _yoksay.addAll(_parmaklar.keys);
      _parmaklar.clear();
      d.geciciyiYaz();
      d.canli.ver();
      return;
    }
    if (_kaydiriyor) {
      if (_parmaklar.isEmpty) {
        _kaydiriyor = false;
        if (!iptal) _savurmayaBasla(e.timeStamp);
      } else {
        _ilkKalkisHizi = _hiz?.getVelocity();
        _ilkKalkis = e.timeStamp;
        _parmaklariOlc();
      }
      return;
    }
    if (e.pointer != _cizen) return;
    iptal ? _vazgec() : _bitir(e.localPosition);
  }

  // Kaydırma ve yakınlaştırma

  void _kaydirmaBasla(PointerEvent e) {
    // Kilitli sayfa yerinden oynamaz.
    if (widget.kilitli) {
      _yoksay.addAll(_parmaklar.keys);
      _parmaklar.clear();
      return;
    }
    if (!_kaydiriyor || _hiz == null) {
      _hiz = VelocityTracker.withKind(PointerDeviceKind.touch)
        ..addPosition(e.timeStamp, Offset.zero);
      _toplamKayma = Offset.zero;
      _buyudu = false;
    }
    _kaydiriyor = true;
    _ilkKalkisHizi = null;
    _parmaklariOlc();
  }

  /// Parmak eklenince ya da kalkınca sayfa sıçramasın diye yeniden ölçülür.
  void _parmaklariOlc() {
    final l = _parmaklar.values.toList();
    _orta = l.reduce((x, y) => x + y) / l.length.toDouble();
    _aralik = l.length > 1 ? math.max(1, (l[0] - l[1]).distance) : 1;
    _ilkYakinlik = g.yakinlik;
  }

  void _kaydir(PointerMoveEvent e) {
    final l = _parmaklar.values.toList();
    if (l.isEmpty) return;
    final orta = l.reduce((x, y) => x + y) / l.length.toDouble();
    if (l.length > 1) {
      final aralik = math.max(1.0, (l[0] - l[1]).distance);
      final once = g.yakinlik;
      g.yakinlastir(_ilkYakinlik * aralik / _aralik, _orta, tasi: orta - _orta);
      if ((g.yakinlik / once - 1).abs() > .012) _buyudu = true;
      if (g.yakinlik == Gorunum.enAz || g.yakinlik == Gorunum.enCok) {
        _aralik = aralik;
        _ilkYakinlik = g.yakinlik;
      }
    } else {
      g.kaydir(orta - _orta);
    }
    _toplamKayma += orta - _orta;
    _orta = orta;
    _hiz?.addPosition(e.timeStamp, _toplamKayma);
  }

  void _savurmayaBasla(Duration an) {
    var v = _hiz?.getVelocity().pixelsPerSecond ?? Offset.zero;
    // İki parmak hiçbir zaman aynı anda kalkmaz; aradaki kısacık duruş
    // savrulmayı kesmesin.
    final ilk = _ilkKalkisHizi?.pixelsPerSecond;
    if (ilk != null &&
        ilk.distance > v.distance &&
        an - _ilkKalkis < const Duration(milliseconds: 120)) {
      v = ilk;
    }
    // Büyütüp küçültürken sayfa kaçmaz, yalnız belirgin itişte akar.
    if (v.distance < (_buyudu ? 700 : 80)) return;
    _savrulanKayma = g.kayma;
    _sx = FrictionSimulation(.12, g.kayma.dx, v.dx);
    _sy = FrictionSimulation(.12, g.kayma.dy, v.dy);
    _savrulma
      ..stop()
      ..start();
  }

  void _savrul(Duration t) {
    final s = t.inMicroseconds / 1e6;
    final yeni = Offset(_sx!.x(s), _sy!.x(s));
    final adim = yeni - _savrulanKayma;
    // İlk karede geçen süre sıfırdır; yol almamak uca gelindi demek değildir.
    if (adim == Offset.zero) return;
    final oynadi = g.kaydir(adim);
    _savrulanKayma = yeni;
    if (!oynadi || (_sx!.isDone(s) && _sy!.isDone(s))) _savrulma.stop();
  }

  // Çizmeye başlama

  /// Seçim çerçevesinin neresi tutuldu: 0–7 köşe ve kenar, 8 döndürme,
  /// 9 içi.
  int? _tutamak(Offset p) {
    final k = d.cerceve;
    if (k == null) return null;
    final r = _ekranda(k);
    if ((p - _donmeYeri(r)).distance < 30) return 8;
    for (final (i, o) in _tutamaklar(r).indexed) {
      if ((p - o).distance < 22) return i;
    }
    return r.inflate(4).contains(p) ? 9 : null;
  }

  Rect _ekranda(Rect r) {
    final i = d.belge.sayfalar.indexWhere((s) => s.id == d.secimSayfasi);
    final yer = g.yerler[math.max(0, i)].topLeft;
    return Rect.fromPoints(
      g.ekrana(r.topLeft + yer),
      g.ekrana(r.bottomRight + yer),
    );
  }

  Offset _donmeYeri(Rect r) => _donmeAltta(r)
      ? Offset(r.center.dx, r.bottom + 40)
      : Offset(r.center.dx, r.top - 40);

  bool _donmeAltta(Rect r) => r.top < 70;

  static List<Offset> _tutamaklar(Rect r) => [
    r.topLeft,
    r.topRight,
    r.bottomLeft,
    r.bottomRight,
    r.topCenter,
    r.bottomCenter,
    r.centerLeft,
    r.centerRight,
  ];

  void _basla(PointerDownEvent e) {
    final p = e.localPosition;
    _panelKapandi = widget.dokunuldu();
    _cizen = e.pointer;
    _cizenTur = e.kind;
    _ilk = _son = p;
    _basi = DateTime.now();
    _sonAn = e.timeStamp;
    _yol = 0;
    final okunan = _basincOku(e);
    _basincli = okunan != null;
    _his.basla(okunan);
    _egim = _kalemMi(e) ? e.tilt : 0;
    _yapistirYeri = null;
    _geciciSilgi =
        e.kind == PointerDeviceKind.invertedStylus ||
        (e.kind == PointerDeviceKind.stylus &&
            e.buttons & kPrimaryStylusButton != 0);
    _sayfa = g.sayfaSirasi(p);
    _kenar = null;
    if (widget.cetvel.govdede(p)) {
      _is = _Is.cetvel;
      return;
    }
    if (_geciciSilgi) return _silmeyeBasla(p);
    switch (a.arac) {
      case Arac.kalem || Arac.fosforlu || Arac.sekil:
        if (!g.kagitta(p)) {
          _cizen = null;
          if (widget.kilitli) return;
          _parmaklar[e.pointer] = p;
          return _kaydirmaBasla(e);
        }
        _is = a.arac == Arac.sekil ? _Is.sekil : _Is.ciz;
        _n.clear();
        if (_is == _Is.ciz) _kenar = widget.cetvel.kenar(p);
        _bandiAra(p);
        _noktaEkle(p, _his.basinc);
      case Arac.silgi:
        _silmeyeBasla(p);
      case Arac.sec:
        final t = _tutamak(p);
        if (t != null) {
          _ilkCerceve = d.cerceve!;
          _sayfa = d.belge.sayfalar.indexWhere((s) => s.id == d.secimSayfasi);
          _kose = t;
          _is = t == 8
              ? _Is.cevir
              : t == 9
              ? _Is.tasi
              : _Is.boyutla;
          _cercevesiz = t == 9;
          return;
        }
        d.secimiBirak();
        _is = _Is.kement;
        _n.clear();
        _kementSolma.value = 1;
        _noktaEkle(p, .5);
      case Arac.lazer:
        _is = _Is.lazer;
        _lazerSaati?.cancel();
        _solma.value = 0;
        _lazereEkle(p, yeni: true);
      case Arac.stil:
        _is = _Is.yok;
        _stilUygula(p);
    }
    d.canli.ver();
  }

  /// Ekran kaleminin basıncı; parmakta ve basınç bilmeyen kalemde boştur.
  double? _basincOku(PointerEvent e) {
    if (!_kalemMi(e) || e.pressureMax <= e.pressureMin) return null;
    return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin))
        .clamp(0.02, 1.0);
  }

  void _noktaEkle(Offset ekran, double basinc) {
    var p = ekran;
    if (_kenar != null) {
      p = widget.cetvel.uydur(p, _kenar!, _anlikKalinlik * g.olcek / 2 + 1);
    }
    final s = _sayfada(p);
    _n.addAll([s.dx, s.dy, basinc]);
  }

  /// "Metin kalınlığını ayarla" açıksa parmağın değdiği satırı bulur.
  void _bandiAra(Offset ekran) {
    _bant = null;
    _bantIsi = null;
    if (_is != _Is.ciz || !a.etkinKalem.tur.fosforlu || !a.etkinKalem.metneUy) {
      return;
    }
    final s = d.belge.sayfalar[_sayfa], p = _sayfada(ekran);
    _bant = yaziBandi(s.ogeler, p);
    final arka = s.arka;
    if (_bant != null || arka == null) return;
    final r = widget.resimler.pdf.al(arka, s.boyut.width * 1.7);
    if (r == null) return;
    final is_ = _bantIsi = pdfBandi(r, s.boyut, p);
    unawaited(
      is_.then((b) {
        if (!identical(is_, _bantIsi)) return;
        _bantIsi = null;
        _bant = b;
        d.canli.ver();
      }),
    );
  }

  double get _anlikKalinlik {
    final k = a.etkinKalem;
    return k.tur.kalinlik(k.kalinlik.toDouble());
  }

  // Sürdürme

  void _surdur(PointerMoveEvent e) {
    final p = e.localPosition, adim = (p - _son).distance;
    if (adim == 0) return;
    switch (_is) {
      case _Is.ciz:
        if (adim < .8) return;
        final okunan = _basincOku(e);
        _basincli = okunan != null;
        _his.ilerle(
          a.etkinKalem.tur,
          adim: adim,
          inis: p.dy - _son.dy,
          ms: (e.timeStamp - _sonAn).inMicroseconds / 1000,
          okunan: okunan,
        );
        _noktaEkle(p, _his.basinc);
      case _Is.sekil:
        _n.length = 3;
        _noktaEkle(p, .5);
      case _Is.kement:
        if (adim < 1.5) return;
        _noktaEkle(p, .5);
      case _Is.sil:
        _sil(_son, p);
      case _Is.lazer:
        _lazereEkle(p);
      case _Is.tasi:
        d.gecici = Donusum.tasi((p - _ilk) / g.olcek);
      case _Is.cevir:
        _cevir(p);
      case _Is.boyutla:
        _boyutla(p);
      case _Is.cetvel:
        widget.cetvel.merkez = _cetvelSiniri(widget.cetvel.merkez + (p - _son));
      case _Is.yok:
        return;
    }
    _yol += adim;
    _son = p;
    _sonAn = e.timeStamp;
    d.canli.ver();
  }

  Offset _cetvelSiniri(Offset o) =>
      Offset(o.dx.clamp(0, g.alan.width), o.dy.clamp(0, g.alan.height));

  /// 45 derecenin katlarına yaklaşınca oraya oturur.
  static double _otur(double derece) {
    final w = ((derece + 180) % 360 + 360) % 360 - 180;
    final n = (w / 45).round() * 45.0;
    return (w - n).abs() < 4 ? n : w.roundToDouble();
  }

  void _dereceYaz(double w) {
    final n = w == -180 ? 180.0 : w;
    widget.bildir('${n.round()}°', vurgulu: n % 45 == 0);
  }

  void _cevir(Offset p) {
    final m = _ekranda(_ilkCerceve).center;
    final w = _otur(((p - m).direction - (_ilk - m).direction) * 180 / math.pi);
    _dereceYaz(w);
    d.gecici = Donusum.cevre(_ilkCerceve.center, aci: w * math.pi / 180);
  }

  void _boyutla(Offset p) {
    final k = _ilkCerceve, r = _ekranda(k);
    final t = _tutamaklar(r), kt = _tutamaklar(k);
    // Karşı köşe ya da kenar yerinde kalır.
    const karsi = [3, 2, 1, 0, 5, 4, 7, 6];
    final sabit = t[karsi[_kose]], sabitK = kt[karsi[_kose]];
    final hareketli = t[_kose] + (p - _ilk);
    if (_kose < 4) {
      final o = math.max(
        .1,
        (hareketli - sabit).distance / (t[_kose] - sabit).distance,
      );
      d.gecici = Donusum.cevre(sabitK, olcekX: o);
      return;
    }
    final yatay = _kose > 5;
    final o = math.max(
      .1,
      yatay
          ? (hareketli.dx - sabit.dx) / (t[_kose].dx - sabit.dx)
          : (hareketli.dy - sabit.dy) / (t[_kose].dy - sabit.dy),
    );
    // Resim ve yazı tek yöne uzayınca bozulur; hepsi birlikte büyür.
    if (d.secili.any((x) => x is! Cizgi)) {
      d.gecici = Donusum.cevre(sabitK, olcekX: o);
    } else {
      d.gecici = Donusum.cevre(
        sabitK,
        olcekX: yatay ? o : 1,
        olcekY: yatay ? 1 : o,
      );
    }
  }

  void _ikiliBasla() {
    final l = _parmaklar.values.toList();
    d.gecici = null;
    _ikili = (
      orta: (l[0] + l[1]) / 2,
      aralik: math.max(1, (l[1] - l[0]).distance),
      aci: (l[1] - l[0]).direction,
      merkez: d.cerceve!.center,
    );
    _cercevesiz = true;
  }

  void _ikiliOyna() {
    final l = _parmaklar.values.toList(), i = _ikili!;
    if (l.length < 2) return;
    final v = l[1] - l[0];
    if (_is == _Is.cetvel) {
      final w = _otur((_acik + v.direction - i.aci) * 180 / math.pi);
      widget.cetvel
        ..aci = w * math.pi / 180
        ..merkez = _cetvelSiniri(i.merkez + (l[0] + l[1]) / 2 - i.orta);
      _dereceYaz(w);
      return d.canli.ver();
    }
    final w = _otur((v.direction - i.aci) * 180 / math.pi);
    _dereceYaz(w);
    d.gecici = Donusum.cevre(
      i.merkez,
      aci: w * math.pi / 180,
      olcekX: math.max(.1, v.distance / i.aralik),
      tasi: ((l[0] + l[1]) / 2 - i.orta) / g.olcek,
    );
    d.canli.ver();
  }

  void _cetvelIkiliBasla() {
    final l = _parmaklar.values.toList();
    _acik = widget.cetvel.aci;
    _ikili = (
      orta: (l[0] + l[1]) / 2,
      aralik: 1,
      aci: (l[1] - l[0]).direction,
      merkez: widget.cetvel.merkez,
    );
  }

  // Silgi, stil, lazer

  void _silmeyeBasla(Offset p) {
    _is = _Is.sil;
    d
      ..secimiBirak()
      ..isBasla();
    _sil(p, p);
  }

  double get _silgiYaricapi => a.alanSilgisi ? (6 + a.silgiBoyu * .4) / 2 : 7;

  void _sil(Offset x, Offset y) {
    if (_panelKapandi && _yol < 6 && x == y) return;
    _silgiYeri = y;
    final r = _silgiYaricapi / g.olcek;
    final i0 = g.sayfaSirasi(x), i1 = g.sayfaSirasi(y);
    for (var i = math.min(i0, i1); i <= math.max(i0, i1); i++) {
      final yer = g.yerler[i].topLeft;
      d.silgi(
        d.belge.sayfalar[i].id,
        g.belgeye(x) - yer,
        g.belgeye(y) - yer,
        r,
      );
    }
  }

  void _stilUygula(Offset p) {
    final o = d.ogeBul(_sayfaId, _sayfada(p), 10 / g.olcek);
    switch (o) {
      case Cizgi():
        final k = 1 + a.stilKalinligi * (o.tur.fosforlu ? .2 : .11);
        d.ogeDegistir(_sayfaId, {
          o: [o.kopya(renk: a.stilRengi, kalinlik: o.tur.fosforlu ? k + 7 : k)],
        });
      case YaziOge():
        d.ogeDegistir(_sayfaId, {
          o: [o.degistir(renk: a.stilRengi)],
        });
      case _:
        if (!_panelKapandi) {
          widget.bildir('Değiştirmek istediğin çizgiye dokun'.tr);
        }
    }
  }

  Color _lazerRengi() {
    if (!a.gokkusagi) {
      return Murekkep.ornek(a.lazerRengi, koyu: _kagitRengi.koyuMu);
    }
    _ton = (_ton + 4) % 360;
    return HSLColor.fromAHSL(
      1,
      _ton,
      .9,
      _kagitRengi.koyuMu ? .68 : .5,
    ).toColor();
  }

  void _lazereEkle(Offset ekran, {bool yeni = false}) {
    final p = g.belgeye(ekran);
    if (a.lazer == 2) {
      _lazerNokta = p;
      return;
    }
    if (a.gokkusagi) {
      final onceki = yeni ? p : _lazerler.last.noktalar.last;
      _lazerler.add(_Lazer([onceki, p], _lazerRengi()));
    } else if (yeni) {
      _lazerler.add(_Lazer([p], _lazerRengi()));
    } else {
      _lazerler.last.noktalar.add(p);
    }
  }

  // Bitirme

  void _birak() {
    _cizen = null;
    _is = _Is.yok;
    _silgiYeri = null;
    _cercevesiz = false;
    _bantIsi = null;
    _bant = null;
    _n.clear();
    d.gecici = null;
    d.canli.ver();
  }

  /// Yarım kalan işi iz bırakmadan geri alır.
  void _vazgec() {
    if (_is == _Is.sil) d.isBitir();
    if (_is == _Is.lazer) _lazeriSoldur();
    _birak();
  }

  void _bitir(Offset p) {
    final is_ = _is;
    switch (is_) {
      case _Is.ciz || _Is.sekil:
        final o = _anlikOge();
        final dokunus = _yol < 6;
        final sayfa = _sayfaId;
        final bekle = _bantIsi;
        if (bekle != null && !dokunus) {
          // Satır daha bulunmadan parmak kalktı: bulununca eklenir.
          final k = a.etkinKalem, n = [..._n];
          _birak();
          unawaited(
            bekle.then((b) {
              if (mounted) d.ogeEkle(sayfa, [_kalemOgesi(k, n, b)]);
            }),
          );
          return;
        }
        _birak();
        if (o == null || (dokunus && (_panelKapandi || is_ == _Is.sekil))) {
          return;
        }
        d.ogeEkle(sayfa, [o]);
        return;
      case _Is.sil:
        d.isBitir();
      case _Is.kement:
        _kementiBitir(p);
        _cizen = null;
        _is = _Is.yok;
        return;
      case _Is.lazer:
        _lazeriSoldur();
      case _Is.tasi:
        if (_yol < 6) {
          d.gecici = null;
          final y = d.secili.length == 1 ? d.secili.first : null;
          if (y is YaziOge) widget.yaziDuzenle(y);
        } else {
          d.geciciyiYaz();
        }
      case _Is.cevir || _Is.boyutla:
        d.geciciyiYaz();
      case _Is.cetvel || _Is.yok:
        break;
    }
    _birak();
  }

  void _lazeriSoldur() {
    _lazerSaati?.cancel();
    _lazerSaati = Timer(
      Duration(milliseconds: _lazerNokta != null ? 150 : 1000),
      () => _solma.forward(from: 0).then((_) {
        _lazerler.clear();
        _lazerNokta = null;
        _solma.value = 0;
      }, onError: (_) {}),
    );
  }

  List<Offset> _kementNoktalari() {
    final l = [for (var i = 0; i < _n.length; i += 3) Offset(_n[i], _n[i + 1])];
    if (!a.dikdortgenSecim || l.length < 2) return l;
    final x = l.first, y = l.last;
    return [x, Offset(y.dx, x.dy), y, Offset(x.dx, y.dy)];
  }

  void _kementiBitir(Offset p) {
    final yer = _sayfada(p);
    if (_yol < 8) {
      _n.clear();
      final o = d.ogeBul(_sayfaId, yer, 10 / g.olcek);
      if (o != null) {
        d.sec(_sayfaId, [o]);
      } else if (CizimDenetimi.pano.isNotEmpty && !_panelKapandi) {
        setState(() => _yapistirYeri = p);
      }
      d.canli.ver();
      return;
    }
    d.sec(_sayfaId, d.kementte(_sayfaId, _kementNoktalari()));
    _kementSolma
        .reverse(from: 1)
        .then((_) => _is == _Is.yok ? _n.clear() : null, onError: (_) {});
  }

  /// Şu an çizilmekte olan şeyin kâğıda geçecek hali.
  Cizgi? _anlikOge() {
    if (_n.isEmpty) return null;
    if (_is == _Is.sekil) {
      if (_n.length < 6) return null;
      return sekilYap(
        a.sekil,
        Offset(_n[0], _n[1]),
        Offset(_n[3], _n[4]),
        renk: a.sekilRengi,
        kalinlik: CizgiTuru.sekil.kalinlik(a.sekilKalinligi.toDouble()),
      );
    }
    return _kalemOgesi(a.etkinKalem, _n, _bant);
  }

  Cizgi _kalemOgesi(KalemAyari k, List<double> n, MetinBandi? bant) {
    if (k.metneUy && k.tur.fosforlu && bant != null) {
      // Satırın üstünde dümdüz ve tam onun boyunda.
      final x = [for (var i = 0; i < n.length; i += 3) n[i]];
      final f = [n[0], bant.orta, .5, x.last, bant.orta, .5];
      return _cizgi(k, Float32List.fromList(f), kalinlik: bant.boy);
    }
    if (k.duzlestir && n.length > 6) {
      n = dumduz(n);
    }
    if (k.hat == HatTuru.duz && !_basincli) {
      n = uclariIncelt(n, k.tur, k.tur.kalinlik(k.kalinlik.toDouble()));
    }
    final f = Float32List.fromList(n);
    if (k.hat == HatTuru.incelen && f.length > 3) {
      if (f.length == 6) {
        // Düz çizginin incelmesi için araya noktalar konur.
        return _anlikIncelen(k, f);
      }
      final adet = f.length ~/ 3;
      for (var i = 0; i < adet; i++) {
        f[i * 3 + 2] = 1 - .84 * i / (adet - 1);
      }
    }
    return _cizgi(k, f);
  }

  Cizgi _anlikIncelen(KalemAyari k, Float32List f) {
    final s = Float32List(3 * 9);
    for (var i = 0; i < 9; i++) {
      final t = i / 8;
      s[i * 3] = f[0] + (f[3] - f[0]) * t;
      s[i * 3 + 1] = f[1] + (f[4] - f[1]) * t;
      s[i * 3 + 2] = 1 - .84 * t;
    }
    return _cizgi(k, s);
  }

  Cizgi _cizgi(KalemAyari k, Float32List n, {double? kalinlik}) {
    final egim = k.tur == CizgiTuru.kursun
        ? kursunEgimi(_egim)
        : (en: 1.0, koyuluk: 1.0);
    return Cizgi(
      tur: k.tur,
      hat: k.tur.fosforlu ? HatTuru.duz : k.hat,
      renk: k.renk,
      kalinlik: kalinlik ?? k.tur.kalinlik(k.kalinlik.toDouble()) * egim.en,
      opaklik: k.etkinOpaklik * egim.koyuluk,
      noktalar: n,
      gercek: gercekKalemler.contains(k.tur),
    );
  }

  // Görünüm

  @override
  Widget build(BuildContext context) {
    final oran = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        g.alanKoy(c.biggest);
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: 'Çizim kâğıdı'.tr,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _indi,
                  onPointerMove: _oynadi,
                  onPointerUp: _kalkti,
                  onPointerCancel: _iptal,
                  onPointerSignal: _tekerlek,
                  child: RepaintBoundary(
                    key: _kagitAnahtari,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: _KagitBoyaci(this, context.renk, oran),
                          ),
                        ),
                        RepaintBoundary(
                          child: CustomPaint(painter: _UstBoyaci(this)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Düğmeler çizim alanının üstünde ayrı durur; onlara dokunmak
              // kâğıda dokunmak sayılmaz.
              ListenableBuilder(
                listenable: Listenable.merge([g, d, d.canli]),
                builder: (context, _) => Stack(children: _ustParcalar()),
              ),
              if (!widget.kilitli && d.belge.sayfalar.length > 1)
                SayfaTutamagi(
                  key: const ValueKey('tutamak'),
                  gorunum: g,
                  sayfa: d.belge.sayfalar.length,
                  // PDF'in sağ üstündeki sayfa sayısının altından başlar.
                  ust: widget.ustPay + (_pdf ? 46 : 0),
                  alt: widget.altPay,
                  tutuldu: () {
                    _savrulma.stop();
                    widget.dokunuldu();
                  },
                ),
              ValueListenableBuilder(
                valueListenable: widget.renkAlma,
                builder: (_, al, _) => al == null
                    ? const SizedBox.shrink()
                    : Damlalik(
                        kagit: _kagitAnahtari,
                        kagitRengi: (p) =>
                            d.belge.sayfalar[g.sayfaSirasi(p)].kagit.renk,
                        al: al,
                        vazgec: () => widget.renkAlma.value = null,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  bool get _pdf => d.belge.sayfalar.any((s) => s.arka != null);

  void _tekerlek(PointerSignalEvent e) {
    if (e is PointerScrollEvent && !widget.kilitli) g.kaydir(-e.scrollDelta);
  }

  List<Widget> _ustParcalar() {
    final r = context.renk;
    final altY = g.ekrana(g.yerler.last.bottomCenter).dy + 22;
    final k = d.cerceve;
    final kutu = k != null && d.gecici == null && _is == _Is.yok
        ? _ekranda(k)
        : null;
    return [
      if (_pdf && d.belge.sayfalar.length > 1)
        Positioned(
          top: widget.ustPay + 14,
          right: 14,
          child: IgnorePointer(
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: const Color(0xCC3A3A3C),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '${g.ortadaki + 1} / ${d.belge.sayfalar.length}',
                  semanticsLabel: '{0} sayfadan {1}.'.trp([
                    d.belge.sayfalar.length,
                    g.ortadaki + 1,
                  ]),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      if (altY < g.alan.height && !widget.kilitli)
        Positioned(
          top: altY,
          left: 0,
          right: 0,
          child: Center(
            child: Dokun(
              etiket: 'Sayfa ekle'.tr,
              onTap: widget.sayfaEkle,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: r.camKenar),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Simge(S.arti, boyut: 19, renk: r.yazi),
                    const SizedBox(width: 8),
                    Text(
                      'Sayfa ekle'.tr,
                      style: TextStyle(fontSize: 15, color: r.yazi),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      if (kutu != null) Positioned.fill(child: _baloncuk(kutu)),
      if (_yapistirYeri != null && d.secili.isEmpty)
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _BaloncukYeri(
              Rect.fromCenter(center: _yapistirYeri!, width: 8, height: 8),
              false,
            ),
            child: _BaloncukKutusu([
              (
                'Yapıştır'.tr,
                () {
                  final y = _yapistirYeri;
                  setState(() => _yapistirYeri = null);
                  d.yapistir(yer: y);
                },
              ),
            ]),
          ),
        ),
    ];
  }

  Widget _baloncuk(Rect kutu) => CustomSingleChildLayout(
    delegate: _BaloncukYeri(kutu, _donmeAltta(kutu)),
    child: _BaloncukKutusu([
      ('Kes'.tr, d.kes),
      (
        'Kopyala'.tr,
        () {
          d.kopyala();
          widget.bildir('Kopyalandı'.tr);
        },
      ),
      ('Yapıştır'.tr, d.yapistir),
      ('Sil'.tr, d.seciliyiSil),
    ]),
  );
}

class _BaloncukYeri extends SingleChildLayoutDelegate {
  _BaloncukYeri(this.kutu, this.donmeAltta);
  final Rect kutu;
  final bool donmeAltta;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen();

  @override
  Offset getPositionForChild(Size alan, Size b) {
    final ust = kutu.top - (donmeAltta ? 12 : 72) - b.height;
    final alt = kutu.bottom + (donmeAltta ? 64 : 12);
    final y = ust > 8 && !donmeAltta ? ust : alt;
    return Offset(
      (kutu.center.dx - b.width / 2).clamp(
        8.0,
        math.max(8.0, alan.width - b.width - 8),
      ),
      y.clamp(8.0, math.max(8.0, alan.height - b.height - 8)),
    );
  }

  @override
  bool shouldRelayout(_BaloncukYeri e) =>
      e.kutu != kutu || e.donmeAltta != donmeAltta;
}

class _BaloncukKutusu extends StatelessWidget {
  const _BaloncukKutusu(this.dugmeler);
  final List<(String, VoidCallback)> dugmeler;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: r.baloncuk,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: r.golge, blurRadius: 16, offset: const Offset(0, 5)),
        ],
      ),
      // Büyük yazı boyunda küçülerek sığar.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (ad, f) in dugmeler)
              Dokun(
                etiket: ad,
                onTap: f,
                child: SizedBox(
                  height: 42,
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      child: Text(
                        ad,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: r.yazi,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kâğıtlar ve bitmiş çizgiler.
class _KagitBoyaci extends CustomPainter {
  _KagitBoyaci(this.s, this.r, this.oran)
    : super(repaint: Listenable.merge([s.g, s.d, s.widget.resimler]));

  final _CizimAlaniState s;
  final Renkler r;
  final double oran;
  final Dil _dil = Dil.simdi;

  @override
  void paint(Canvas t, Size b) {
    final g = s.g, k = g.olcek;
    t.drawRect(
      Offset.zero & b,
      Paint()..color = r.koyu ? const Color(0xFF0B0B0B) : r.kareZemin,
    );
    final gorunenIdler = <String>{};
    for (final (i, yer) in g.yerler.indexed) {
      final ekran = Rect.fromPoints(
        g.ekrana(yer.topLeft),
        g.ekrana(yer.bottomRight),
      );
      if (!ekran.overlaps(Offset.zero & b)) continue;
      final sayfa = s.d.belge.sayfalar[i];
      gorunenIdler.add(sayfa.id);
      final gorunen = Rect.fromLTRB(
        math.max(0, -ekran.left) / k,
        math.max(0, -ekran.top) / k,
        (math.min(b.width, ekran.right) - ekran.left) / k,
        (math.min(b.height, ekran.bottom) - ekran.top) / k,
      );
      t
        ..save()
        ..clipRect(ekran)
        ..translate(ekran.left, ekran.top)
        ..scale(k);
      zeminCiz(
        t,
        sayfa,
        s.widget.resimler,
        olcek: k * oran,
        gorunen: gorunen,
        // Çizgi inceliği ekranda sabit kalır.
        kat: (1 / k).clamp(.12, 1.2),
      );
      s._onbellek.ciz(
        t,
        sayfa,
        s.widget.resimler,
        gorunen: gorunen,
        olcek: k * oran,
        gizli: sayfa.id == s.d.secimSayfasi ? s.d.gizli : const {},
      );
      t.restore();
    }
    s._onbellek.ayikla(gorunenIdler);
  }

  @override
  bool shouldRepaint(_KagitBoyaci e) =>
      e.r != r || e.oran != oran || e._dil != _dil;
}

/// Yarım çizgi, seçim, kement, cetvel ve lazer.
class _UstBoyaci extends CustomPainter {
  _UstBoyaci(this.s) : super(repaint: Listenable.merge([s.g, s.d, s.d.canli]));

  final _CizimAlaniState s;
  static const _mavi = Color(0xFF5B8DF5);

  void _kagitta(Canvas t, int i, VoidCallback f) {
    final g = s.g, yer = g.yerler[i];
    final o = g.ekrana(yer.topLeft);
    t
      ..save()
      ..clipRect(o & yer.size * g.olcek)
      ..translate(o.dx, o.dy)
      ..scale(g.olcek);
    f();
    t.restore();
  }

  @override
  void paint(Canvas t, Size b) {
    final d = s.d, g = s.g;
    if ((s._is == _Is.ciz || s._is == _Is.sekil) &&
        s._sayfa < g.yerler.length) {
      final o = s._anlikOge();
      if (o != null && o.adet > 0) {
        _kagitta(
          t,
          s._sayfa,
          () => ogeCiz(t, o, s._kagitRengi, s.widget.resimler),
        );
      }
    }
    if (d.secili.isNotEmpty) _secim(t);
    if (s._n.length > 3 && (s._is == _Is.kement || s._kementSolma.value < 1)) {
      _kement(t);
    }
    if (s._silgiYeri != null && (s.a.alanSilgisi || s._geciciSilgi)) {
      t.drawCircle(
        s._silgiYeri!,
        s._silgiYaricapi,
        Paint()
          ..color = const Color(0xFF9A9A9E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    if (s.widget.cetvel.acik) {
      s.widget.cetvel.ciz(
        t,
        koyu: d.belge.sayfalar[g.ortadaki].kagit.renk.koyuMu,
      );
    }
    _lazer(t);
  }

  void _secim(Canvas t) {
    final d = s.d;
    final i = d.belge.sayfalar.indexWhere((x) => x.id == d.secimSayfasi);
    if (i < 0) return;
    final renk = d.belge.sayfalar[i].kagit.renk;
    final yer = s.g.ekrana(s.g.yerler[i].topLeft);
    t
      ..save()
      ..translate(yer.dx, yer.dy)
      ..scale(s.g.olcek);
    if (d.gecici != null) t.transform(d.gecici!.matris);
    for (final o in d.secili) {
      haleCiz(t, o);
    }
    for (final o in d.secili) {
      ogeCiz(t, o, renk, s.widget.resimler);
    }
    t.restore();
    if (s._cercevesiz) return;
    final ilk = d.cerceve!;
    final cizgi = Paint()
      ..color = _mavi
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final beyaz = Paint()..color = const Color(0xFFFFFFFF);
    // Dönerken çerçeve de döner; köşeleri tek tek hesaplanır.
    Offset yerine(Offset p) => yer + (d.gecici?.uygula(p) ?? p) * s.g.olcek;
    final altta = s._donmeAltta(s._ekranda(ilk));
    final kenar = yerine(altta ? ilk.bottomCenter : ilk.topCenter);
    final merkez = yerine(ilk.center);
    var disa = kenar - merkez;
    disa = disa.distance < 1 ? const Offset(0, -1) : disa / disa.distance;
    final dugme = kenar + disa * 40;
    t
      ..drawLine(kenar, dugme, cizgi)
      ..drawPath(
        Path()..addPolygon([
          for (final p in [
            ilk.topLeft,
            ilk.topRight,
            ilk.bottomRight,
            ilk.bottomLeft,
          ])
            yerine(p),
        ], true),
        cizgi,
      );
    for (final p in _CizimAlaniState._tutamaklar(ilk)) {
      t
        ..drawCircle(yerine(p), 4.5, beyaz)
        ..drawCircle(yerine(p), 4.5, cizgi);
    }
    t
      ..drawCircle(dugme, 16, Paint()..color = _mavi)
      ..save()
      ..translate(dugme.dx - 10.8, dugme.dy - 10.8)
      ..scale(.9)
      ..drawPath(
        svgYolu('M18.500 9A7.200 7.200 0 105.200 13M18.800 4.500V9h-4.500'),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  void _kement(Canvas t) {
    final yer = s.g.yerler[math.min(s._sayfa, s.g.yerler.length - 1)].topLeft;
    final l = [for (final p in s._kementNoktalari()) s.g.ekrana(p + yer)];
    final y = Path()..addPolygon(l, s.a.dikdortgenSecim);
    final koyu = s._kagitRengi.koyuMu;
    final p = Paint()
      ..color = (koyu ? const Color(0xFFE8E8EA) : const Color(0xFF4A4A4D))
          .withValues(alpha: s._kementSolma.value)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final m in y.computeMetrics()) {
      for (var u = 0.0; u < m.length; u += 10) {
        t.drawPath(m.extractPath(u, math.min(u + 5, m.length)), p);
      }
    }
  }

  void _lazer(Canvas t) {
    if (s._lazerler.isEmpty && s._lazerNokta == null) return;
    final saydam = 1 - s._solma.value;
    if (saydam <= 0) return;
    t.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, saydam));
    if (s._lazerNokta != null) {
      final o = s.g.ekrana(s._lazerNokta!), c = s._lazerRengi();
      t
        ..drawCircle(o, 13, Paint()..color = c.withValues(alpha: .3))
        ..drawCircle(o, 6, Paint()..color = const Color(0xFFFFFFFF))
        ..drawCircle(
          o,
          6,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }
    void hepsi(double w, Color? renk) {
      for (final l in s._lazerler) {
        final p = Paint()
          ..color = renk ?? l.renk!
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final n = [for (final o in l.noktalar) s.g.ekrana(o)];
        if (n.length == 1) {
          t.drawCircle(n.first, w / 2, Paint()..color = p.color);
          continue;
        }
        t.drawPath(Path()..addPolygon(n, false), p);
      }
    }

    if (s.a.lazer == 1) {
      hepsi(8, null);
      hepsi(3.5, const Color(0xFFFFFFFF));
    } else {
      hepsi(4.5, null);
    }
    t.restore();
  }

  @override
  bool shouldRepaint(_UstBoyaci e) => false;
}
