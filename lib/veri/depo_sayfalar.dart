part of 'depo.dart';

extension DepoSayfalar on Depo {
  /// Kendisi ya da klasörü çöpte mi?
  bool coptemi(Sayfa s) => _copte(s);

  bool _copte(Sayfa s) => s.silinme != null || _klasorCopte(s.klasorId);

  Sayfa? sayfa(String id) => _sayfalar[id];

  /// Açık alanın görünen bütün sayfaları, son değişen üstte.
  List<Sayfa> get sayfalar {
    final a = alan.id;
    return _sayfalar.values.where((s) => s.alanId == a && !_copte(s)).toList()
      ..sort((a, b) => b.degisme.compareTo(a.degisme));
  }

  /// Yalnız bu klasörün (boşsa kitaplığın) kendi sayfaları.
  List<Sayfa> klasorSayfalari(String? klasorId) => [
    for (final s in sayfalar)
      if (s.klasorId == klasorId) s,
  ];

  /// Ham ses kaydı bu olan sayfa; çöpte olsa da bulunur.
  Sayfa? hamKayitli(String ham) =>
      _sayfalar.values.where((s) => s.ek['ham'] == ham).firstOrNull;

  List<Sayfa> get kaldiginYer =>
      (sayfalar.where((s) => s.acilma != null && !sayfaKilitli(s)).toList()
            ..sort((a, b) => b.acilma!.compareTo(a.acilma!)))
          .take(8)
          .toList();

  List<Sayfa> get sabitlenenler => [
    for (final s in sayfalar)
      if (s.sabit && !klasorKilitli(s.klasorId)) s,
  ];

  Future<Sayfa> sayfaEkle(
    SayfaTuru tur, {
    String? klasorId,
    String baslik = '',
    String icerik = '',
    String ozet = '',
    Map<String, Object?> ek = const {},
  }) async {
    final t = Depo._simdi();
    final m = <String, Object?>{
      'id': yeniKimlik(),
      'alan_id': _klasorler[klasorId]?.alanId ?? alan.id,
      'klasor_id': klasorId,
      'tur': tur.kod,
      'baslik': baslik,
      'icerik': icerik,
      'ozet': ozet,
      'simge': null,
      'renk': null,
      'sabit': 0,
      'kilitli': 0,
      'ek': jsonEncode(ek),
      'olusturma': t,
      'degisme': t,
      'acilma': t,
      'silinme': null,
    };
    await _db.insert('sayfalar', m);
    final s = _sayfalar[m['id']! as String] = Sayfa.oku(m);
    _bildir();
    return s;
  }

  Future<String> icerikOku(String id) async =>
      await _uzunOku('sayfalar', 'icerik', id) ?? '';

  /// Satır yoksa boş döner.
  Future<String?> _uzunOku(String tablo, String sutun, String id) async {
    // Android bir satırdan en çok 2 MB okuyabilir; uzun not parça parça gelir.
    const parca = 300000;
    final b = StringBuffer();
    for (var yer = 1; ; yer += parca) {
      final l = await _db.rawQuery(
        'SELECT substr($sutun, ?, $parca) AS p FROM $tablo WHERE id = ?',
        [yer, id],
      );
      if (l.isEmpty) return null;
      final p = l.first['p']! as String;
      b.write(p);
      if (p.runes.length < parca) return b.toString();
    }
  }

  Future<void> sayfaKaydet(
    String id, {
    String? baslik,
    String? icerik,
    String? ozet,
    Map<String, Object?>? ek,
  }) async {
    final s = _sayfalar[id];
    // Notun parçaları kendi içinde korunur; diğerlerinin kaydı burada.
    if (icerik != null && s != null && s.tur != SayfaTuru.not) {
      icerik = bilinmeyeniKoru(
        await _uzunOku('sayfalar', 'icerik', id),
        icerik,
      );
    }
    if (ek != null && s != null) ek = ekiKoru(s.ek, ek);
    await _db.transaction((t) async {
      if (baslik != null || icerik != null) await _surumAl(t, id);
      await t.update(
        'sayfalar',
        {
          'baslik': ?baslik,
          'icerik': ?icerik,
          'ozet': ?ozet,
          if (ek != null) 'ek': jsonEncode(ek),
          'degisme': Depo._simdi(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    await _sayfaYenile(id);
  }

  Future<void> _sayfaYenile(String id) async {
    final l = await _db.query(
      'sayfalar',
      columns: Sayfa.sutunlar,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (l.isEmpty) return;
    _sayfalar[id] = Sayfa.oku(l.first);
    _bildir();
  }

  /// "Kaldığın yer" sırası için açılma zamanı; değişme zamanını etkilemez.
  Future<void> sayfaAcildi(String id) =>
      _sayfaYaz(id, {'acilma': Depo._simdi()});

  Future<void> sayfaSabitle(String id, bool sabit) =>
      _sayfaYaz(id, {'sabit': sabit ? 1 : 0});

  /// Sayfanın yanında görünen simge; boşsa tür simgesi kalır.
  Future<void> sayfaSimge(String id, String? simge, String? renk) =>
      _sayfaYaz(id, {'simge': simge, 'renk': renk});

  Future<void> sayfaSil(String id) => _sayfaYaz(id, {'silinme': Depo._simdi()});

  Future<void> sayfaGeriGetir(String id) => geriGetir(Secim(sayfalar: {id}));

  /// Boş bırakılan yeni sayfayı iz bırakmadan kaldırır.
  Future<void> sayfaYokEt(String id) async {
    await _db.delete('sayfalar', where: 'id = ?', whereArgs: [id]);
    _sayfalar.remove(id);
    _bildir();
  }

  Future<void> _sayfaYaz(String id, Map<String, Object?> m) async {
    final y = await _satirYaz('sayfalar', id, m, sutunlar: Sayfa.sutunlar);
    if (y == null) return;
    _sayfalar[id] = Sayfa.oku(y);
    _bildir();
  }
}
