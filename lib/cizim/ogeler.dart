import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import 'cizgi_yolu.dart';
import 'kalem_izi.dart';

/// Düzlemde taşıma, döndürme ve büyütme.
class Donusum {
  const Donusum(this.a, this.b, this.c, this.d, this.e, this.f);

  static const yok = Donusum(1, 0, 0, 1, 0, 0);

  factory Donusum.tasi(Offset o) => Donusum(1, 0, 0, 1, o.dx, o.dy);

  /// [merkez] çevresinde döndürüp büyütür, sonra [tasi] kadar kaydırır.
  factory Donusum.cevre(
    Offset merkez, {
    double aci = 0,
    double olcekX = 1,
    double? olcekY,
    Offset tasi = Offset.zero,
  }) {
    final cs = math.cos(aci), sn = math.sin(aci), oy = olcekY ?? olcekX;
    final a = cs * olcekX, b = sn * olcekX, c = -sn * oy, d = cs * oy;
    return Donusum(
      a,
      b,
      c,
      d,
      merkez.dx + tasi.dx - a * merkez.dx - c * merkez.dy,
      merkez.dy + tasi.dy - b * merkez.dx - d * merkez.dy,
    );
  }

  final double a, b, c, d, e, f;

  Offset uygula(Offset p) =>
      Offset(a * p.dx + c * p.dy + e, b * p.dx + d * p.dy + f);

  /// Alanın kaç kat büyüdüğünün kökü: çizgi kalınlığı bununla çarpılır.
  double get olcek => math.sqrt((a * d - b * c).abs());
  double get aci => math.atan2(b, a);

  Float64List get matris =>
      Float64List.fromList([a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, e, f, 0, 1]);
}

/// Sayfadaki her şey: çizgi, resim, yazı. Hiçbiri sonradan değişmez;
/// değişiklik yeni bir öğe üretir. Geri alma bu sayede basit kalır.
sealed class Oge {
  Rect get sinir;
  Oge donustur(Donusum d);

  /// Kement hesabı için öğenin üstündeki noktalar.
  List<Offset> get ornekler;

  /// Nokta öğeye [pay] kadar yakın mı?
  bool yakin(Offset p, double pay);
}

enum CizgiTuru {
  dolma('Dolma kalem', .09),
  tukenmez('Tükenmez', .07),
  kursun('Kurşun kalem', .055),
  keceli('Keçeli', .14),
  firca('Fırça', .2),
  fosforUclu('Uçlu fosforlu', .2),
  fosforYuvarlak('Yuvarlak fosforlu', .2),
  sekil('Şekil', .09),
  // Kayıtta sıra numarası yazılır: yeni tür hep sona eklenir.
  kaligrafi('Kaligrafi kalemi', .2);

  const CizgiTuru(this._ad, this.carpan);
  final String _ad;
  String get ad => _ad.tr;

  /// Panel numarasını (1–100) kâğıttaki kalınlığa çeviren çarpan.
  final double carpan;

  bool get fosforlu => this == fosforUclu || this == fosforYuvarlak;
  double kalinlik(double numara) => numara * carpan + (fosforlu ? 8 : 1);
}

enum HatTuru {
  duz('Düz@çizgi'),
  incelen('İncelen'),
  kesikli('Kesikli'),
  noktali('Noktalı');

