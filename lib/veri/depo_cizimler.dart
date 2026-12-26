part of 'depo.dart';

typedef CizimKaydi = ({String yapi, Map<String, Uint8List> kagitlar});

/// Çizim sayfalarının ve notların içindeki çizimlerin kaydı.
extension DepoCizimler on Depo {
  /// Kayıt yoksa boş döner: yeni çizim ilk değişiklikte yazılır.
  Future<CizimKaydi?> cizimOku(String cizimId, {String? yalnizKagit}) async {
    final l = await _db.query(
      'cizimler',
      columns: ['yapi'],
      where: 'id = ?',
      whereArgs: [cizimId],
    );
    if (l.isEmpty) return null;
    final m = <String, Uint8List>{};
    for (final k in await _db.rawQuery(
      'SELECT id, length(veri) AS boy FROM kagitlar WHERE cizim_id = ?',
      [cizimId],
    )) {
      final id = k['id']! as String;
      if (yalnizKagit != null && id != yalnizKagit) continue;
      m[id] = await _kagitOku(cizimId, id, k['boy']! as int);
    }
    return (yapi: l.first['yapi']! as String, kagitlar: m);
  }

  /// Android bir satırdan en çok 2 MB okuyabildiği için parça parça okunur.
  Future<Uint8List> _kagitOku(String cizimId, String id, int boy) async {
    const parca = 1 << 20;
    final b = Uint8List(boy);
    for (var yer = 0; yer < boy; yer += parca) {
      final l = await _db.rawQuery(
        'SELECT substr(veri, ?, ?) AS p FROM kagitlar '
        'WHERE cizim_id = ? AND id = ?',
        [yer + 1, math.min(parca, boy - yer), cizimId, id],
      );
      final p = l.first['p']! as Uint8List;
      b.setRange(yer, yer + p.length, p);
    }
    return b;
  }

  /// [degisen] kâğıtları yazar, [kalan] dışındakileri siler. Hepsi tek
  /// seferde olur; yarıda kesilirse eski çizim durur.
  Future<void> cizimKaydet(
    String cizimId, {
    required String sayfaId,
    required String yapi,
    required Map<String, Uint8List> degisen,
    required List<String> kalan,
    String? ozet,
  }) async {
    final z = Depo._simdi();
    final eski = await _uzunOku('cizimler', 'yapi', cizimId);
    yapi = bilinmeyeniKoru(eski, yapi);
    await _db.transaction((t) async {
      final n = await t.update(
        'cizimler',
        {'yapi': yapi, 'degisme': z},
        where: 'id = ?',
        whereArgs: [cizimId],
      );
      if (n == 0) {
        await t.insert('cizimler', {
          'id': cizimId,
          'sayfa_id': sayfaId,
          'yapi': yapi,
          'degisme': z,
        });
      }
      for (final e in degisen.entries) {
        await t.insert('kagitlar', {
          'cizim_id': cizimId,
          'id': e.key,
          'veri': e.value,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final m in await t.query(
        'kagitlar',
        columns: ['id'],
        where: 'cizim_id = ?',
        whereArgs: [cizimId],
      )) {
        if (kalan.contains(m['id'])) continue;
        await t.delete(
          'kagitlar',
          where: 'cizim_id = ? AND id = ?',
          whereArgs: [cizimId, m['id']],
        );
      }
      await t.update(
        'sayfalar',
        {'ozet': ?ozet, 'degisme': z},
        where: 'id = ?',
        whereArgs: [sayfaId],
      );
    });
    _cizimSayaci.update(cizimId, (n) => n + 1, ifAbsent: () => 1);
    await _sayfaYenile(sayfaId);
  }

  int cizimSayaci(String cizimId) => _cizimSayaci[cizimId] ?? 0;

  /// Çizimin çizgileriyle birlikte ayrı bir kopyasını [sayfaId] sayfasına
  /// yazar. Kaydı olmayan çizimin kopyası da kayıtsızdır.
  Future<void> cizimCogalt(
    String cizimId,
    String yeniId, {
    required String sayfaId,
  }) => _db.transaction((t) async {
    await t.rawInsert(
      'INSERT INTO cizimler (id, sayfa_id, yapi, degisme) '
      'SELECT ?, ?, yapi, ? FROM cizimler WHERE id = ?',
      [yeniId, sayfaId, Depo._simdi(), cizimId],
    );
    await t.rawInsert(
      'INSERT INTO kagitlar (cizim_id, id, veri) '
      'SELECT ?, id, veri FROM kagitlar WHERE cizim_id = ?',
      [yeniId, cizimId],
    );
  });

  Future<void> _cizimleriKopyala(
    DatabaseExecutor t,
    String eskiSayfa,
    String yeniSayfa,
  ) async {
    final idler = await t.query(
      'cizimler',
      columns: ['id'],
      where: 'sayfa_id = ?',
      whereArgs: [eskiSayfa],
    );
    for (final m in idler) {
      final eski = m['id']! as String;
      final yeni = eski == eskiSayfa ? yeniSayfa : yeniKimlik();
      await t.rawInsert(
        'INSERT INTO cizimler (id, sayfa_id, yapi, degisme) '
        'SELECT ?, ?, yapi, degisme FROM cizimler WHERE id = ?',
        [yeni, yeniSayfa, eski],
      );
      await t.rawInsert(
        'INSERT INTO kagitlar (cizim_id, id, veri) '
        'SELECT ?, id, veri FROM kagitlar WHERE cizim_id = ?',
        [yeni, eski],
      );
      if (eski == eskiSayfa) continue;
      // Kopyalanan not kendi çizimini göstersin, eskisininkini değil.
      await t.rawUpdate(
        'UPDATE sayfalar SET icerik = replace(icerik, ?, ?) WHERE id = ?',
        [eski, yeni, yeniSayfa],
      );
    }
  }

  /// Nottan çıkarılmış ve geçmişinde de kalmamış çizimleri siler. Notu bu
  /// sırada açık olabilecek yeni çizimlere dokunmaz.
  Future<void> _sahipsizCizimleriSil() async {
    final l = await _db.rawQuery(
      '''
      SELECT c.id FROM cizimler c WHERE c.id <> c.sayfa_id AND c.degisme < ?
        AND NOT EXISTS (SELECT 1 FROM sayfalar s
          WHERE s.id = c.sayfa_id AND instr(s.icerik, c.id) > 0)
        AND NOT EXISTS (SELECT 1 FROM surumler g
          WHERE g.sayfa_id = c.sayfa_id AND instr(g.icerik, c.id) > 0)''',
      [Depo._simdi() - const Duration(days: 1).inMilliseconds],
    );
    for (final m in l) {
      await _db.delete('cizimler', where: 'id = ?', whereArgs: [m['id']]);
    }
  }
}
