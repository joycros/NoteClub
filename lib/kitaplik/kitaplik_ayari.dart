import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

enum Siralama {
  degisme('Son değişen'),
  isim('Ad'),
  tur('Tür');

  const Siralama(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

enum Gorunum {
  liste('Liste'),
  kutular('Kutular');

  const Gorunum(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

/// Kitaplığın sırası ve görünüşü; bütün klasörlerde aynıdır ve saklanır.
extension KitaplikAyari on Depo {
  Siralama get siralama =>
      Siralama.values.where((s) => s.name == ayar('siralama')).firstOrNull ??
      Siralama.degisme;

  Gorunum get gorunum =>
      Gorunum.values.where((g) => g.name == ayar('gorunum')).firstOrNull ??
      Gorunum.liste;

  Future<void> siralamaYaz(Siralama s) => ayarYaz('siralama', s.name);
  Future<void> gorunumYaz(Gorunum g) => ayarYaz('gorunum', g.name);

  List<Sayfa> sirali(List<Sayfa> l) => switch (siralama) {
    Siralama.degisme => [...l]..sort((a, b) => b.degisme.compareTo(a.degisme)),
    Siralama.isim => [...l]..sort((a, b) => adSirala(a.gorunenAd, b.gorunenAd)),
    Siralama.tur =>
      [...l]..sort((a, b) {
        final t = a.tur.index - b.tur.index;
        return t != 0 ? t : b.degisme.compareTo(a.degisme);
      }),
  };

  List<Klasor> siraliKlasor(List<Klasor> l) => siralama == Siralama.isim
      ? ([...l]..sort((a, b) => adSirala(a.ad, b.ad)))
      : l;

  /// Klasörün ve altındakilerin [tur] türündeki sayfaları.
  List<Sayfa> turunSayfalari(SayfaTuru tur, String? klasorId) {
    final alt = klasorId == null ? null : altKlasorler(klasorId);
    return [
      for (final s in sayfalar)
        if (s.tur == tur && (alt == null || alt.contains(s.klasorId))) s,
    ];
  }
}
