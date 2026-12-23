import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../veri/kimlik.dart';
import 'cizim_araclari.dart';
import 'cizim_belgesi.dart';
import 'gorunum.dart';
import 'kagit.dart';
import 'ogeler.dart';

/// Çizilen anlık şeylerin (yarım çizgi, kement, lazer) yenilenme sinyali.
class Isaret extends ChangeNotifier {
  void ver() => notifyListeners();
}

/// Çizim sayfasının beyni: belge, geri alma, seçim ve araçlar.
class CizimDenetimi extends ChangeNotifier {
  CizimDenetimi(this._belge, this.araclar) {
    gorunum.belgeKoy(_belge);
  }

  final AracAyarlari araclar;
  final gorunum = Gorunum();
  final canli = Isaret();

  CizimBelgesi _belge;
  CizimBelgesi get belge => _belge;

  static const _enCokAdim = 100;
  final _geri = <CizimBelgesi>[];
  final _ileri = <CizimBelgesi>[];
  bool get geriVar => _geri.isNotEmpty;
  bool get ileriVar => _ileri.isNotEmpty;

  /// Silgi gibi parça parça ilerleyen bir işin başındaki hal.
  CizimBelgesi? _isBasi;

  void isBasla() => _isBasi ??= _belge;

  void isBitir() {
    final b = _isBasi;
    _isBasi = null;
    if (b != null && !identical(b, _belge)) _adimEkle(b);
    notifyListeners();
  }

  void _adimEkle(CizimBelgesi b) {
    _geri.add(b);
    if (_geri.length > _enCokAdim) _geri.removeAt(0);
    _ileri.clear();
  }

  void belgeYaz(CizimBelgesi yeni) {
    if (identical(yeni, _belge)) return;
    if (_isBasi == null) _adimEkle(_belge);
    _koy(yeni);
  }

  void _koy(CizimBelgesi yeni) {
    final yerDegisti =
        yeni.sayfalar.length != _belge.sayfalar.length ||
        [
          for (var i = 0; i < yeni.sayfalar.length; i++)
            yeni.sayfalar[i].boyut != _belge.sayfalar[i].boyut,
        ].contains(true);
    _belge = yeni;
    if (yerDegisti) gorunum.belgeKoy(yeni);
    notifyListeners();
  }

  void geriAl() {
    if (_geri.isEmpty || _isBasi != null) return;
    secimiBirak();
    _ileri.add(_belge);
    _koy(_geri.removeLast());
  }

  void yinele() {
    if (_ileri.isEmpty || _isBasi != null) return;
    secimiBirak();
    _geri.add(_belge);
    _koy(_ileri.removeLast());
  }

  CizimSayfa? sayfaBul(String id) =>
      _belge.sayfalar.where((s) => s.id == id).firstOrNull;

  void ogeEkle(String sayfaId, List<Oge> yeni) {
    final s = sayfaBul(sayfaId);
    if (s == null || yeni.isEmpty) return;
    belgeYaz(_belge.sayfaDegistir(s.degistir(ogeler: [...s.ogeler, ...yeni])));
  }

  /// Öğeleri yerinde değiştirir: boş liste siler, dolu liste yerine koyar.
  void ogeDegistir(String sayfaId, Map<Oge, List<Oge>> m) {
    final s = sayfaBul(sayfaId);
    if (s == null || m.isEmpty) return;
    belgeYaz(
      _belge.sayfaDegistir(
        s.degistir(
          ogeler: [
            for (final o in s.ogeler)
              if (m[o] case final y?) ...y else o,
          ],
        ),
      ),
    );
  }

  /// Üstten başlayarak noktaya değen ilk öğe.
  Oge? ogeBul(String sayfaId, Offset p, double pay, {bool kutular = true}) =>
      sayfaBul(sayfaId)?.ogeler.reversed
          .where((o) => (kutular || o is Cizgi) && o.yakin(p, pay))
          .firstOrNull;

  // Sayfalar