  const HatTuru(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

class Cizgi extends Oge {
  Cizgi({
    required this.tur,
    required this.renk,
    required this.kalinlik,
    required this.noktalar,
    this.hat = HatTuru.duz,
    this.opaklik = 1,
    this.koseli = false,
    this.kapali = false,
    this.uc = 0,
    this.gercek = false,
  });

  final CizgiTuru tur;
  final HatTuru hat;
  final int renk;
  final double kalinlik;
  final double opaklik;

  /// x, y, basınç üçlüleri.
  final Float32List noktalar;

  /// Köşeler yumuşatılmaz (dikdörtgen, ok gibi).
  final bool koseli;
  final bool kapali;

  /// Kaligrafi ucunun kâğıda göre fazladan dönüklüğü (radyan, 0–π).
  /// Çizgi döndürülünce ucu da döner, biçimi bozulmaz.
  final double uc;

  /// Kalem kendi mantığıyla mı çizilir (v1.0.5 ve sonrası)? Eski çizgiler
  /// çizildikleri gibi görünmeye devam eder.
  final bool gercek;

  int get adet => noktalar.length ~/ 3;
  Offset nokta(int i) => Offset(noktalar[i * 3], noktalar[i * 3 + 1]);
  double basinc(int i) => noktalar[i * 3 + 2];

  /// Boyanacak yol. [dolgu] doğruysa içi boyanır, değilse çizgi çekilir.
  late final ({Path yol, bool dolgu}) cizim = cizgiYolu(this);

  /// [gercek] çizginin üst üste boyanacak katları.
  late final katlar = kalemKatlari(this);

  @override
  late final Rect sinir = () {
    var sol = double.infinity, ust = double.infinity;
    var sag = -double.infinity, alt = -double.infinity;
    for (var i = 0; i < noktalar.length; i += 3) {
      final x = noktalar[i], y = noktalar[i + 1];
      if (x < sol) sol = x;
      if (x > sag) sag = x;
      if (y < ust) ust = y;
      if (y > alt) alt = y;
    }
    return Rect.fromLTRB(
      sol,
      ust,
      sag,
      alt,
    ).inflate(kalinlik / 2 * _enCokEn + .5);
  }();

  /// Çizginin en dolgun yerinin [kalinlik]a oranı.
  double get _enCokEn {
    final kesik = hat == HatTuru.kesikli || hat == HatTuru.noktali;
    if (kesik && adet > 1) return 1;
    if (hat == HatTuru.incelen) return tur.fosforlu || adet < 2 ? 1 : 1.9;
    if (tur == CizgiTuru.sekil || tur.fosforlu) return 1;
    var p = 0.0;
    for (var i = 2; i < noktalar.length; i += 3) {
      p = math.max(p, noktalar[i]);
    }
    return math.max(1, gercek ? kalemEni(tur, p) : .2 + 1.6 * p);
  }

  Cizgi kopya({
    Float32List? noktalar,
    int? renk,
    double? kalinlik,
    bool? kapali,
    double? uc,
  }) => Cizgi(
    tur: tur,
    hat: hat,
    renk: renk ?? this.renk,
    kalinlik: kalinlik ?? this.kalinlik,
    opaklik: opaklik,
    noktalar: noktalar ?? this.noktalar,
    koseli: koseli,
    kapali: kapali ?? this.kapali,
    uc: uc ?? this.uc,
    gercek: gercek,
  );

  @override
  Cizgi donustur(Donusum d) {
    final n = Float32List(noktalar.length);
    for (var i = 0; i < n.length; i += 3) {
      final x = noktalar[i], y = noktalar[i + 1];
      n[i] = d.a * x + d.c * y + d.e;
      n[i + 1] = d.b * x + d.d * y + d.f;
      n[i + 2] = noktalar[i + 2];
    }
    return kopya(
      noktalar: n,
      kalinlik: math.max(.2, kalinlik * d.olcek),
      uc: tur == CizgiTuru.kaligrafi ? (uc + d.aci) % math.pi : null,
    );
  }

  @override
  List<Offset> get ornekler {
    final n = adet;
    if (n <= 24 && !koseli) return [for (var i = 0; i < n; i++) nokta(i)];
    // Uzun kenarlı şekillerde köşeler yetmez: yol boyunca eşit aralık.
    var boy = 0.0;
    final parca = <double>[];
    final son = kapali ? n : n - 1;
    for (var i = 0; i < son; i++) {
      final l = (nokta((i + 1) % n) - nokta(i)).distance;
      parca.add(l);
      boy += l;
    }
    if (boy == 0) return [nokta(0)];
    final s = <Offset>[];
    var i = 0, gecen = 0.0;
    for (var k = 0; k <= 24; k++) {
      final hedef = boy * k / 24;
      while (i < son - 1 && gecen + parca[i] < hedef) {
        gecen += parca[i++];
      }
      final t = parca[i] == 0 ? 0.0 : (hedef - gecen) / parca[i];
      s.add(Offset.lerp(nokta(i), nokta((i + 1) % n), t.clamp(0, 1))!);
    }
    return s;
  }

  @override
  bool yakin(Offset p, double pay) {
    final m = pay + kalinlik / 2;
    if (!sinir.inflate(pay).contains(p)) return false;
    final n = adet;
    if (n == 1) return (nokta(0) - p).distance <= m;
    for (var i = 0; i < (kapali ? n : n - 1); i++) {
      if (parcayaUzaklik(p, nokta(i), nokta((i + 1) % n)) <= m) return true;
    }
    return false;
  }

  /// Silginin [a]–[b] arasındaki geçişinden kalan parçalar. Değmediyse aynı
  /// çizgiyi tek başına döndürür.
  List<Cizgi> sil(Offset a, Offset b, double yaricap) {
    final m = yaricap + math.min(kalinlik * .3, yaricap);
    if (!Rect.fromPoints(a, b).inflate(m).overlaps(sinir)) return [this];
    final n = adet;
    if (n == 1) return parcayaUzaklik(nokta(0), a, b) <= m ? [] : [this];
    final parcalar = <List<double>>[];
    var acik = <double>[];
    var silindi = false;
    void ekle(double x, double y, double p) {
      if (parcayaUzaklik(Offset(x, y), a, b) <= m) {
        silindi = true;
        if (acik.isNotEmpty) parcalar.add(acik);
        acik = [];
      } else {
        acik.addAll([x, y, p]);
      }
    }

    final adim = math.max(yaricap / 4, .5);
    ekle(noktalar[0], noktalar[1], noktalar[2]);
    for (var i = 0; i < (kapali ? n : n - 1); i++) {
      final u = nokta(i), j = (i + 1) % n, v = nokta(j);
      final uzun = (v - u).distance;
      // Yalnız silgiye yakın parça sıklaştırılır.
      if (uzun > adim && ikiParcaUzakligi(u, v, a, b) <= m) {
        final k = (uzun / adim).ceil();
        for (var s = 1; s < k; s++) {
          final t = s / k, o = Offset.lerp(u, v, t)!;
          ekle(o.dx, o.dy, basinc(i) + (basinc(j) - basinc(i)) * t);
        }
      }
      ekle(v.dx, v.dy, basinc(j));
    }
    if (acik.isNotEmpty) parcalar.add(acik);
    if (!silindi) return [this];
    // Kapalı şekilde baş ile son aynı yerdir, kesilmediyse birleşir.
    if (kapali && parcalar.length > 1) {
      final ilk = parcalar.first, son = parcalar.last;
      if (ilk[0] == noktalar[0] &&
          ilk[1] == noktalar[1] &&
          son[son.length - 3] == noktalar[0] &&
          son[son.length - 2] == noktalar[1]) {
        parcalar
          ..removeLast()
          ..[0] = [...son, ...ilk.skip(3)];
      }
    }
    return [
      for (final l in parcalar)
        if (l.length >= 6)
          kopya(noktalar: Float32List.fromList(l), kapali: false),
    ];
  }
}

/// Bu sürümün tanımadığı öğe (daha yeni bir Noteclub'dan). Gösterilmez,
/// seçilmez ama kaydı olduğu gibi durur; yeni sürümde açılınca yerindedir.
class BilinmeyenOge extends Oge {
  BilinmeyenOge(this.kayit);
  final Uint8List kayit;

  @override
  Rect get sinir => Rect.zero;
  @override
  BilinmeyenOge donustur(Donusum d) => this;
  @override
  List<Offset> get ornekler => const [];
  @override
  bool yakin(Offset p, double pay) => false;
}

/// Döndürülebilen dikdörtgen öğelerin ortak yanı.
sealed class KutuOge extends Oge {
  KutuOge(this.merkez, this.en, this.boy, this.aci);

  final Offset merkez;
  final double en;
  final double boy;
  final double aci;

  List<Offset> get koseler {
    final d = Donusum.cevre(Offset.zero, aci: aci, tasi: merkez);
    return [
      for (final (x, y) in const [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)])
        d.uygula(Offset(x * en, y * boy)),
    ];
  }

  @override
  late final Rect sinir = () {
    final k = koseler;
    return Rect.fromLTRB(
      k.map((o) => o.dx).reduce(math.min),
      k.map((o) => o.dy).reduce(math.min),
      k.map((o) => o.dx).reduce(math.max),
      k.map((o) => o.dy).reduce(math.max),
    );
  }();

  @override
  List<Offset> get ornekler => [
    merkez,
    for (final k in koseler) Offset.lerp(k, merkez, .08)!,
  ];

  @override
  bool yakin(Offset p, double pay) {
    final o = Donusum.cevre(Offset.zero, aci: -aci).uygula(p - merkez);
    return o.dx.abs() <= en / 2 + pay && o.dy.abs() <= boy / 2 + pay;
  }
}

class ResimOge extends KutuOge {
  ResimOge({
    required this.dosya,
    required Offset merkez,
    required double en,
    required double boy,
    double aci = 0,
  }) : super(merkez, en, boy, aci);

