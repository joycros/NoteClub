part of 'depo.dart';

/// Bir örnek sayfa; çizimleri kendi kimliğiyle yanında gelir.
typedef OrnekSayfasi = ({
  String id,
  SayfaTuru tur,
  String baslik,
  String icerik,
  String ozet,
  String? simge,
  String? renk,
  bool sabit,
  Map<String, CizimKaydi> cizimler,
});

extension DepoOrnekler on Depo {
  /// Uygulama yeni kuruldu ve örnek notlar daha konmadı.
  bool get ornekBekliyor => ayar(ornekAyari) == 'bekliyor';

  /// Örnekler yalnız bir kez denenir; olmadıysa da bir daha gelmez.
  Future<void> ornekleriGec() => ayarYaz(ornekAyari, 'gecildi');

  /// Klasörü, sayfaları ve etkinliği tek seferde yazar: ya hepsi gelir ya
  /// hiçbiri. Yarım kalmış örnek olmaz.
  Future<void> ornekleriKoy({
    required String klasorAdi,
    required List<OrnekSayfasi> sayfalar,
    required Gorev etkinlik,
  }) async {
    final t = Depo._simdi(), alanId = alan.id, klasorId = yeniKimlik();
    await _db.transaction((d) async {
      await d.insert('klasorler', {
        'id': klasorId,
        'alan_id': alanId,
        'ust_id': null,
        'ad': klasorAdi,
        'renk': yeniKlasorRengi(null).ad,
        'renk_elle': 0,
        'kilitli': 0,
        'olusturma': t,
        'degisme': t,
        'silinme': null,
      });
      for (final (i, s) in sayfalar.indexed) {
        // Listede ilk örnek en üstte dursun.
        final z = t - i;
        await d.insert('sayfalar', {
          'id': s.id,
          'alan_id': alanId,
          'klasor_id': klasorId,
          'tur': s.tur.kod,
          'baslik': s.baslik,
          'icerik': s.icerik,
          'ozet': s.ozet,
          'simge': s.simge,
          'renk': s.renk,
          'sabit': s.sabit ? 1 : 0,
          'kilitli': 0,
          'ek': '{}',
          'olusturma': z,
          'degisme': z,
          'acilma': z,
          'silinme': null,
        });
        for (final MapEntry(:key, :value) in s.cizimler.entries) {
          await d.insert('cizimler', {
            'id': key,
            'sayfa_id': s.id,
            'yapi': value.yapi,
            'degisme': z,
          });
          for (final k in value.kagitlar.entries) {
            await d.insert('kagitlar', {
              'cizim_id': key,
              'id': k.key,
              'veri': k.value,
            });
          }
        }
      }
      await d.insert('gorevler', {...etkinlik.yaz, 'degisme': t});
      await d.insert('ayarlar', {
        'anahtar': ornekAyari,
        'deger': 'eklendi',
        'degisme': t,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await _yukle();
    _bildir();
  }
}
