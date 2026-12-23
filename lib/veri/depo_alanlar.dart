part of 'depo.dart';

/// Çalışma alanları. Silinen alan kendi çöp kutusunda bütün olarak bekler:
/// içindeki sayfa, klasör ve alanın kendi çöpü hiç değişmez.
extension DepoAlanlar on Depo {
  List<Alan> get alanlar =>
      _alanlar.values.where((a) => a.silinme == null).toList()
        ..sort((a, b) => a.sira.compareTo(b.sira));

  List<Alan> get silinenAlanlar =>
      _alanlar.values.where((a) => a.silinme != null).toList()
        ..sort((a, b) => b.silinme!.compareTo(a.silinme!));

  Alan? alanBul(String id) => _alanlar[id];

  /// Açık olan çalışma alanı. Kayıtlı seçim silinmişse ilk alan kullanılır.
  Alan get alan {
    final secili = _alanlar[ayar('alan') ?? ''];
    return secili != null && secili.silinme == null ? secili : alanlar.first;
  }

  Future<void> alanSec(String id) => ayarYaz('alan', id);

  /// Alanın çöpte olmayan sayfa sayısı.
  int alanSayfaSayisi(String alanId) =>
      _sayfalar.values.where((s) => s.alanId == alanId && !_copte(s)).length;

  Future<Alan> alanEkle(String ad, {String? simge, String? renk}) async {
    final t = Depo._simdi();
    final m = <String, Object?>{
      'id': yeniKimlik(),
      'ad': ad.trim(),
      'simge': simge,
      'renk': renk,
      'sira': _alanlar.values.fold<int>(
        0,
        (e, a) => a.sira >= e ? a.sira + 1 : e,
      ),
      'olusturma': t,
      'degisme': t,
      'silinme': null,
    };
    await _db.insert('alanlar', m);
    final a = _alanlar[m['id']! as String] = Alan.oku(m);
    await alanSec(a.id);
    _bildir();
    return a;
  }

  Future<void> alanDuzenle(
    String id, {
    required String ad,
    required String? simge,
    required String? renk,
  }) => _alanYaz(id, {'ad': ad.trim(), 'simge': simge, 'renk': renk});

  /// Son kalan alan silinemez; o durumda yanlış döner.
  Future<bool> alanSil(String id) async {
    if (alanlar.length < 2 || _alanlar[id]?.silinme != null) return false;
    final acikti = alan.id == id;
    await _alanYaz(id, {'silinme': Depo._simdi()});
    // Seçim de değişir; yoksa alan geri gelince kendiliğinden açılırdı.
    if (acikti) await alanSec(alan.id);
    return true;
  }

  Future<void> alanGeriGetir(String id) => _alanYaz(id, {'silinme': null});

  /// Çöpteki alanı içindeki her şeyle birlikte kalıcı olarak siler.
  Future<void> alanYokEt(String id) async {
    if (_alanlar[id]?.silinme == null) return;
    await _db.delete('alanlar', where: 'id = ?', whereArgs: [id]);
    _alanlar.remove(id);
    _klasorler.removeWhere((_, k) => k.alanId == id);
    _sayfalar.removeWhere((_, s) => s.alanId == id);
    _bildir();
  }

  Future<void> _alanYaz(String id, Map<String, Object?> m) async {
    final y = await _satirYaz('alanlar', id, {...m, 'degisme': Depo._simdi()});
    if (y == null) return;
    _alanlar[id] = Alan.oku(y);
    _bildir();
  }
}
