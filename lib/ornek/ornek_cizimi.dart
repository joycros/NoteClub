import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../cizim/cizim_araclari.dart';
import '../cizim/cizim_belgesi.dart';
import '../cizim/kagit.dart';
import '../cizim/kalem_izi.dart';
import '../cizim/murekkep.dart';
import '../cizim/ogeler.dart';
import '../cizim/sekiller.dart';

/// Hazır el yazısı: her yazı, kalemin gittiği yolların listesidir
/// (x, y, x, y...; 200 birim bir harf boyudur). `araclar/ornek/el_yazisi.py`
/// hazırlar.
typedef ElYazisi = Map<String, List<List<num>>>;

const _mercan = 0, _sari = 1, _yesil = 3, _turkuaz = 4, _mavi = 5, _lila = 6;
const _ana = Murekkep.ana;

/// Örneklerdeki çizimler. Uygulamada elle çizilenle aynı öğelerden oluşur;
/// silinir, taşınır, rengi değişir.
class OrnekCizimi {
  OrnekCizimi(this.el, this.kagitRengi);
  final ElYazisi el;
  final KagitRengi kagitRengi;

  Kagit _kagit(KagitDeseni d) => Kagit(desen: d, renk: kagitRengi);

  /// Kâğıda yazılmış gibi: başta ve sonda kalem hafiftir.
  static Cizgi _kalem(
    CizgiTuru tur,
    List<Offset> l, {
    required int renk,
    required double numara,
    HatTuru hat = HatTuru.duz,
    double opaklik = 1,
    bool kapali = false,
    bool koseli = false,
  }) {
    final n = Float32List(l.length * 3);
    for (final (i, o) in l.indexed) {
      final t = l.length == 1 ? .5 : i / (l.length - 1);
      n[i * 3] = o.dx;
      n[i * 3 + 1] = o.dy;
      n[i * 3 + 2] = kapali
          ? .5
          : .3 + .34 * math.sin(math.pi * (.12 + t * .8));
    }
    return Cizgi(
      tur: tur,
      hat: hat,
      renk: renk,
      kalinlik: tur.kalinlik(numara),
      opaklik: opaklik,
      noktalar: n,
      kapali: kapali,
      koseli: koseli,
      gercek: gercekKalemler.contains(tur),
    );
  }

  /// [yer] yazının başladığı taban çizgisi.
  List<Cizgi> _yaz(
    String ad,
    Offset yer,
    double boy, {
    CizgiTuru tur = CizgiTuru.dolma,
    int renk = _ana,
    double numara = 6,
  }) => [
    for (final s in el[ad] ?? const <List<num>>[])
      _kalem(
        tur,
        [
          for (var i = 0; i + 1 < s.length; i += 2)
            yer + Offset(s[i] * boy / 200, s[i + 1] * boy / 200),
        ],
        renk: renk,
        numara: numara,
      ),
  ];

  double _en(String ad, double boy) {
    var en = 0.0;
    for (final s in el[ad] ?? const <List<num>>[]) {
      for (var i = 0; i < s.length; i += 2) {
        en = math.max(en, s[i] * boy / 200);
      }
    }
    return en;
  }

  static List<Offset> _dalga(
    Offset a,
    double en, {
    double boy = 6,
    double tur = 3,
    int adet = 40,
  }) => [
    for (var i = 0; i <= adet; i++)
      a + Offset(en * i / adet, -math.sin(i / adet * tur * 2 * math.pi) * boy),
  ];

  static List<Offset> _yay(
    Offset m,
    double rx,
    double ry,
    double a,
    double b,
  ) => [
    for (var i = 0; i <= 14; i++)
      m +
          Offset(
            math.cos(a + (b - a) * i / 14) * rx,
            math.sin(a + (b - a) * i / 14) * ry,
          ),
  ];

  static Cizgi _sekil(
    SekilTuru t,
    Offset a,
    Offset b,
    int renk, [
    double kalinlik = 2.2,
  ]) => sekilYap(t, a, b, renk: renk, kalinlik: kalinlik);

