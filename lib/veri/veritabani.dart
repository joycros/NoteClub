import 'package:sqflite/sqflite.dart';

/// Veri düzeninin sürümü. Her değişiklikte bir artar ve [_gecisler]
/// listesine yeni bir adım eklenir; eski adımlar asla değiştirilmez.
const veriSurumu = 1;

typedef _Gecis = Future<void> Function(DatabaseExecutor db);

/// Sıfırdan kurulum da güncelleme de aynı adımları sırayla çalıştırır.
/// Böylece eski sürümden gelen ile yeni kuran aynı düzene ulaşır.
final Map<int, _Gecis> _gecisler = {1: _surum1};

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