  final String dosya;

  @override
  ResimOge donustur(Donusum d) => ResimOge(
    dosya: dosya,
    merkez: d.uygula(merkez),
    en: en * d.olcek,
    boy: boy * d.olcek,
    aci: aci + d.aci,
  );
}

class YaziOge extends KutuOge {
  YaziOge._(
    this.metin,
    this.renk,
    this.boyut,
    Offset merkez,
    double en,
    double boy,
    double aci,
  ) : super(merkez, en, boy, aci);

  factory YaziOge({
    required String metin,
    required int renk,
    required double boyut,
    required Offset merkez,
    double aci = 0,
    double enFazla = 360,
  }) {
    final p = _yerlestir(metin, const Color(0xFF000000), enFazla / boyut * 20);
    final k = boyut / 20;
    final y = YaziOge._(
      metin,
      renk,
      boyut,
      merkez,
      p.longestLine * k + 2,
      p.height * k,
      aci,
    ).._satirEni = enFazla / boyut * 20;
    p.dispose();
    return y;
  }

  final String metin;
  final int renk;
  final double boyut;

  /// Yazının sarıldığı genişlik; 20 birimlik harf boyuna göre.
  double _satirEni = 360;
  double get enFazla => _satirEni * boyut / 20;

  static Paragraph _yerlestir(String metin, Color c, double en) {
    final b =
        ParagraphBuilder(
            ParagraphStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              textDirection: yaziYonu(metin),
            ),
          )
          ..pushStyle(
            TextStyle(color: c, fontFamily: 'Inter', fontSize: 20, height: 1.3),
          )
          ..addText(metin);
    final p = b.build()..layout(ParagraphConstraints(width: en));
    // Sağdan başlayan yazı kutunun sağına değil, kendi genişliğine dayanır.
    if (yaziYonu(metin) == TextDirection.rtl) {
      p.layout(ParagraphConstraints(width: p.longestLine.ceilToDouble() + 1));
    }
    return p;
  }