  int sayfaEkle({int? sonra, List<Oge> ogeler = const []}) {
    final i = (sonra ?? gorunum.ortadaki).clamp(0, _belge.sayfalar.length - 1);
    final onceki = _belge.sayfalar[i];
    secimiBirak();
    belgeYaz(
      CizimBelgesi([
        ..._belge.sayfalar.take(i + 1),
        CizimSayfa.yeni(
          onceki.kagit,
          boyut: onceki.boyut,
        ).degistir(ogeler: ogeler),
        ..._belge.sayfalar.skip(i + 1),
      ]),
    );
    return i + 1;
  }

  void sayfaKopyala(int i) {
    final s = _belge.sayfalar[i];
    secimiBirak();
    belgeYaz(
      CizimBelgesi([
        ..._belge.sayfalar.take(i + 1),
        s.degistir(id: yeniKimlik()),
        ..._belge.sayfalar.skip(i + 1),
      ]),
    );
  }

  /// Son kalan sayfa silinmez, boşaltılır.
  void sayfaSil(int i) {
    secimiBirak();
    if (_belge.sayfalar.length == 1) return sayfayiBosalt(i);
    belgeYaz(CizimBelgesi([..._belge.sayfalar]..removeAt(i)));
  }

  void sayfayiBosalt(int i) {
    final s = _belge.sayfalar[i];
    if (s.bos) return;
    secimiBirak();
    belgeYaz(_belge.sayfaDegistir(s.degistir(ogeler: const [])));
  }

  void sayfaTasi(int i, int hedef) {
    if (hedef < 0 || hedef >= _belge.sayfalar.length || i == hedef) return;
    secimiBirak();
    final l = [..._belge.sayfalar];
    l.insert(hedef, l.removeAt(i));
    belgeYaz(CizimBelgesi(l));
  }

  void kagitYaz(int i, Kagit k) {
    final s = _belge.sayfalar[i];
    if (s.kagit == k || s.arka != null) return;
    belgeYaz(_belge.sayfaDegistir(s.degistir(kagit: k)));
  }

  // Seçim

  String? secimSayfasi;
  List<Oge> secili = const [];
  Set<Oge> _gizli = const {};

  /// Seçili öğeler üst katmanda çizilir, alttakinde atlanır.
  Set<Oge> get gizli => _gizli;

  /// Sürüklerken seçimin uğradığı, henüz yazılmamış değişiklik.
  Donusum? gecici;

  Rect? get cerceve => secili.isEmpty
      ? null
      : secili
            .map((o) => o.sinir)
            .reduce((a, b) => a.expandToInclude(b))
            .inflate(6);

  void sec(String sayfaId, List<Oge> l) {
    if (l.isEmpty) return secimiBirak();
    secimSayfasi = sayfaId;
    secili = l;
    _gizli = Set.identity()..addAll(l);
    gecici = null;
    canli.ver();
    notifyListeners();
  }

  void secimiBirak() {
    if (secili.isEmpty) return;
    secili = const [];
    _gizli = const {};
    secimSayfasi = null;
    gecici = null;
    canli.ver();
    notifyListeners();
  }

  /// Sürükleme bitince değişikliği yazar. Seçimin ortası başka bir kâğıda
  /// geldiyse öğeler o kâğıda geçer.
  void geciciyiYaz() {
    final d = gecici, sayfa = secimSayfasi;
    gecici = null;
    if (d == null || sayfa == null || secili.isEmpty) return;
    final yeni = [for (final o in secili) o.donustur(d)];
    final i = _belge.sayfalar.indexWhere((s) => s.id == sayfa);
    if (i < 0) return;
    final yer = gorunum.yerler[i];
    final orta =
        yeni.map((o) => o.sinir).reduce((a, b) => a.expandToInclude(b)).center +
        yer.topLeft;
    final hedef = gorunum.yerler.indexWhere(
      (r) => r.inflate(Gorunum.ara / 2).contains(orta),
    );
    if (hedef < 0 || hedef == i) {
      ogeDegistir(sayfa, {
        for (var k = 0; k < yeni.length; k++) secili[k]: [yeni[k]],
      });
      return sec(sayfa, yeni);
    }
    final fark = Donusum.tasi(yer.topLeft - gorunum.yerler[hedef].topLeft);
    final giden = [for (final o in yeni) o.donustur(fark)];
    final hedefId = _belge.sayfalar[hedef].id;
    isBasla();
    ogeDegistir(sayfa, {for (final o in secili) o: const []});
    ogeEkle(hedefId, giden);
    isBitir();
    sec(hedefId, giden);
  }

