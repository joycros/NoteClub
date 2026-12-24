import 'dart:convert';

import '../dil/dil.dart';
import '../ortak/renkler.dart';

/// Kitaplıkta duran sayfa türleri.
enum SayfaTuru {
  not('not', 'Not', 'Adsız not', VurguRenk.sari),
  cizim('cizim', 'Çizim', 'Adsız çizim', VurguRenk.mavi),
  ses('ses', 'Ses', 'Adsız ses', VurguRenk.mercan),
  resim('resim', 'Resim', 'Adsız resimler', VurguRenk.yesil),
  pdf('pdf', 'PDF', 'Adsız PDF', VurguRenk.pembe);

  const SayfaTuru(this.kod, this._ad, this._adsiz, this.renk);
  final String kod;
  final String _ad;
  String get ad => _ad.tr;
  final String _adsiz;
  String get adsiz => _adsiz.tr;
  final VurguRenk renk;

  static SayfaTuru bul(String? kod) =>
      values.firstWhere((t) => t.kod == kod, orElse: () => SayfaTuru.not);

  static bool tanir(String? kod) => values.any((t) => t.kod == kod);
}

DateTime zaman(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms! as int);
DateTime? zamanYa(Object? ms) => ms == null ? null : zaman(ms);

/// Çalışma alanı: kendi klasörleri, sayfaları ve çöpü olan ayrı bölüm.
class Alan {
  const Alan({
    required this.id,
    required this.ad,
    required this.simge,
    required this.renk,
    required this.sira,
    required this.olusturma,
    required this.degisme,
    this.silinme,
  });

  factory Alan.oku(Map<String, Object?> m) => Alan(
    id: m['id']! as String,
    ad: m['ad']! as String,
    simge: m['simge'] as String?,
    renk: m['renk'] as String?,
    sira: m['sira']! as int,
    olusturma: zaman(m['olusturma']),
    degisme: zaman(m['degisme']),
    silinme: zamanYa(m['silinme']),
  );

  final String id;
  final String ad;

  /// Seçilmiş simgenin adı; boşsa adın ilk harfi gösterilir.
  final String? simge;
  final String? renk;
  final int sira;
  final DateTime olusturma;
  final DateTime degisme;
  final DateTime? silinme;
}

class Klasor {
  const Klasor({
    required this.id,
    required this.alanId,
    required this.ustId,
    required this.ad,
    required this.renk,
    required this.renkElle,
    required this.kilitli,
    required this.olusturma,
    required this.degisme,
    this.silinme,
  });

  factory Klasor.oku(Map<String, Object?> m) => Klasor(
    id: m['id']! as String,
    alanId: m['alan_id']! as String,
    ustId: m['ust_id'] as String?,
    ad: m['ad']! as String,
    renk: VurguRenk.bul(m['renk'] as String?),
    renkElle: m['renk_elle'] == 1,
    kilitli: m['kilitli'] == 1,
    olusturma: zaman(m['olusturma']),
    degisme: zaman(m['degisme']),
    silinme: zamanYa(m['silinme']),
  );

  final String id;
  final String alanId;
  final String? ustId;
  final String ad;
  final VurguRenk renk;

  /// Renk elle seçildi mi? Seçilmediyse alt klasör üstünün rengini izler.
  final bool renkElle;

  /// Klasörün kendisi kilitli mi? İçindekilerin durumu için
  /// [DepoKilit.klasorKilitli] kullanılır.
  final bool kilitli;
  final DateTime olusturma;
  final DateTime degisme;
  final DateTime? silinme;
}

/// Listelerde kullanılan sayfa bilgisi. İçerik ayrı okunur.
class Sayfa {
  const Sayfa({
    required this.id,
    required this.alanId,
    required this.klasorId,
    required this.tur,
    this.yabanci = false,
    required this.baslik,
    required this.ozet,
    required this.simge,
    required this.renk,
    required this.sabit,
    required this.kilitli,
    required this.ek,
    required this.olusturma,
    required this.degisme,
    this.acilma,
    this.silinme,
  });

  factory Sayfa.oku(Map<String, Object?> m) => Sayfa(
    id: m['id']! as String,
    alanId: m['alan_id']! as String,
    klasorId: m['klasor_id'] as String?,
    tur: SayfaTuru.bul(m['tur'] as String?),
    yabanci: !SayfaTuru.tanir(m['tur'] as String?),
    baslik: m['baslik']! as String,
    ozet: m['ozet']! as String,
    simge: m['simge'] as String?,
    renk: m['renk'] as String?,
    sabit: m['sabit'] == 1,
    kilitli: m['kilitli'] == 1,
    ek: _ekOku(m['ek'] as String?),
    olusturma: zaman(m['olusturma']),
    degisme: zaman(m['degisme']),
    acilma: zamanYa(m['acilma']),
    silinme: zamanYa(m['silinme']),
  );