  final _bellek = <int, Paragraph>{};

  /// Yazı her büyüklükte aynı satırlara bölünsün diye hep 20 birimle dizilir.
  Paragraph paragraf(Color c) =>
      _bellek.putIfAbsent(c.toARGB32(), () => _yerlestir(metin, c, _satirEni));

  @override
  YaziOge donustur(Donusum d) => YaziOge._(
    metin,
    renk,
    boyut * d.olcek,
    d.uygula(merkez),
    en * d.olcek,
    boy * d.olcek,
    aci + d.aci,
  ).._satirEni = _satirEni;

  YaziOge degistir({String? metin, int? renk}) => YaziOge(
    metin: metin ?? this.metin,
    renk: renk ?? this.renk,
    boyut: boyut,
    merkez: merkez,
    aci: aci,
    enFazla: enFazla,
  );
}

/// [p] noktasının [a]–[b] doğru parçasına uzaklığı.
double parcayaUzaklik(Offset p, Offset a, Offset b) {
  final v = b - a, l = v.distanceSquared;
  if (l == 0) return (p - a).distance;
  final t = (((p.dx - a.dx) * v.dx + (p.dy - a.dy) * v.dy) / l).clamp(0.0, 1.0);
  return (p - (a + v * t)).distance;
}

double ikiParcaUzakligi(Offset a, Offset b, Offset c, Offset d) {
  double yon(Offset p, Offset q, Offset r) =>
      (q.dx - p.dx) * (r.dy - p.dy) - (q.dy - p.dy) * (r.dx - p.dx);
  if (yon(a, b, c) * yon(a, b, d) < 0 && yon(c, d, a) * yon(c, d, b) < 0) {
    return 0;
  }
  return [
    parcayaUzaklik(a, c, d),
    parcayaUzaklik(b, c, d),
    parcayaUzaklik(c, a, b),
    parcayaUzaklik(d, a, b),
  ].reduce(math.min);
}