  /// Fizik notundaki hız zaman grafiği.
  CizimBelgesi grafik() {
    const o = Offset(76, 236);
    Offset n(double t, double v) => o + Offset(t * 62, -v * 23);
    return CizimBelgesi([
      // Notta kâğıdın tamamı görünür; grafiğin altında boşluk kalmasın.
      CizimSayfa.yeni(
        _kagit(KagitDeseni.kareli),
        boyut: const Size(420, 300),
      ).degistir(
        ogeler: [
          // Alan, ucu geniş bir fosforluyla taranmış.
          for (var i = 0; i < 9; i++)
            _kalem(
              CizgiTuru.fosforYuvarlak,
              [
                n(.35 + i * .43, .12),
                n(.35 + i * .43, math.max(.2, (.35 + i * .43) * 2 - .5)),
              ],
              renk: _yesil,
              numara: 42,
              opaklik: .42,
            ),
          _sekil(SekilTuru.ok, o + const Offset(-14, 0), n(4.75, 0), _ana),
          _sekil(SekilTuru.ok, o + const Offset(0, 14), n(0, 9.2), _ana),
          _kalem(
            CizgiTuru.tukenmez,
            [for (var i = 0; i <= 8; i++) n(i * .5, i * 1.0)],
            renk: _mavi,
            numara: 30,
          ),
          _kalem(
            CizgiTuru.kursun,
            [n(4, 0), n(4, 4), n(4, 8)],
            renk: _ana,
            numara: 10,
            hat: HatTuru.kesikli,
          ),
          _kalem(
            CizgiTuru.kursun,
            [n(0, 8), n(2, 8), n(4, 8)],
            renk: _ana,
            numara: 10,
            hat: HatTuru.kesikli,
          ),
          ..._yaz('v', n(0, 8.7) + const Offset(-30, 0), 30),
          ..._yaz('t', n(4.75, 0) + const Offset(-4, 28), 30),
          ..._yaz('8', n(0, 8) + const Offset(-24, 8), 24),
          ..._yaz('4', n(4, 0) + const Offset(-6, 26), 24),
          ..._yaz(
            'a = 2',
            n(1.15, 6.1),
            30,
            tur: CizgiTuru.tukenmez,
            renk: _mavi,
            numara: 12,
          ),
        ],
      ),
    ]);
  }

  /// Çizim örneği: kalemler ve su döngüsü.
  CizimBelgesi ornek() => CizimBelgesi([_kalemler(), _suDongusu()]);

