import 'dart:convert';

import '../veri/depo.dart';
import '../veri/kimlik.dart';
import '../veri/modeller.dart';

/// Kaydın bir anına bağlı yazı.
class SesNotu {
  const SesNotu({required this.id, required this.an, required this.metin});
  SesNotu.yeni(this.an, this.metin) : id = yeniKimlik();

  final String id;
  final Duration an;
  final String metin;

  SesNotu degistir({String? metin, Duration? an}) =>
      SesNotu(id: id, an: an ?? this.an, metin: metin ?? this.metin);
}

/// Ses sayfasının içeriği. Sayfa kaydında düz yazı (JSON) olarak durur.
class SesIcerigi {
  const SesIcerigi({
    this.dosya,
    this.ham,
    this.sure = Duration.zero,
    this.notlar = const [],
    this.isaretler = const [],
  });

  /// Tanınmayan ya da bozuk içerik boş sayılır; sayfa yine açılır.
  factory SesIcerigi.oku(String s) {
    if (s.isEmpty) return const SesIcerigi();
    try {
      final m = jsonDecode(s) as Map;
      return SesIcerigi(
        dosya: m['dosya'] as String?,
        ham: m['ham'] as String?,
        sure: Duration(milliseconds: m['sure'] as int? ?? 0),
        notlar: [
          for (final n in m['notlar'] as List? ?? const [])
            SesNotu(
              id: (n as Map)['id'] as String,
              an: Duration(milliseconds: n['an'] as int),
              metin: n['metin'] as String,
            ),
        ],
        isaretler: [
          for (final i in m['isaretler'] as List? ?? const [])
            Duration(milliseconds: i as int),
        ],
      );
    } on Object {
      return const SesIcerigi();
    }
  }

  final String? dosya;

  /// Süren ya da yarım kalmış kaydın ham dosyası.
  final String? ham;
  final Duration sure;
  final List<SesNotu> notlar;
  final List<Duration> isaretler;

  bool get bos =>
      dosya == null && ham == null && notlar.isEmpty && isaretler.isEmpty;

  String get yaz => jsonEncode({
    'v': 1,
    'dosya': ?dosya,
    'ham': ?ham,
    'sure': sure.inMilliseconds,
    'notlar': [
      for (final n in notlar)
        {'id': n.id, 'an': n.an.inMilliseconds, 'metin': n.metin},
    ],
    'isaretler': [for (final i in isaretler) i.inMilliseconds],
  });

  String get ozet => notlar.map((n) => n.metin).join('\n');

  SesIcerigi kayitBitti(String? dosya, Duration sure) => SesIcerigi(
    dosya: dosya,
    sure: sure,
    notlar: notlar,
    isaretler: isaretler,
  );

  SesIcerigi notEkle(SesNotu n) =>
      _yeni(notlar: [...notlar, n]..sort((a, b) => a.an.compareTo(b.an)));
  SesIcerigi notDegis(SesNotu n) =>
      _yeni(notlar: [for (final x in notlar) x.id == n.id ? n : x]);
  SesIcerigi notSil(String id) => _yeni(
    notlar: [
      for (final x in notlar)
        if (x.id != id) x,
    ],
  );

  /// Aynı saniyeye ikinci işaret konmaz.
  SesIcerigi isaretle(Duration an) =>
      isaretler.any((i) => i.inSeconds == an.inSeconds)
      ? this
      : _yeni(isaretler: [...isaretler, an]..sort());
  SesIcerigi isaretSil(Duration an) => _yeni(
    isaretler: [
      for (final i in isaretler)
        if (i != an) i,
    ],
  );

  SesIcerigi _yeni({List<SesNotu>? notlar, List<Duration>? isaretler}) =>
      SesIcerigi(
        dosya: dosya,
        ham: ham,
        sure: sure,
        notlar: notlar ?? this.notlar,
        isaretler: isaretler ?? this.isaretler,
      );
}

/// Ses sayfasını yazmanın tek yolu. Kayıt biterken yazılan not kaybolmasın
/// diye değişiklikler sıraya girer ve hep son halin üstüne yazılır.
extension SesKaydiDepo on Depo {
  static final _siralar = Expando<Future<void>>();

  Future<SesIcerigi> sesOku(String id) async =>
      SesIcerigi.oku(await icerikOku(id));

  Future<SesIcerigi> sesDegistir(String id, SesIcerigi Function(SesIcerigi) f) {
    final is_ = (_siralar[this] ?? Future.value()).then((_) async {
      final eski = await sesOku(id), yeni = f(eski);
      if (identical(eski, yeni)) return eski;
      await sayfaKaydet(
        id,
        icerik: yeni.yaz,
        ozet: yeni.ozet,
        ek: {'sure': yeni.sure.inMilliseconds, 'ham': ?yeni.ham},
      );
      return yeni;
    });
    _siralar[this] = is_.then((_) {}, onError: (_) {});
    return is_;
  }

  Future<Sayfa> sesSayfasiEkle(
    SesIcerigi i, {
    required String baslik,
    String? klasorId,
  }) => sayfaEkle(
    SayfaTuru.ses,
    klasorId: klasorId,
    baslik: baslik,
    icerik: i.yaz,
    ozet: i.ozet,
    ek: {'sure': i.sure.inMilliseconds, 'ham': ?i.ham},
  );
}
