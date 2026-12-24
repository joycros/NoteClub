part of 'depo.dart';

/// Bir sayfanın eski halleri. Yazarken en çok on dakikada bir, değişiklikten
/// önceki hal; nottan çıkarken de son hal saklanır. Sayfa kalıcı silinince
/// onunla gider.
extension DepoSurumler on Depo {
  static const aralik = Duration(minutes: 10);
  static const enCok = 20;

  /// Son saklanan halle aynıysa yenisi eklenmez.
  Future<void> _surumAl(
    DatabaseExecutor t,
    String sayfaId, {
    bool hemen = false,
    String? koru,
  }) async {
    final z = Depo._simdi();
    if (!hemen) {
      final yakin = await t.rawQuery(
        'SELECT 1 FROM surumler WHERE sayfa_id = ? AND alinma > ? LIMIT 1',
        [sayfaId, z - aralik.inMilliseconds],
      );
      if (yakin.isNotEmpty) return;
    }
    // On dakika yeniden başlar; yoksa az sonraki yarım yazı da saklanırdı.
    final ayni = await t.rawUpdate(
      '''
      UPDATE surumler SET alinma = ? WHERE id = (
        SELECT id FROM surumler WHERE sayfa_id = ?
        ORDER BY zaman DESC, alinma DESC, id DESC LIMIT 1)
      AND EXISTS (SELECT 1 FROM sayfalar p WHERE p.id = surumler.sayfa_id
        AND p.baslik = surumler.baslik AND p.icerik = surumler.icerik)''',
      [z, sayfaId],
    );
    if (ayni > 0) return;
    final n = await t.rawInsert(
      '''
      INSERT INTO surumler (id, sayfa_id, baslik, icerik, ozet, zaman, alinma)
      SELECT ?, id, baslik, icerik, ozet, degisme, ?
      FROM sayfalar WHERE id = ? AND tur = 'not' AND length(icerik) > 0''',
      [yeniKimlik(), z, sayfaId],
    );
    if (n > 0) await _fazlaSurumleriSil(t, sayfaId, koru);
  }

  /// Sayfanın şimdiki hali en son saklanan halin aynısı mı?
  static const _sonHalAyni = '''
        EXISTS (
          SELECT 1 FROM surumler s WHERE s.id = (
            SELECT id FROM surumler WHERE sayfa_id = sayfalar.id
            ORDER BY zaman DESC, alinma DESC, id DESC LIMIT 1)
          AND s.baslik = sayfalar.baslik AND s.icerik = sayfalar.icerik)''';

  /// [koru] dönülecek haldir; listenin sonunda olsa da silinmez.
  Future<void> _fazlaSurumleriSil(
    DatabaseExecutor t,
    String sayfaId, [
    String? koru,
  ]) => t.rawDelete(
    '''
        DELETE FROM surumler WHERE sayfa_id = ? AND id <> ? AND id NOT IN (
          SELECT id FROM surumler WHERE sayfa_id = ?
          ORDER BY zaman DESC, alinma DESC, id DESC LIMIT $enCok)''',
    [sayfaId, koru ?? '', sayfaId],
  );

  /// Nottan çıkarken: son hali on dakika beklemeden saklar.
  Future<void> cikistaSakla(String sayfaId) =>
      _db.transaction((t) => _surumAl(t, sayfaId, hemen: true));

  /// En yeni eski hal üstte. Notun şimdiki haliyle aynı olan en yeni kayıt
  /// "eski" değildir, listede görünmez.
  Future<List<Surum>> surumler(String sayfaId) async {
    final l = [
      for (final m in await _db.query(
        'surumler',
        columns: ['id', 'baslik', 'substr(ozet, 1, 200) AS ozet', 'zaman'],
        where: 'sayfa_id = ?',
        whereArgs: [sayfaId],
        orderBy: 'zaman DESC, alinma DESC, id DESC',
        limit: enCok,
      ))
        Surum.oku(m),
    ];
    final ayni = await _db.rawQuery(
      'SELECT 1 FROM sayfalar WHERE id = ? AND $_sonHalAyni',
      [sayfaId],
    );
    return ayni.isEmpty || l.isEmpty ? l : l.sublist(1);
  }

  /// Bir eski hali kalıcı siler; not değişmez.
  Future<void> surumSil(String surumId) =>
      _db.delete('surumler', where: 'id = ?', whereArgs: [surumId]);

  /// Notun bütün eski hallerini kalıcı siler; notun kendisi durur.
  Future<void> gecmisiTemizle(String sayfaId) =>
      _db.delete('surumler', where: 'sayfa_id = ?', whereArgs: [sayfaId]);

  /// Eski hal bu arada silindiyse boş döner.
  Future<String?> surumIcerigi(String surumId) =>
      _uzunOku('surumler', 'icerik', surumId);

  /// Sayfayı eski hale döndürür. Şimdiki hal de geçmişe eklenir, böylece
  /// vazgeçilirse ona dönülebilir. Eski hal silinmişse yanlış döner.
  Future<bool> surumeDon(String sayfaId, String surumId) async {
    final dondu = await _db.transaction((t) async {
      final l = await t.query(
        'surumler',
        columns: ['id'],
        where: 'id = ? AND sayfa_id = ?',
        whereArgs: [surumId, sayfaId],
      );
      if (l.isEmpty) return false;
      await _surumAl(t, sayfaId, hemen: true, koru: surumId);
      // Eski Android'lerin SQLite'ı çok sütunlu atamayı bilmez. İçerik
      // okunmaz, yerinde kopyalanır: uzun not tek okumaya sığmayabilir.
      await t.rawUpdate(
        '''
        UPDATE sayfalar SET degisme = ?,
          baslik = (SELECT baslik FROM surumler WHERE id = ?),
          icerik = (SELECT icerik FROM surumler WHERE id = ?),
          ozet = (SELECT ozet FROM surumler WHERE id = ?)
        WHERE id = ?''',
        [Depo._simdi(), surumId, surumId, surumId, sayfaId],
      );
      return true;
    });
    if (!dondu) return false;
    await _sayfalariYukle();
    _bildir();
    return true;
  }

  /// Hiçbir sayfada ve geçmişte geçmeyen dosyaları siler. Günde bir kez,
  /// açılıştan sonra çalışır.
  Future<void> dosyalariTemizle() async {
    final bugun = DateTime.now().toIso8601String().substring(0, 10);
    if (ayar('temizlik') == bugun) return;
    // Eski sürümlerde bir notun 50 hali birikebiliyordu.
    for (final m in await _db.rawQuery(
      'SELECT sayfa_id FROM surumler GROUP BY sayfa_id '
      'HAVING count(*) > $enCok',
    )) {
      await _fazlaSurumleriSil(_db, m['sayfa_id']! as String);
    }
    await _sahipsizCizimleriSil();
    final kullanilan = <String>{};
    for (final (tablo, sutunlar) in [
      ('sayfalar', ['icerik', 'ek']),
      ('surumler', ['icerik']),
      ('cizimler', ['yapi']),
    ]) {
      final idler = await _db.query(tablo, columns: ['id']);
      for (final m in idler) {
        for (final s in sutunlar) {
          final d = await _uzunOku(tablo, s, m['id']! as String) ?? '';
          for (final e in Dosyalar.adKalibi.allMatches(d)) {
            kullanilan.add(e[0]!);
          }
        }
      }
    }
    await dosyalar.temizle(kullanilan);
    await ayarYaz('temizlik', bugun);
  }
}