  static Map<String, Object?> _ekOku(String? s) {
    if (s == null || s == '{}') return const {};
    try {
      return Map<String, Object?>.from(jsonDecode(s) as Map);
    } on Object {
      return const {};
    }
  }

  static const sutunlar = [
    'id',
    'alan_id',
    'klasor_id',
    'tur',
    'baslik',
    'ozet',
    'simge',
    'renk',
    'sabit',
    'kilitli',
    'ek',
    'olusturma',
    'degisme',
    'acilma',
    'silinme',
  ];

  final String id;
  final String alanId;
  final String? klasorId;
  final SayfaTuru tur;

  /// Daha yeni bir sürümün sayfa türü. Listede durur, taşınır, kopyalanır,
  /// yedeğe girer; ama burada açılmaz ki içeriği bozulmasın.
  final bool yabanci;
  final String baslik;

  /// İçeriğin düz yazı hali; listede ve aramada kullanılır.
  final String ozet;
  final String? simge;
  final String? renk;
  final bool sabit;

  /// Sayfanın kendisi kilitli mi? Klasöründen gelen kilit için
  /// [DepoKilit.sayfaKilitli] kullanılır.
  final bool kilitli;

  /// Türe özel küçük bilgiler (ses süresi, sayfa sayısı...).
  final Map<String, Object?> ek;
  final DateTime olusturma;
  final DateTime degisme;
  final DateTime? acilma;
  final DateTime? silinme;

  String get gorunenAd => baslik.trim().isEmpty ? tur.adsiz : baslik.trim();
}

/// Sayfanın eski bir hali; yazısı ayrıca okunur.
class Surum {
  const Surum({
    required this.id,
    required this.baslik,
    required this.ozet,
    required this.zaman,
  });

  factory Surum.oku(Map<String, Object?> m) => Surum(
    id: m['id']! as String,
    baslik: m['baslik']! as String,
    ozet: m['ozet']! as String,
    zaman: _an(m['zaman']),
  );

  final String id;
  final String baslik;
  final String ozet;
  final DateTime zaman;
}

DateTime _an(Object? ms) => zaman(ms);

/// Görev ya da etkinlik. Çalışma alanlarından bağımsızdır.
class Gorev {
  const Gorev({
    required this.id,
    required this.no,
    required this.etkinlik,
    required this.ad,
    required this.gun,
    required this.saat,
    required this.renk,
    required this.tamam,
    required this.olusturma,
  });

  factory Gorev.oku(Map<String, Object?> m) => Gorev(
    id: m['id']! as String,
    no: m['no']! as int,
    etkinlik: m['tur'] == 'etkinlik',
    ad: m['ad']! as String,
    gun: gunOku(m['gun']! as String),
    saat: m['saat'] as int?,
    renk: VurguRenk.bul(m['renk'] as String?),
    tamam: zamanYa(m['tamam']),
    olusturma: zaman(m['olusturma']),
  );

  static String gunYaz(DateTime g) =>
      '${g.year.toString().padLeft(4, '0')}-'
      '${g.month.toString().padLeft(2, '0')}-'
      '${g.day.toString().padLeft(2, '0')}';

  static DateTime gunOku(String s) {
    final d = DateTime.tryParse(s) ?? DateTime(2000);
    return DateTime(d.year, d.month, d.day);
  }

  final String id;

  /// Bildirimin numarası; her görevde ayrıdır.
  final int no;
  final bool etkinlik;
  final String ad;
  final DateTime gun;

  /// Gece yarısından beri geçen dakika; boşsa saatsiz.
  final int? saat;
  final VurguRenk renk;
  final DateTime? tamam;
  final DateTime olusturma;

  bool get bitti => tamam != null;

  /// Hatırlatma anı. Yaz saatine geçişte atlanan saat ileri kayar.
  DateTime? get an => saat == null
      ? null
      : DateTime(gun.year, gun.month, gun.day, saat! ~/ 60, saat! % 60);

  Map<String, Object?> get yaz => {
    'id': id,
    'no': no,
    'tur': etkinlik ? 'etkinlik' : 'gorev',
    'ad': ad,
    'gun': gunYaz(gun),
    'saat': saat,
    'renk': renk.ad,
    'tamam': tamam?.millisecondsSinceEpoch,
    'olusturma': olusturma.millisecondsSinceEpoch,
  };
}