  CizimSayfa _kalemler() {
    const kalemler = [
      ('Dolma kalem', CizgiTuru.dolma, _mavi, 14.0),
      ('Tükenmez', CizgiTuru.tukenmez, _ana, 10.0),
      ('Kurşun kalem', CizgiTuru.kursun, _ana, 16.0),
      ('Keçeli', CizgiTuru.keceli, _mercan, 10.0),
      ('Fırça', CizgiTuru.firca, _lila, 12.0),
      ('Kaligrafi kalemi', CizgiTuru.kaligrafi, _turkuaz, 12.0),
    ];
    final baslikEni = _en('baslik', 44);
    final vurguEni = _en('vurgu', 30);
    return CizimSayfa.yeni(_kagit(KagitDeseni.kareli)).degistir(
      ogeler: [
        ..._yaz(
          'baslik',
          const Offset(30, 62),
          44,
          tur: CizgiTuru.kaligrafi,
          renk: _lila,
          numara: 10,
        ),
        _kalem(
          CizgiTuru.firca,
          _dalga(const Offset(30, 80), baslikEni, boy: 3, tur: 2),
          renk: _sari,
          numara: 16,
        ),
        for (final (i, (ad, tur, renk, numara)) in kalemler.indexed) ...[
          ..._yaz(
            ad,
            Offset(34, 122 + i * 34),
            26,
            tur: tur,
            renk: renk,
            numara: tur == CizgiTuru.kursun ? 14 : 5,
          ),
          _kalem(
            tur,
            _dalga(
              Offset(238, 116 + i * 34),
              144,
              boy: 8,
              tur: 3 + (i % 3) * .5,
            ),
            renk: renk,
            numara: numara,
          ),
        ],
        _kalem(
          CizgiTuru.fosforUclu,
          [
            const Offset(28, 335),
            Offset(34 + vurguEni / 2, 333),
            Offset(40 + vurguEni, 335),
          ],
          renk: _sari,
          numara: 60,
          opaklik: .45,
        ),
        ..._yaz(
          'vurgu',
          const Offset(34, 343),
          30,
          tur: CizgiTuru.tukenmez,
          numara: 9,
        ),
        ..._yaz('sekil', const Offset(34, 396), 30, numara: 8),
        _sekil(
          SekilTuru.daire,
          const Offset(36, 416),
          const Offset(100, 480),
          _mercan,
        ),
        _sekil(
          SekilTuru.dikdortgen,
          const Offset(122, 420),
          const Offset(194, 476),
          _mavi,
        ),
        _sekil(
          SekilTuru.ucgen,
          const Offset(214, 416),
          const Offset(284, 478),
          _yesil,
        ),
        _sekil(
          SekilTuru.ok,
          const Offset(304, 474),
          const Offset(382, 420),
          _ana,
        ),
        // Güneş
        _sekil(
          SekilTuru.daire,
          const Offset(66, 516),
          const Offset(106, 556),
          _sari,
          3,
        ),
        for (var i = 0; i < 10; i++)
          _kalem(
            CizgiTuru.keceli,
            [
              const Offset(86, 536) + Offset.fromDirection(i * math.pi / 5, 27),
              const Offset(86, 536) +
                  Offset.fromDirection(i * math.pi / 5, i.isEven ? 39 : 34),
            ],
            renk: _sari,
            numara: 9,
          ),
        _kalem(
          CizgiTuru.dolma,
          _yay(const Offset(86, 537), 9, 7, .3, math.pi - .3),
          renk: _ana,
          numara: 8,
        ),
        for (final x in [79.0, 93.0])
          _kalem(
            CizgiTuru.keceli,
            [Offset(x, 530), Offset(x + .5, 531)],
            renk: _ana,
            numara: 10,
          ),
        // Çiçekler
        for (final (x, y, renk) in [
          (188.0, 528.0, _mercan),
          (236.0, 540.0, _lila),
          (280.0, 526.0, _mavi),
        ]) ...[
          _kalem(
            CizgiTuru.firca,
            [Offset(x, y + 9), Offset(x + 3, y + 24), Offset(x, 576)],
            renk: _yesil,
            numara: 12,
          ),
          _kalem(
            CizgiTuru.firca,
            [Offset(x + 2, 566), Offset(x + 12, 560), Offset(x + 18, 550)],
            renk: _yesil,
            numara: 14,
          ),
          for (var i = 0; i < 5; i++)
            _kalem(
              CizgiTuru.keceli,
              _yay(
                Offset(x, y) +
                    Offset.fromDirection(i * 2 * math.pi / 5 - math.pi / 2, 8),
                5,
                5,
                0,
                2 * math.pi,
              ),
              renk: renk,
              numara: 9,
            ),
          _kalem(
            CizgiTuru.keceli,
            [Offset(x, y), Offset(x + .5, y + .5)],
            renk: _sari,
            numara: 28,
          ),
        ],
        _kalem(
          CizgiTuru.kursun,
          _dalga(const Offset(150, 577), 232, boy: 2, tur: 5),
          renk: _yesil,
          numara: 20,
        ),
      ],
    );
  }

