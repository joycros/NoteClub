part of 'depo.dart';

/// Bir seferde işlem gören sayfa ve klasörler.
class Secim {
  const Secim({this.sayfalar = const {}, this.klasorler = const {}});

  final Set<String> sayfalar;
  final Set<String> klasorler;

  int get adet => sayfalar.length + klasorler.length;
  bool get bos => adet == 0;
}

/// Çöp kutusundaki bir satır: ya sayfa ya klasör.
class CopOgesi {
  const CopOgesi({this.sayfa, this.klasor});

  final Sayfa? sayfa;
  final Klasor? klasor;

  DateTime get silinme => (sayfa?.silinme ?? klasor?.silinme)!;
  String get ad => sayfa?.gorunenAd ?? klasor!.ad;
  Secim get secim => sayfa != null
      ? Secim(sayfalar: {sayfa!.id})
      : Secim(klasorler: {klasor!.id});
}

/// Harfleri sadeleştirilmiş metin sayfa başına bir kez hazırlanır; sayfa
/// değişince nesnesi de yenilendiği için eskisi kullanılmaz.
final _aramaMetni = Expando<({String ad, String hepsi})>();

/// Taşıma, kopyalama, silme ve çöp kutusu. Hepsi tek seferde yazılır:
/// yarıda kesilirse hiçbiri uygulanmaz.
extension DepoIslemler on Depo {
  /// Klasörün kendisi ve altındaki bütün klasörler.
  Set<String> altKlasorler(String id) {
    final s = {id};
    var buyudu = true;
    while (buyudu) {
      buyudu = false;
      for (final k in _klasorler.values) {
        if (k.ustId != null && s.contains(k.ustId) && s.add(k.id)) {
          buyudu = true;
        }
      }
    }
    return s;
  }

  Future<void> sil(Secim s) => _topluYaz(s, {'silinme': Depo._simdi()});

