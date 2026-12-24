import 'dart:convert';

import '../dil/dil.dart';
import '../veri/depo.dart';
import 'ogeler.dart';

enum Arac {
  kalem('Kalem'),
  fosforlu('Fosforlu'),
  silgi('Silgi'),
  sec('Seç'),
  lazer('Lazer işaretçi'),
  stil('Stili değiştir'),
  sekil('Şekil');

  const Arac(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

enum SekilTuru {
  daire('Daire'),
  dikdortgen('Dikdörtgen'),
  ucgen('Üçgen'),
  ok('Ok'),
  cizgi('Düz çizgi');

  const SekilTuru(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

/// Kalem ya da fosforlunun bütün ayarları; hazır kalem olarak da saklanır.
class KalemAyari {
  const KalemAyari({
    required this.tur,
    required this.kalinlik,
    required this.renk,
    this.opaklik = 100,
    this.hat = HatTuru.duz,
    this.duzlestir = false,
    this.metneUy = false,
  });

  static KalemAyari oku(Object? o, KalemAyari yoksa) {
    if (o is! Map) return yoksa;
    final tur = CizgiTuru.values.where((t) => t.name == o['t']).firstOrNull;
    if (tur == null || tur.fosforlu != yoksa.tur.fosforlu) return yoksa;
    int sayi(String k, int y) => o[k] is int ? o[k] as int : y;
    return KalemAyari(
      tur: tur,
      kalinlik: sayi('w', yoksa.kalinlik).clamp(1, 100),
      renk: sayi('r', yoksa.renk),
      // Eski sürümde kalemin koyuluğu yoktu, hep 100 yazılırdı.
      opaklik: yoksa.tur.fosforlu || o['y'] == 1
          ? sayi('o', yoksa.opaklik).clamp(1, 100)
          : yoksa.opaklik,
      hat:
          HatTuru.values.where((h) => h.name == o['h']).firstOrNull ??
          HatTuru.duz,
      duzlestir: o['d'] == true,
      metneUy: o['m'] == true,
    );
  }

  final CizgiTuru tur;

  /// Paneldeki 1–100 arası numara.
  final int kalinlik;
  final int renk;
  final int opaklik;
  final HatTuru hat;
  final bool duzlestir;

  /// Fosforlu: kalınlık, altındaki yazı satırının boyuna uyar.
  final bool metneUy;

  /// Koyuluğu elle ayarlanan kalemler.
  bool get koyuluklu => tur.fosforlu || tur == CizgiTuru.kursun;

  /// Çizginin gerçek koyuluğu, 0–1.
  double get etkinOpaklik => koyuluklu
      ? opaklik / 100
      : tur == CizgiTuru.firca
      ? .9
      : 1;

  Map<String, Object?> get yaz => {
    't': tur.name,
    'w': kalinlik,
    'r': renk,
    'o': opaklik,
    'h': hat.name,
    'd': duzlestir,
    if (metneUy) 'm': true,
    'y': 1,
  };

  KalemAyari degistir({
    CizgiTuru? tur,
    int? kalinlik,
    int? renk,
    int? opaklik,
    HatTuru? hat,
    bool? duzlestir,
    bool? metneUy,
  }) => KalemAyari(
    tur: tur ?? this.tur,
    kalinlik: kalinlik ?? this.kalinlik,
    renk: renk ?? this.renk,
    opaklik: opaklik ?? this.opaklik,
    hat: hat ?? this.hat,
    duzlestir: duzlestir ?? this.duzlestir,
    metneUy: metneUy ?? this.metneUy,
  );

  @override
  bool operator ==(Object other) =>
      other is KalemAyari &&
      other.tur == tur &&
      other.kalinlik == kalinlik &&
      other.renk == renk &&
      other.opaklik == opaklik &&
      other.hat == hat &&
      other.duzlestir == duzlestir &&
      other.metneUy == metneUy;
  @override
  int get hashCode =>
      Object.hash(tur, kalinlik, renk, opaklik, hat, duzlestir, metneUy);
}

const _ilkKalem = KalemAyari(
  tur: CizgiTuru.tukenmez,
  kalinlik: 40,
  renk: 0,
  opaklik: 75,
);
const _ilkFosfor = KalemAyari(
  tur: CizgiTuru.fosforUclu,
  kalinlik: 50,
  renk: 2,
  opaklik: 45,
);

/// Bütün araçların ayarları. Çizimler arasında ortaktır, uygulama kapanınca
/// da kalır.
class AracAyarlari {
  Arac arac = Arac.kalem;
  KalemAyari kalem = _ilkKalem;
  KalemAyari fosforlu = _ilkFosfor;

  bool alanSilgisi = false;
  int silgiBoyu = 30;
  bool yalnizFosforlu = false;

  bool dikdortgenSecim = false;
  bool kismenSec = true;

  /// 0 düz, 1 beyaz içli, 2 nokta.
  int lazer = 0;
  bool gokkusagi = false;
  int lazerRengi = 0;

  int stilKalinligi = 50;
  int stilRengi = 4;

  SekilTuru sekil = SekilTuru.daire;
  int sekilKalinligi = 35;
  int sekilRengi = 3;

  /// Boşsa kendiliğinden: ekran kalemi görülene kadar parmak çizer.
  bool? parmakla;
  bool kalemGoruldu = false;

  List<KalemAyari> hazirKalemler = [];
  List<int> sonRenkler = [];

  /// Araç şeridinin sırası ve gizlenenler; boşsa ilk hali. Adlar saklanır.
  List<String> seritSirasi = [];
  Set<String> seritGizli = {};

  bool get parmakCizer => parmakla ?? !kalemGoruldu;

  KalemAyari get etkinKalem => arac == Arac.fosforlu ? fosforlu : kalem;

  static const _anahtar = 'cizim_araclari';

  AracAyarlari();

  factory AracAyarlari.oku(Depo depo) {
    final a = AracAyarlari();
    final Map<Object?, Object?> m;
    try {
      m = jsonDecode(depo.ayar(_anahtar) ?? '{}') as Map<Object?, Object?>;
    } on Object {
      return a;
    }
    List<Object?> liste(String k) => m[k] is List ? m[k]! as List : const [];
    int sayi(String k, int y, [int alt = 1, int ust = 100]) =>
        m[k] is int ? (m[k]! as int).clamp(alt, ust) : y;
    int renk(String k, int y) => m[k] is int ? m[k]! as int : y;
    a
      ..kalem = KalemAyari.oku(m['kalem'], a.kalem)
      ..fosforlu = KalemAyari.oku(m['fosforlu'], a.fosforlu)
      ..alanSilgisi = m['alanSilgisi'] == true
      ..silgiBoyu = sayi('silgiBoyu', 30)
      ..yalnizFosforlu = m['yalnizFosforlu'] == true
      ..dikdortgenSecim = m['dikdortgenSecim'] == true
      ..kismenSec = m['kismenSec'] != false
      ..lazer = sayi('lazer', 0, 0, 2)
      ..gokkusagi = m['gokkusagi'] == true
      ..lazerRengi = renk('lazerRengi', 0)
      ..stilKalinligi = sayi('stilKalinligi', 50)
      ..stilRengi = renk('stilRengi', 4)
      ..sekil =
          SekilTuru.values.where((s) => s.name == m['sekil']).firstOrNull ??
          SekilTuru.daire
      ..sekilKalinligi = sayi('sekilKalinligi', 35)
      ..sekilRengi = renk('sekilRengi', 3)
      ..parmakla = m['parmakla'] as bool?
      ..kalemGoruldu = m['kalemGoruldu'] == true
      ..sonRenkler = [
        for (final r in liste('sonRenkler'))
          if (r is int) r,
      ]
      ..seritSirasi = [for (final x in liste('seritSirasi')) '$x']
      ..seritGizli = {for (final x in liste('seritGizli')) '$x'}
      ..hazirKalemler = [
        for (final k in liste('hazirKalemler'))
          KalemAyari.oku(
            k,
            '${k is Map ? k['t'] : ''}'.startsWith('fosfor')
                ? _ilkFosfor
                : _ilkKalem,
          ),
      ];
    return a;
  }

  Future<void> yaz(Depo depo) => depo.ayarYaz(
    _anahtar,
    jsonEncode({
      'kalem': kalem.yaz,
      'fosforlu': fosforlu.yaz,
      'alanSilgisi': alanSilgisi,
      'silgiBoyu': silgiBoyu,
      'yalnizFosforlu': yalnizFosforlu,
      'dikdortgenSecim': dikdortgenSecim,
      'kismenSec': kismenSec,
      'lazer': lazer,
      'gokkusagi': gokkusagi,
      'lazerRengi': lazerRengi,
      'stilKalinligi': stilKalinligi,
      'stilRengi': stilRengi,
      'sekil': sekil.name,
      'sekilKalinligi': sekilKalinligi,
      'sekilRengi': sekilRengi,
      'parmakla': parmakla,
      'kalemGoruldu': kalemGoruldu,
      'sonRenkler': sonRenkler,
      'seritSirasi': seritSirasi,
      'seritGizli': [...seritGizli],
      'hazirKalemler': [for (final k in hazirKalemler) k.yaz],
    }),
  );
}
