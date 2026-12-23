import 'package:sqflite/sqflite.dart';

import 'kimlik.dart';

/// Veri düzeninin sürümü. Her değişiklikte bir artar ve [_gecisler]
/// listesine yeni bir adım eklenir; eski adımlar asla değiştirilmez.
const veriSurumu = 2;

typedef _Gecis = Future<void> Function(DatabaseExecutor db);

/// Sıfırdan kurulum da güncelleme de aynı adımları sırayla çalıştırır.
/// Böylece eski sürümden gelen ile yeni kuran aynı düzene ulaşır.
final Map<int, _Gecis> _gecisler = {1: _surum1, 2: _surum2};

Future<void> _surum1(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE sayfalar (
      id TEXT PRIMARY KEY NOT NULL,
      tur TEXT NOT NULL,
      baslik TEXT NOT NULL DEFAULT '',
      icerik TEXT NOT NULL DEFAULT '',
      ozet TEXT NOT NULL DEFAULT '',
      olusturma INTEGER NOT NULL,
      degisme INTEGER NOT NULL,
      silinme INTEGER
    )''');
  await db.execute('CREATE INDEX sayfa_degisme ON sayfalar (degisme)');
  await db.execute('''
    CREATE TABLE ayarlar (
      anahtar TEXT PRIMARY KEY NOT NULL,
      deger TEXT NOT NULL,
      degisme INTEGER NOT NULL
    )''');
}

/// v0.0.2: çalışma alanları, klasörler ve sayfaların yeri.
Future<void> _surum2(DatabaseExecutor db) async {
  final t = DateTime.now().millisecondsSinceEpoch;
  await db.execute('''
    CREATE TABLE alanlar (
      id TEXT PRIMARY KEY NOT NULL,
      ad TEXT NOT NULL,
      simge TEXT,
      renk TEXT,
      sira INTEGER NOT NULL,
      olusturma INTEGER NOT NULL,
      degisme INTEGER NOT NULL,
      silinme INTEGER
    )''');
  await db.execute('''
    CREATE TABLE klasorler (
      id TEXT PRIMARY KEY NOT NULL,
      alan_id TEXT NOT NULL REFERENCES alanlar (id) ON DELETE CASCADE,
      ust_id TEXT REFERENCES klasorler (id) ON DELETE CASCADE,
      ad TEXT NOT NULL,
      renk TEXT NOT NULL,
      olusturma INTEGER NOT NULL,
      degisme INTEGER NOT NULL,
      silinme INTEGER
    )''');
  await db.execute('CREATE INDEX klasor_yeri ON klasorler (alan_id, ust_id)');
  final alan = yeniKimlik();
  await db.insert('alanlar', {
    'id': alan,
    'ad': ilkAlanAdi,
    'sira': 0,
    'olusturma': t,
    'degisme': t,
  });
  // Eski notlar ilk çalışma alanına taşınır; hiçbiri dışarıda kalmaz.
  await db.execute('''
    CREATE TABLE yeni_sayfalar (
      id TEXT PRIMARY KEY NOT NULL,
      alan_id TEXT NOT NULL REFERENCES alanlar (id) ON DELETE CASCADE,
      klasor_id TEXT REFERENCES klasorler (id) ON DELETE CASCADE,
      tur TEXT NOT NULL,
      baslik TEXT NOT NULL DEFAULT '',
      icerik TEXT NOT NULL DEFAULT '',
      ozet TEXT NOT NULL DEFAULT '',
      simge TEXT,
      renk TEXT,
      sabit INTEGER NOT NULL DEFAULT 0,
      ek TEXT NOT NULL DEFAULT '{}',
      olusturma INTEGER NOT NULL,
      degisme INTEGER NOT NULL,
      acilma INTEGER,
      silinme INTEGER
    )''');
  await db.execute(
    '''
    INSERT INTO yeni_sayfalar
      (id, alan_id, tur, baslik, icerik, ozet, olusturma, degisme, acilma, silinme)
    SELECT id, ?, tur, baslik, icerik, ozet, olusturma, degisme, degisme, silinme
    FROM sayfalar''',
    [alan],
  );
  await db.execute('DROP TABLE sayfalar');
  await db.execute('ALTER TABLE yeni_sayfalar RENAME TO sayfalar');
  await db.execute('CREATE INDEX sayfa_yeri ON sayfalar (alan_id, klasor_id)');
}

/// İlk açılışta hazır gelen çalışma alanının adı; kullanıcı değiştirebilir.
const ilkAlanAdi = 'Kişisel';

Future<Database> veritabaniAc(
  DatabaseFactory fabrika,
  String yol, {
  int surum = veriSurumu,
}) => fabrika.openDatabase(
  yol,
  options: OpenDatabaseOptions(
    version: surum,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, yeni) => _gecir(db, 0, yeni),
    onUpgrade: _gecir,
  ),
);

Future<void> _gecir(Database db, int eski, int yeni) async {
  for (var s = eski + 1; s <= yeni; s++) {
    await _gecisler[s]!(db);
  }
}
