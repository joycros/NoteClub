import 'package:flutter/widgets.dart';
import 'package:sqflite/sqflite.dart';

import 'kimlik.dart';
import 'modeller.dart';
import 'veritabani.dart';

/// Uygulamanın tek kayıt kapısı. Ekranlar veritabanına yalnız buradan ulaşır;
/// v2'de eşitleme eklenirken değişecek yer burasıdır.
class Depo extends ChangeNotifier {
  Depo._(this._db);

  final Database _db;
  final Map<String, Sayfa> _sayfalar = {};
  final Map<String, String> _ayarlar = {};

  static Future<Depo> ac(DatabaseFactory fabrika, String yol) async {
    final d = Depo._(await veritabaniAc(fabrika, yol));
    await d._yukle();
    return d;
  }

  Future<void> _yukle() async {
    for (final m in await _db.query('sayfalar', columns: Sayfa.sutunlar)) {
      final s = Sayfa.oku(m);
      _sayfalar[s.id] = s;
    }
    for (final m in await _db.query('ayarlar')) {
      _ayarlar[m['anahtar']! as String] = m['deger']! as String;
    }
  }

  Future<void> kapat() => _db.close();

  static int _simdi() => DateTime.now().millisecondsSinceEpoch;

  // Ayarlar

  String? ayar(String anahtar) => _ayarlar[anahtar];

  Future<void> ayarYaz(String anahtar, String deger) async {
    if (_ayarlar[anahtar] == deger) return;
    _ayarlar[anahtar] = deger;
    notifyListeners();
    await _db.insert('ayarlar', {
      'anahtar': anahtar,
      'deger': deger,
      'degisme': _simdi(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // Sayfalar

  /// Silinmemiş sayfalar, son değişen üstte.
  List<Sayfa> get sayfalar =>
      _sayfalar.values.where((s) => s.silinme == null).toList()
        ..sort((a, b) => b.degisme.compareTo(a.degisme));

  Sayfa? sayfa(String id) => _sayfalar[id];

  Future<Sayfa> sayfaEkle(SayfaTuru tur) async {
    final t = _simdi();
    final m = <String, Object?>{
      'id': yeniKimlik(),
      'tur': tur.kod,
      'baslik': '',
      'icerik': '',
      'ozet': '',
      'olusturma': t,
      'degisme': t,
      'silinme': null,
    };
    await _db.insert('sayfalar', m);
    final s = Sayfa.oku(m);
    _sayfalar[s.id] = s;
    notifyListeners();
    return s;
  }

  Future<String> icerikOku(String id) async {
    final l = await _db.query(
      'sayfalar',
      columns: ['icerik'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return l.isEmpty ? '' : l.first['icerik']! as String;
  }

  Future<void> sayfaKaydet(
    String id, {
    String? baslik,
    String? icerik,
    String? ozet,
  }) => _guncelle(id, {
    'baslik': ?baslik,
    'icerik': ?icerik,
    'ozet': ?ozet,
    'degisme': _simdi(),
  });

  Future<void> sayfaSil(String id) => _guncelle(id, {'silinme': _simdi()});

  Future<void> sayfaGeriGetir(String id) => _guncelle(id, {'silinme': null});

  /// Boş bırakılan yeni sayfayı iz bırakmadan kaldırır.
  Future<void> sayfaYokEt(String id) async {
    await _db.delete('sayfalar', where: 'id = ?', whereArgs: [id]);
    _sayfalar.remove(id);
    notifyListeners();
  }

  Future<void> _guncelle(String id, Map<String, Object?> alanlar) async {
    final n = await _db.update(
      'sayfalar',
      alanlar,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (n == 0) return;
    final l = await _db.query(
      'sayfalar',
      columns: Sayfa.sutunlar,
      where: 'id = ?',
      whereArgs: [id],
    );
    _sayfalar[id] = Sayfa.oku(l.first);
    notifyListeners();
  }
}

/// Depoyu ekranlara taşır; değişince bağlı ekranlar yenilenir.
class DepoAlani extends InheritedNotifier<Depo> {
  const DepoAlani({super.key, required Depo depo, required super.child})
    : super(notifier: depo);
}

extension DepoErisimi on BuildContext {
  /// Değişiklikleri izleyerek okur.
  Depo get depo => dependOnInheritedWidgetOfExactType<DepoAlani>()!.notifier!;

  /// İzlemeden okur; olay işleyicilerinde kullanılır.
  Depo get depoOku => getInheritedWidgetOfExactType<DepoAlani>()!.notifier!;
}
