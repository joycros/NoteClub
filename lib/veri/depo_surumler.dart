part of 'depo.dart';

/// Bir sayfanın eski halleri. Yazarken en çok on dakikada bir, değişiklikten
/// önceki hal saklanır; sayfa kalıcı silinince onunla gider.
extension DepoSurumler on Depo {
  static const aralik = Duration(minutes: 10);
  static const enCok = 50;

  Future<void> _surumAl(
    DatabaseExecutor t,
    String sayfaId, {
    bool hemen = false,
  }) async {
    final z = Depo._simdi();
    final n = await t.rawInsert(
      '''
      INSERT INTO surumler (id, sayfa_id, baslik, icerik, ozet, zaman, alinma)
      SELECT ?, id, baslik, icerik, ozet, degisme, ?
      FROM sayfalar WHERE id = ? AND tur = 'not' AND icerik <> ''
        AND NOT EXISTS (
          SELECT 1 FROM surumler WHERE sayfa_id = ? AND alinma > ?)''',
      [
        yeniKimlik(),
        z,
        sayfaId,
        sayfaId,
        hemen ? z : z - aralik.inMilliseconds,
      ],
    );
    if (n == 0) return;
    await t.rawDelete(
      '''
      DELETE FROM surumler WHERE sayfa_id = ? AND id NOT IN (
        SELECT id FROM surumler WHERE sayfa_id = ?
        ORDER BY zaman DESC, id DESC LIMIT $enCok)''',
      [sayfaId, sayfaId],
    );
  }

  /// En yeni eski hal üstte.
  Future<List<Surum>> surumler(String sayfaId) async => [
    for (final m in await _db.query(
      'surumler',
      columns: ['id', 'baslik', 'substr(ozet, 1, 200) AS ozet', 'zaman'],
      where: 'sayfa_id = ?',
      whereArgs: [sayfaId],
      orderBy: 'zaman DESC, id DESC',
    ))
      Surum.oku(m),
  ];

  Future<String> surumIcerigi(String surumId) async {
    final l = await _db.query(
      'surumler',
      columns: ['icerik'],
      where: 'id = ?',
      whereArgs: [surumId],
    );
    return l.isEmpty ? '' : l.first['icerik']! as String;
  }

  /// Sayfayı eski hale döndürür. Şimdiki hal de geçmişe eklenir, böylece
  /// vazgeçilirse ona dönülebilir.
  Future<void> surumeDon(String sayfaId, String surumId) async {
    await _db.transaction((t) async {
      await _surumAl(t, sayfaId, hemen: true);
      // Eski Android'lerin SQLite'ı çok sütunlu atamayı bilmez.
      final l = await t.query(
        'surumler',
        columns: ['baslik', 'icerik', 'ozet'],
        where: 'id = ?',
        whereArgs: [surumId],
      );
      if (l.isEmpty) return;
      await t.update(
        'sayfalar',
        {...l.first, 'degisme': Depo._simdi()},
        where: 'id = ?',
        whereArgs: [sayfaId],
      );
    });
    await _sayfalariYukle();
    _bildir();
  }

  /// Hiçbir sayfada ve geçmişte geçmeyen dosyaları siler. Günde bir kez,
  /// açılıştan sonra çalışır.
  Future<void> dosyalariTemizle() async {
    final bugun = DateTime.now().toIso8601String().substring(0, 10);
    if (ayar('temizlik') == bugun) return;
    await _sahipsizCizimleriSil();
    final kullanilan = <String>{};
    for (final (tablo, sutunlar) in [
      ('sayfalar', ['icerik', 'ek']),
      ('surumler', ['icerik']),
      ('cizimler', ['yapi']),
    ]) {
      final idler = await _db.query(tablo, columns: ['id']);
      for (final m in idler) {
        final l = await _db.query(
          tablo,
          columns: sutunlar,
          where: 'id = ?',
          whereArgs: [m['id']],
        );
        for (final d in l.expand((s) => s.values)) {
          for (final e in Dosyalar.adKalibi.allMatches('$d')) {
            kullanilan.add(e[0]!);
          }
        }
      }
    }
    await dosyalar.temizle(kullanilan);
    await ayarYaz('temizlik', bugun);
  }
}
