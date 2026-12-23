/// Kitaplıkta duran sayfa türleri.
enum SayfaTuru {
  not('not', 'Not'),
  cizim('cizim', 'Çizim'),
  ses('ses', 'Ses'),
  resim('resim', 'Resim'),
  pdf('pdf', 'PDF');

  const SayfaTuru(this.kod, this.ad);
  final String kod;
  final String ad;

  static SayfaTuru bul(String? kod) =>
      values.firstWhere((t) => t.kod == kod, orElse: () => SayfaTuru.not);
}

DateTime zaman(Object? ms) => DateTime.fromMillisecondsSinceEpoch(ms! as int);
DateTime? zamanYa(Object? ms) => ms == null ? null : zaman(ms);

/// Listelerde kullanılan sayfa bilgisi. İçerik ayrı okunur.
class Sayfa {
  const Sayfa({
    required this.id,
    required this.tur,
    required this.baslik,
    required this.ozet,
    required this.olusturma,
    required this.degisme,
    this.silinme,
  });

  factory Sayfa.oku(Map<String, Object?> m) => Sayfa(
    id: m['id']! as String,
    tur: SayfaTuru.bul(m['tur'] as String?),
    baslik: m['baslik']! as String,
    ozet: m['ozet']! as String,
    olusturma: zaman(m['olusturma']),
    degisme: zaman(m['degisme']),
    silinme: zamanYa(m['silinme']),
  );

  static const sutunlar = [
    'id',
    'tur',
    'baslik',
    'ozet',
    'olusturma',
    'degisme',
    'silinme',
  ];

  final String id;
  final SayfaTuru tur;
  final String baslik;

  /// İçeriğin düz yazı hali; listede ve aramada kullanılır.
  final String ozet;
  final DateTime olusturma;
  final DateTime degisme;
  final DateTime? silinme;

  String get gorunenAd => baslik.trim().isEmpty ? 'Adsız not' : baslik.trim();
}
