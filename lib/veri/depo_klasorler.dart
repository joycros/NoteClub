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
  int klasorSayfaSayisi(String id) => (_sayilar ??= _say())[id] ?? 0;

  /// Seçimle birlikte gidecek sayfalar; hem kendisi hem klasörü seçili olan
  /// sayfa bir kez sayılır.
  int secimSayfaSayisi(Secim s) => _sayfalar.values
      .where(
        (p) =>
            p.silinme == null &&
            !_klasorCopte(p.klasorId) &&
            (s.sayfalar.contains(p.id) ||
                klasorYolu(p.klasorId).any((k) => s.klasorler.contains(k.id))),
      )
      .length;

  Map<String, int> _say() {
    final m = <String, int>{};
    for (final s in _sayfalar.values) {
      if (s.silinme != null) continue;
      final yol = klasorYolu(s.klasorId);
      if (yol.any((k) => k.silinme != null)) continue;
      for (final k in yol) {
        m[k.id] = (m[k.id] ?? 0) + 1;
      }
    }
    return m;
  }

  /// Yeni klasörün baştaki rengi. Ayarlar › Klasör renkleri belirler:
  /// başta sekiz renk sırayla gelir, alt klasör üstünün rengini alır.
  VurguRenk yeniKlasorRengi(String? ustId, [String? alanId]) {
    final ust = _klasorler[ustId];
    if (ust != null && ayar('alt_klasor_rengi') != 'kendi') return ust.renk;
    final a = alanId ?? alan.id;
    final n = _klasorler.values
        .where((k) => k.alanId == a && k.ustId == ustId)
        .length;
    const hepsi = VurguRenk.values;
    return switch (ayar('klasor_rengi')) {
      'ayni' => VurguRenk.bul(ayar('klasor_rengi_secilen')),
      // Pencere açıkken renk zıplamasın diye rastgelelik sayıya bağlıdır.
      'rastgele' => hepsi[math.Random(n * 31 + a.hashCode).nextInt(8)],
      _ => hepsi[n % hepsi.length],
    };
  }

  /// [renk] boşsa kendiliğinden gelen renk kullanılır.
  Future<Klasor> klasorEkle(
    String ad, {
    VurguRenk? renk,
    String? ustId,
    String? alanId,
  }) async {
    final t = Depo._simdi();
    final m = <String, Object?>{
      'id': yeniKimlik(),
      'alan_id': _klasorler[ustId]?.alanId ?? alanId ?? alan.id,
      'ust_id': ustId,
      'ad': ad.trim(),
      'renk': (renk ?? yeniKlasorRengi(ustId, alanId)).ad,
      'renk_elle': renk == null ? 0 : 1,
      'kilitli': 0,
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