  Future<void> geriGetir(Secim s) async {
    await _db.transaction((t) async {
      for (final id in s.klasorler) {
        final yer = _saglamYer(_klasorler[id]?.ustId);
        // Kilitli klasörden çıkan öğenin kilidi üstünde kalır.
        final kilit = yer == null && klasorKilitli(id);
        await t.update(
          'klasorler',
          {'silinme': null, 'ust_id': yer, if (kilit) 'kilitli': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
        await _rengiUydur(t, id, yer);
      }
    });
    await _klasorleriYukle();
    await _db.transaction((t) async {
      for (final id in s.sayfalar) {
        final yer = _saglamYer(_sayfalar[id]?.klasorId);
        await t.update(
          'sayfalar',
          {
            'silinme': null,
            'klasor_id': yer,
            if (yer == null && _kilitli(_sayfalar[id])) 'kilitli': 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
    await _sayfalariYukle();
    _bildir();
  }

  /// Eski klasörü ya da üstlerinden biri çöpteyse öğe kitaplığın en üstüne
  /// döner; böylece her zaman görünür bir yere gelir.
  String? _saglamYer(String? klasorId) =>
      _klasorCopte(klasorId) ? null : klasorId;

  /// Kalıcı siler. Klasörün içinden daha önce ayrıca silinmiş sayfalar
  /// çöpte kalır, onlarla birlikte gitmez.
  Future<void> yokEt(Secim s) async {
    await _db.transaction((t) async {
      for (final id in s.klasorler) {
        for (final alt in altKlasorler(id)) {
          final kilit = klasorKilitli(alt);
          await t.update(
            'sayfalar',
            {'klasor_id': null, if (kilit) 'kilitli': 1},
            where: 'klasor_id = ? AND silinme IS NOT NULL',
            whereArgs: [alt],
          );
          if (alt != id) {
            await t.update(
              'klasorler',
              {'ust_id': null, if (kilit) 'kilitli': 1},
              where: 'id = ? AND silinme IS NOT NULL',
              whereArgs: [alt],
            );
          }
        }
        await t.delete('klasorler', where: 'id = ?', whereArgs: [id]);
      }
      for (final id in s.sayfalar) {
        await t.delete('sayfalar', where: 'id = ?', whereArgs: [id]);
      }
    });
    await _klasorleriYukle();
    await _sayfalariYukle();
    _bildir();
  }

  /// Açık çalışma alanının çöpü, son silinen üstte.
  List<CopOgesi> get cop {
    final a = alan.id;
    return [
      for (final k in _klasorler.values)
        if (k.alanId == a && k.silinme != null) CopOgesi(klasor: k),
      for (final s in _sayfalar.values)
        if (s.alanId == a && s.silinme != null) CopOgesi(sayfa: s),
    ]..sort((x, y) => y.silinme.compareTo(x.silinme));
  }

  Future<void> copuBosalt() => yokEt(
    Secim(
      sayfalar: {for (final o in cop) ?o.sayfa?.id},
      klasorler: {for (final o in cop) ?o.klasor?.id},
    ),
  );

  /// [klasorId] boşsa alanın kitaplığına taşır. Klasör kendi içine taşınmaz.
  Future<void> tasi(Secim s, {String? klasorId, String? alanId}) async {
    final hedefAlan = _klasorler[klasorId]?.alanId ?? alanId ?? alan.id;
    // Kilitli klasörden çıkan öğe açıkta kalmasın diye kendisi kilitlenir.
    final hedefKilitli = klasorKilitli(klasorId);
    await _db.transaction((t) async {
      for (final id in s.klasorler) {
        final altlar = altKlasorler(id);
        if (altlar.contains(klasorId)) continue;
        final kilit = klasorKilitli(id) && !hedefKilitli;
        await t.update(
          'klasorler',
          {
            'ust_id': klasorId,
            'degisme': Depo._simdi(),
            if (kilit) 'kilitli': 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        await _rengiUydur(t, id, klasorId);
        if (_klasorler[id]?.alanId == hedefAlan) continue;
        for (final alt in altlar) {
          await t.update(
            'klasorler',
            {'alan_id': hedefAlan},
            where: 'id = ?',
            whereArgs: [alt],
          );
          await t.update(
            'sayfalar',
            {'alan_id': hedefAlan},
            where: 'klasor_id = ?',
            whereArgs: [alt],
          );
        }
      }
      for (final id in s.sayfalar) {
        await t.update(
          'sayfalar',
          {
            'klasor_id': klasorId,
            'alan_id': hedefAlan,
            if (!hedefKilitli && _kilitli(_sayfalar[id])) 'kilitli': 1,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
    await _klasorleriYukle();
    await _sayfalariYukle();
    _bildir();
  }

  /// Kopyaları aynı yere koyar; klasör içindekilerle birlikte kopyalanır.
  /// Yeni oluşan üst düzey öğeleri döndürür.
  Future<Secim> kopyala(Secim s) async {
    final yeniSayfalar = <String>{}, yeniKlasorler = <String>{};
    await _db.transaction((t) async {
      for (final id in s.klasorler) {
        final k = _klasorler[id];
        if (k == null) continue;
        yeniKlasorler.add(
          await _klasorKopyala(t, k, k.ustId, '{0} (kopya)'.trp([k.ad])),
        );
      }
      for (final id in s.sayfalar) {
        final p = _sayfalar[id];
        if (p == null) continue;
        yeniSayfalar.add(
          await _sayfaKopyala(
            t,
            p,
            p.klasorId,
            '{0} (kopya)'.trp([p.gorunenAd]),
          ),
        );
      }
    });
    await _klasorleriYukle();
    await _sayfalariYukle();
    _bildir();
    return Secim(sayfalar: yeniSayfalar, klasorler: yeniKlasorler);
  }

  Future<String> _klasorKopyala(
    DatabaseExecutor t,
    Klasor k,
    String? ustId,
    String ad,
  ) async {
    final id = yeniKimlik(), z = Depo._simdi();
    await t.insert('klasorler', {
      'id': id,
      'alan_id': k.alanId,
      'ust_id': ustId,
      'ad': ad,
      'renk': k.renk.ad,
      'renk_elle': k.renkElle ? 1 : 0,
      'kilitli': k.kilitli ? 1 : 0,
      'olusturma': z,
      'degisme': z,
    });
    for (final alt in klasorler(ustId: k.id, alanId: k.alanId)) {
      await _klasorKopyala(t, alt, id, alt.ad);
    }
    for (final p in _sayfalar.values.toList()) {
      if (p.klasorId == k.id && p.silinme == null) {
        await _sayfaKopyala(t, p, id, p.baslik);
      }
    }
    return id;
  }

  Future<String> _sayfaKopyala(
    DatabaseExecutor t,
    Sayfa p,
    String? klasorId,
    String baslik,
  ) async {
    final id = yeniKimlik(), z = Depo._simdi();
    await t.rawInsert(
      '''
      INSERT INTO sayfalar
        (id, alan_id, klasor_id, tur, baslik, icerik, ozet, simge, renk,
         sabit, kilitli, ek, olusturma, degisme, acilma, silinme)
      SELECT ?, alan_id, ?, tur, ?, icerik, ozet, simge, renk,
         0, kilitli, ek, ?, degisme, NULL, NULL
      FROM sayfalar WHERE id = ?''',
      [id, klasorId, baslik, z, p.id],
    );
    if (p.ek['ham'] case final String ham) {
      // Süren kayıt özgün sayfanındır; kopyada yalnız yazılanlar olur.
      await t.rawUpdate(
        'UPDATE sayfalar SET ek = ?, icerik = replace(icerik, ?, ?) '
        'WHERE id = ?',
        [
          jsonEncode({...p.ek}..remove('ham')),
          '"ham":"$ham",',
          '',
          id,
        ],
      );
    }
    await _cizimleriKopyala(t, p.id, id);
    return id;
  }

  /// Seçilenlerin kapladığı yaklaşık yer (bayt).
  Future<int> boyut(Secim s) async {
    final klasorler = {for (final k in s.klasorler) ...altKlasorler(k)};
    var toplam = 0;
    for (final p in _sayfalar.values) {
      if (s.sayfalar.contains(p.id) || klasorler.contains(p.klasorId)) {
        final l = await _db.rawQuery(
          'SELECT length(CAST(icerik AS BLOB)) AS b FROM sayfalar WHERE id = ?',
          [p.id],
        );
        final c = await _db.rawQuery(
          'SELECT total(length(veri)) AS b FROM kagitlar WHERE cizim_id IN '
          '(SELECT id FROM cizimler WHERE sayfa_id = ?)',
          [p.id],
        );
        toplam +=
            ((l.first['b'] as int?) ?? 0) + (c.first['b']! as num).round();
      }
    }
    return toplam;
  }

  /// [usttenAl] elle seçilen rengi bırakıp üst klasörünkine döner.
  /// [renk] verilirse rengi elle seçilmemiş alt klasörler de onu alır.
  Future<void> klasorDuzenle(
    String id, {
    required String ad,
    VurguRenk? renk,
    bool usttenAl = false,
  }) async {
    final z = Depo._simdi();
    final ust = usttenAl ? _klasorler[_klasorler[id]?.ustId]?.renk : null;
    final yeni = ust ?? renk;
    await _db.transaction((t) async {
      await t.update(
        'klasorler',
        {
          'ad': ad.trim(),
          if (yeni != null) ...{
            'renk': yeni.ad,
            'renk_elle': ust == null ? 1 : 0,
          },
          'degisme': z,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      if (yeni == null) return;
      for (final alt in _renginiIzleyenler(id)) {
        await t.update(
          'klasorler',
          {'renk': yeni.ad},
          where: 'id = ?',
          whereArgs: [alt],
        );
      }
    });
    await _klasorleriYukle();
    _bildir();
  }

  /// Her derinlikte, araya elle seçilmiş renk girmeden [id] rengini izleyenler.
  Iterable<String> _renginiIzleyenler(String id) sync* {
    for (final k in _klasorler.values) {
      if (k.ustId == id && !k.renkElle) {
        yield k.id;
        yield* _renginiIzleyenler(k.id);
      }
    }
  }

  /// Elle seçilmiş renk taşınınca kalır; seçilmemişse klasör, içindekilerle
  /// birlikte yeni üstünün rengini alır. En üste çıkan rengini korur.
  Future<void> _rengiUydur(DatabaseExecutor t, String id, String? ustId) async {
    final k = _klasorler[id], ust = _klasorler[ustId];
    if (k == null || ust == null || k.renkElle || ust.renk == k.renk) return;
    for (final alt in [id, ..._renginiIzleyenler(id)]) {
      await t.update(
        'klasorler',
        {'renk': ust.renk.ad},
        where: 'id = ?',
        whereArgs: [alt],
      );
    }
  }

  Future<void> _topluYaz(Secim s, Map<String, Object?> m) async {
    await _db.transaction((t) async {
      for (final (tablo, idler) in [
        ('klasorler', s.klasorler),
        ('sayfalar', s.sayfalar),
      ]) {
        for (final id in idler) {
          await t.update(tablo, m, where: 'id = ?', whereArgs: [id]);
        }
      }
    });
    await _klasorleriYukle();
    await _sayfalariYukle();
    _bildir();
  }

  /// Açık alanda ada, içeriğe ve klasör adına göre arar. Kilitli sayfa
  /// yalnız adıyla bulunur, kilitli klasörün içindekiler hiç çıkmaz.
  ({List<Klasor> klasorler, List<Sayfa> sayfalar}) ara(String metin) {
    final kelimeler = aramaHali(
      metin,
    ).split(RegExp(r'\s+')).where((k) => k.isNotEmpty).toList();
    if (kelimeler.isEmpty) return (klasorler: const [], sayfalar: const []);
    bool uyar(String h) => kelimeler.every(h.contains);

    final adla = <Sayfa>[], icerikle = <Sayfa>[];
    for (final s in sayfalar) {
      if (klasorKilitli(s.klasorId)) continue;
      final m = _aramaMetni[s] ??= (
        ad: aramaHali(s.gorunenAd),
        hepsi: aramaHali('${s.baslik}\n${s.ozet}'),
      );
      if (uyar(m.ad)) {
        adla.add(s);
      } else if (!s.kilitli && uyar(m.hepsi)) {
        icerikle.add(s);
      }
    }
    final a = alan.id;
    return (
      klasorler: [
        for (final k in _klasorler.values)
          if (k.alanId == a &&
              !_klasorCopte(k.id) &&
              !klasorKilitli(k.ustId) &&
              uyar(aramaHali(k.ad)))
            k,
      ],
      sayfalar: [...adla, ...icerikle],
    );
  }
}
