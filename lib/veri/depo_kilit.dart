part of 'depo.dart';

/// Tek tek kilitlenen sayfa ve klasörler. Kilitli klasörün içindeki her şey
/// kilitlidir; şifrenin kendisi [Kilit] içindedir.
extension DepoKilit on Depo {
  bool klasorKilitli(String? id) => klasorYolu(id).any((k) => k.kilitli);

  bool sayfaKilitli(Sayfa s) => s.kilitli || klasorKilitli(s.klasorId);

  /// Klasörün yolundaki kilitli klasörler.
  Set<String> kilitliUstler(String? id) => {
    for (final k in klasorYolu(id))
      if (k.kilitli) k.id,
  };

  bool get kilitliVar =>
      _sayfalar.values.any((s) => s.kilitli) ||
      _klasorler.values.any((k) => k.kilitli);

  /// Bu klasörlerin birinde kendisi kilitlenmiş sayfa var mı?
  bool kilitliSayfaVar(Set<String> klasorler) =>
      _sayfalar.values.any((s) => s.kilitli && klasorler.contains(s.klasorId));

  /// Seçilenlerin kendisi, içi ya da bulunduğu yer kilitli mi?
  bool secimKilitli(Secim s) {
    if (s.sayfalar.any((id) => _kilitli(_sayfalar[id]))) return true;
    for (final id in s.klasorler) {
      if (klasorKilitli(id)) return true;
      final altlar = altKlasorler(id);
      if (altlar.any((a) => _klasorler[a]?.kilitli ?? false)) return true;
      if (kilitliSayfaVar(altlar)) return true;
    }
    return false;
  }

  bool _kilitli(Sayfa? s) => s != null && sayfaKilitli(s);

  bool alandaKilitli(String alanId) =>
      _sayfalar.values.any((s) => s.alanId == alanId && s.kilitli) ||
      _klasorler.values.any((k) => k.alanId == alanId && k.kilitli);

  Future<void> kilitle(Secim s, bool kilitli) =>
      _topluYaz(s, {'kilitli': kilitli ? 1 : 0});
}
