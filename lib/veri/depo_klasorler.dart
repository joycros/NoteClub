part of 'depo.dart';

extension DepoKlasorler on Depo {
  Klasor? klasorBul(String? id) => _klasorler[id];

  /// Bir klasörün (boşsa kitaplığın) içindeki klasörler, ada göre.
  List<Klasor> klasorler({String? ustId, String? alanId}) {
    final a = alanId ?? alan.id;
    return _klasorler.values
        .where((k) => k.alanId == a && k.ustId == ustId && k.silinme == null)
        .toList()
      ..sort((x, y) => x.olusturma.compareTo(y.olusturma));
  }

  /// En üstten başlayarak klasörün yolu.
  List<Klasor> klasorYolu(String? id) {
    final l = <Klasor>[];
    for (var k = _klasorler[id]; k != null; k = _klasorler[k.ustId]) {
      if (l.contains(k)) break;
      l.insert(0, k);
    }
    return l;
  }

  /// "Okul › Fizik" gibi, not başlığının altında görünen yol.
  String yolYazisi(String alanId, String? klasorId) => [
    _alanlar[alanId]?.ad ?? '',
    for (final k in klasorYolu(klasorId)) k.ad,
  ].join(' › ');

  /// Kendisi ya da üstlerinden biri çöpteyse klasör görünmez.
  bool _klasorCopte(String? id) => klasorYolu(id).any((k) => k.silinme != null);

  /// Klasörün ve alt klasörlerinin çöpte olmayan sayfa sayısı.
  int klasorSayfaSayisi(String id) => _sayfalar.values
      .where(
        (s) =>
            !_copte(s) &&
            s.klasorId != null &&
            klasorYolu(s.klasorId).any((k) => k.id == id),
      )
      .length;

  Future<Klasor> klasorEkle(
    String ad, {
    required VurguRenk renk,
    String? ustId,
    String? alanId,
  }) async {
    final t = Depo._simdi();
    final m = <String, Object?>{
      'id': yeniKimlik(),
      'alan_id': _klasorler[ustId]?.alanId ?? alanId ?? alan.id,
      'ust_id': ustId,
      'ad': ad.trim(),
      'renk': renk.ad,
      'olusturma': t,
      'degisme': t,
      'silinme': null,
    };
    await _db.insert('klasorler', m);
    final k = _klasorler[m['id']! as String] = Klasor.oku(m);
    _bildir();
    return k;
  }
}