  CizimSayfa _suDongusu() {
    List<Offset> bulut(Offset m, double b) => [
      ..._yay(m + Offset(-34 * b, 4 * b), 18 * b, 16 * b, math.pi * .5, 4.5),
      ..._yay(m + Offset(-10 * b, -14 * b), 21 * b, 20 * b, 3.4, 5.6),
      ..._yay(m + Offset(20 * b, -8 * b), 18 * b, 17 * b, 4.2, 6.6),
      ..._yay(m + Offset(38 * b, 6 * b), 15 * b, 14 * b, 5, math.pi * 2.5),
    ];
    final yogunEni = _en('yogun', 24);
    return CizimSayfa.yeni(_kagit(KagitDeseni.noktali)).degistir(
      ogeler: [
        ..._yaz(
          'su',
          const Offset(30, 62),
          44,
          tur: CizgiTuru.kaligrafi,
          renk: _mavi,
          numara: 10,
        ),
        _kalem(
          CizgiTuru.firca,
          _dalga(const Offset(30, 80), _en('su', 44), boy: 3, tur: 2),
          renk: _turkuaz,
          numara: 16,
        ),
        // Güneş
        _sekil(
          SekilTuru.daire,
          const Offset(40, 116),
          const Offset(92, 168),
          _sari,
          3,
        ),
        for (var i = 0; i < 12; i++)
          _kalem(
            CizgiTuru.keceli,
            [
              const Offset(66, 142) + Offset.fromDirection(i * math.pi / 6, 34),
              const Offset(66, 142) +
                  Offset.fromDirection(i * math.pi / 6, i.isEven ? 48 : 42),
            ],
            renk: _sari,
            numara: 10,
          ),
        // Bulutlar
        _kalem(
          CizgiTuru.keceli,
          bulut(const Offset(196, 176), .9),
          renk: _ana,
          numara: 8,
          kapali: true,
        ),
        _kalem(
          CizgiTuru.keceli,
          bulut(const Offset(322, 190), 1.15),
          renk: _ana,
          numara: 8,
          kapali: true,
        ),
        for (var i = 0; i < 4; i++)
          _kalem(
            CizgiTuru.fosforYuvarlak,
            [Offset(286, 178 + i * 9.4), Offset(354, 178 + i * 9.4)],
            renk: _mavi,
            numara: 6,
            opaklik: .28,
          ),
        ..._yaz('yogun', Offset((420 - yogunEni) / 2 + 20, 122), 24, numara: 6),
        // Yağmur
        for (var i = 0; i < 6; i++)
          _kalem(
            CizgiTuru.tukenmez,
            [
              Offset(292 + i * 15, 224),
              Offset(286 + i * 15, 252),
              Offset(280 + i * 15, 280 + (i % 2) * 12),
            ],
            renk: _mavi,
            numara: 16,
            hat: HatTuru.kesikli,
          ),
        ..._yaz(
          'yagis',
          Offset(math.min(296, 400 - _en('yagis', 24)), 326),
          24,
          numara: 6,
        ),
        // Dağlar
        _kalem(
          CizgiTuru.keceli,
          const [
            Offset(210, 470),
            Offset(262, 372),
            Offset(292, 418),
            Offset(330, 352),
            Offset(404, 470),
          ],
          renk: _yesil,
          numara: 16,
        ),
        _kalem(
          CizgiTuru.keceli,
          const [
            Offset(312, 384),
            Offset(324, 394),
            Offset(332, 382),
            Offset(342, 393),
            Offset(351, 385),
          ],
          renk: _ana,
          numara: 7,
        ),
        // Dağdan denize inen su
        _sekil(
          SekilTuru.ok,
          const Offset(286, 446),
          const Offset(226, 488),
          _mavi,
        ),
        // Deniz
        for (var i = 0; i < 4; i++)
          _kalem(
            CizgiTuru.firca,
            _dalga(Offset(28, 496 + i * 20), 364, boy: 5, tur: 5 + i * .5),
            renk: i.isEven ? _mavi : _turkuaz,
            numara: 14,
          ),
        ..._yaz('deniz', const Offset(170, 586), 24, numara: 6),
        // Buharlaşma
        for (final x in [84.0, 116.0, 148.0]) ...[
          _kalem(
            CizgiTuru.dolma,
            [
              for (var i = 0; i <= 20; i++)
                Offset(x + math.sin(i / 20 * 4 * math.pi) * 5, 474 - i * 9.0),
            ],
            renk: _mercan,
            numara: 16,
          ),
          _kalem(
            CizgiTuru.dolma,
            [Offset(x - 8, 306), Offset(x, 293), Offset(x + 8, 306)],
            renk: _mercan,
            numara: 16,
          ),
        ],
        ..._yaz('buhar', const Offset(40, 274), 24, numara: 6),
        // Rüzgâr: bulut dağa doğru gider
        _sekil(
          SekilTuru.ok,
          const Offset(242, 188),
          const Offset(268, 188),
          _ana,
        ),
      ],
    );
  }
}
