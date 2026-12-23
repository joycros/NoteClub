part of 'depo.dart';

/// Önce gün, sonra saat; saatsizler günün sonunda.
int _gorevSirasi(Gorev a, Gorev b) {
  final g = a.gun.compareTo(b.gun);
  if (g != 0) return g;
  final s = (a.saat ?? 1 << 20).compareTo(b.saat ?? 1 << 20);
  return s != 0 ? s : a.olusturma.compareTo(b.olusturma);
}

extension DepoGorevler on Depo {
  Iterable<Gorev> get butunGorevler => _gorevler.values;

  Gorev? gorev(String id) => _gorevler[id];

  /// O günün görev ve etkinlikleri; bitenler altta.
  List<Gorev> gununIsleri(DateTime gun) {
    final l = [
      for (final g in _gorevler.values)
        if (gunFarki(g.gun, gun) == 0) g,
    ];
    return l..sort(
      (a, b) => a.bitti != b.bitti ? (a.bitti ? 1 : -1) : _gorevSirasi(a, b),
    );
  }

  /// Günlerin altındaki renkli noktalar: bitmemiş işlerin renkleri.
  Map<DateTime, List<VurguRenk>> gunRenkleri(DateTime ilk, DateTime son) {
    final m = <DateTime, List<VurguRenk>>{};
    final l =
        _gorevler.values
            .where(
              (g) =>
                  !g.bitti &&
                  gunFarki(ilk, g.gun) >= 0 &&
                  gunFarki(g.gun, son) >= 0,
            )
            .toList()
          ..sort(_gorevSirasi);
    for (final g in l) {
      final r = m.putIfAbsent(g.gun, () => []);
      if (r.length < 3 && !r.contains(g.renk)) r.add(g.renk);
    }
    return m;
  }

  /// Görevler sayfasının grupları. Günü geçmiş ama bitmemiş görev
  /// kaybolmasın diye "Bugün" grubunda, en üstte durur.
  ({List<Gorev> bugun, List<Gorev> yaklasan, List<Gorev> biten, int tamam})
  gorevGruplari(DateTime simdi) {
    final bugun = <Gorev>[], yaklasan = <Gorev>[], biten = <Gorev>[];
    var tamam = 0;
    for (final g in _gorevler.values) {
      if (g.etkinlik) continue;
      final fark = gunFarki(simdi, g.gun);
      if (g.bitti) {
        biten.add(g);
        if (fark == 0 || (fark < 0 && gunFarki(g.tamam!, simdi) == 0)) tamam++;
      } else {
        (fark <= 0 ? bugun : yaklasan).add(g);
      }
    }
    return (
      bugun: bugun..sort(_gorevSirasi),
      yaklasan: yaklasan..sort(_gorevSirasi),
      biten: biten..sort((a, b) => b.tamam!.compareTo(a.tamam!)),
      tamam: tamam,
    );
  }

  Future<Gorev> gorevEkle({
    required String ad,
    required DateTime gun,
    int? saat,
    VurguRenk renk = VurguRenk.sari,
    bool etkinlik = false,
  }) async {
    final g = Gorev(
      id: yeniKimlik(),
      no: _gorevler.values.fold(0, (n, g) => math.max(n, g.no)) + 1,
      etkinlik: etkinlik,
      ad: ad.trim(),
      gun: gunBasi(gun),
      saat: saat,
      renk: renk,
      tamam: null,
      olusturma: DateTime.now(),
    );
    await gorevKoy(g);
    return g;
  }

  /// Yeni görevi yazar ya da silineni olduğu gibi geri koyar.
  Future<void> gorevKoy(Gorev g) async {
    await _db.insert('gorevler', {
      ...g.yaz,
      'degisme': Depo._simdi(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _gorevler[g.id] = g;
    _bildir();
  }

  Future<void> gorevDuzenle(
    String id, {
    required String ad,
    required DateTime gun,
    required int? saat,
    required VurguRenk renk,
  }) => _gorevYaz(id, {
    'ad': ad.trim(),
    'gun': Gorev.gunYaz(gun),
    'saat': saat,
    'renk': renk.ad,
  });

  Future<void> gorevTamamla(String id, bool tamam) =>
      _gorevYaz(id, {'tamam': tamam ? Depo._simdi() : null});

  Future<void> gorevSil(String id) async {
    await _db.delete('gorevler', where: 'id = ?', whereArgs: [id]);
    _gorevler.remove(id);
    _bildir();
  }

  Future<void> bitenleriSil() async {
    await _db.delete('gorevler', where: "tamam IS NOT NULL AND tur = 'gorev'");
    _gorevler.removeWhere((_, g) => g.bitti && !g.etkinlik);
    _bildir();
  }

  Future<void> _gorevYaz(String id, Map<String, Object?> m) async {
    final y = await _satirYaz('gorevler', id, {...m, 'degisme': Depo._simdi()});
    if (y == null) return;
    _gorevler[id] = Gorev.oku(y);
    _bildir();
  }

  Future<void> _gorevleriYukle() async {
    final l = await _db.query('gorevler');
    _gorevler
      ..clear()
      ..addEntries([
        for (final m in l) MapEntry(m['id']! as String, Gorev.oku(m)),
      ]);
  }
}