  void seciliyiSil() {
    final s = secimSayfasi;
    if (s == null) return;
    final l = secili;
    secimiBirak();
    ogeDegistir(s, {for (final o in l) o: const []});
  }

  /// Uygulama açık kaldıkça çizimler arasında da taşınabilir.
  static List<Oge> pano = const [];

  void kopyala() => pano = secili;

  void kes() {
    kopyala();
    seciliyiSil();
  }

  /// Kopyayı [yer] noktasına, verilmediyse eskisinin biraz yanına koyar.
  void yapistir({Offset? yer}) {
    if (pano.isEmpty) return;
    final i = yer == null ? gorunum.ortadaki : gorunum.sayfaSirasi(yer);
    final kutu = pano
        .map((o) => o.sinir)
        .reduce((a, b) => a.expandToInclude(b));
    final s = _belge.sayfalar[i];
    var tasi = const Offset(22, 26);
    if (yer != null) {
      tasi = gorunum.belgeye(yer) - gorunum.yerler[i].topLeft - kutu.center;
    } else {
      final son = kutu.shift(tasi), kagit = Offset.zero & s.boyut;
      if (!kagit.contains(son.center)) {
        tasi = kagit.center - kutu.center;
      }
    }
    final yeni = [for (final o in pano) o.donustur(Donusum.tasi(tasi))];
    secimiBirak();
    ogeEkle(s.id, yeni);
    // Arka arkaya yapıştırılanlar üst üste binmesin.
    if (yer == null) pano = yeni;
    sec(s.id, yeni);
  }

  /// Kementin içinde kalan öğeler.
  List<Oge> kementte(String sayfaId, List<Offset> kement) {
    final s = sayfaBul(sayfaId);
    if (s == null || kement.length < 3) return const [];
    bool ic(Offset p) {
      var c = false;
      for (var i = 0, j = kement.length - 1; i < kement.length; j = i++) {
        final a = kement[i], b = kement[j];
        if ((a.dy > p.dy) != (b.dy > p.dy) &&
            p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
          c = !c;
        }
      }
      return c;
    }

    final kutu = kement.fold(
      Rect.fromPoints(kement.first, kement.first),
      (r, o) => Rect.fromLTRB(
        math.min(r.left, o.dx),
        math.min(r.top, o.dy),
        math.max(r.right, o.dx),
        math.max(r.bottom, o.dy),
      ),
    );
    return [
      for (final o in s.ogeler)
        if (o.sinir.overlaps(kutu) &&
            (araclar.kismenSec ? o.ornekler.any(ic) : o.ornekler.every(ic)))
          o,
    ];
  }

  /// Bir dokunuşta silinen her şey tek geri alma adımıdır.
  void silgi(String sayfaId, Offset a, Offset b, double yaricap) {
    final s = sayfaBul(sayfaId);
    if (s == null) return;
    final m = Map<Oge, List<Oge>>.identity();
    for (final o in s.ogeler) {
      if (o is! Cizgi || (araclar.yalnizFosforlu && !o.tur.fosforlu)) continue;
      if (araclar.alanSilgisi) {
        final k = o.sil(a, b, yaricap);
        if (k.length != 1 || !identical(k.first, o)) m[o] = k;
      } else {
        // Hızlı geçişte iki nokta arasındaki çizgiler de silinsin.
        final n = math.max(1, ((b - a).distance / yaricap).ceil());
        for (var i = 0; i <= n; i++) {
          if (o.yakin(Offset.lerp(a, b, i / n)!, yaricap)) {
            m[o] = const [];
            break;
          }
        }
      }
    }
    ogeDegistir(sayfaId, m);
  }

  void aracSec(Arac a) {
    if (araclar.arac == a) return;
    secimiBirak();
    araclar.arac = a;
    notifyListeners();
  }

  /// Araç ayarı değişti; şerit ve panel yenilensin.
  void ayarDegisti() => notifyListeners();

  @override
  void dispose() {
    gorunum.dispose();
    canli.dispose();
    super.dispose();
  }
}
