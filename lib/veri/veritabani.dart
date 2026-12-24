import 'package:sqflite/sqflite.dart';

import '../dil/dil.dart';
import 'kimlik.dart';

/// Veri düzeninin sürümü. Her değişiklikte bir artar ve [_gecisler]
/// listesine yeni bir adım eklenir; eski adımlar asla değiştirilmez.
const veriSurumu = 7;

typedef _Gecis = Future<void> Function(DatabaseExecutor db);

/// Sıfırdan kurulum da güncelleme de aynı adımları sırayla çalıştırır.
/// Böylece eski sürümden gelen ile yeni kuran aynı düzene ulaşır.
final Map<int, _Gecis> _gecisler = {
  1: _surum1,
  2: _surum2,
  3: _surum3,
  4: _surum4,
  5: _surum5,
  6: _surum6,
  7: _surum7,
};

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
    'ad': ilkAlanAdi.tr,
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

/// v0.0.3: klasör renginin elle mi seçildiği. Eskilerden rengi üst
/// klasöründen farklı olanlar elle seçilmiş sayılır.
Future<void> _surum3(DatabaseExecutor db) async {
  await db.execute(
    'ALTER TABLE klasorler ADD COLUMN renk_elle INTEGER NOT NULL DEFAULT 0',
  );
  await db.execute('''
    UPDATE klasorler SET renk_elle = 1
    WHERE ust_id IS NOT NULL AND renk <>
      (SELECT u.renk FROM klasorler u WHERE u.id = klasorler.ust_id)''');
}

/// v0.0.4: sayfaların eski halleri.
Future<void> _surum4(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE surumler (
      id TEXT PRIMARY KEY NOT NULL,
      sayfa_id TEXT NOT NULL REFERENCES sayfalar (id) ON DELETE CASCADE,
      baslik TEXT NOT NULL,
      icerik TEXT NOT NULL,
      ozet TEXT NOT NULL,
      zaman INTEGER NOT NULL,
      alinma INTEGER NOT NULL
    )''');
  await db.execute('CREATE INDEX surum_yeri ON surumler (sayfa_id, zaman)');
}

/// v0.0.5: çizimler. Her kâğıt ayrı satırdır; yalnız değişen yazılır.
/// Çizim sayfasında `id` sayfanın kendi kimliğidir, notun içindeki çizimde
/// ayrı bir kimliktir.
Future<void> _surum5(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE cizimler (
      id TEXT PRIMARY KEY NOT NULL,
      sayfa_id TEXT NOT NULL REFERENCES sayfalar (id) ON DELETE CASCADE,
      yapi TEXT NOT NULL,
      degisme INTEGER NOT NULL
    )''');
  await db.execute('CREATE INDEX cizim_yeri ON cizimler (sayfa_id)');
  await db.execute('''
    CREATE TABLE kagitlar (
      cizim_id TEXT NOT NULL REFERENCES cizimler (id) ON DELETE CASCADE,
      id TEXT NOT NULL,
      veri BLOB NOT NULL,
      PRIMARY KEY (cizim_id, id)
    )''');
}

/// v0.0.6: görevler ve etkinlikler. Gün yazı olarak durur ("2026-12-24");
/// saat dilimi değişse de aynı gün kalır.
Future<void> _surum6(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE gorevler (
      id TEXT PRIMARY KEY NOT NULL,
      no INTEGER NOT NULL,
      tur TEXT NOT NULL,
      ad TEXT NOT NULL,
      gun TEXT NOT NULL,
      saat INTEGER,
      renk TEXT NOT NULL,
      tamam INTEGER,
      olusturma INTEGER NOT NULL,
      degisme INTEGER NOT NULL
    )''');
}

/// v0.0.9: tek tek kilitlenen sayfa ve klasörler.
Future<void> _surum7(DatabaseExecutor db) async {
  for (final t in ['sayfalar', 'klasorler']) {
    await db.execute(
      'ALTER TABLE $t ADD COLUMN kilitli INTEGER NOT NULL DEFAULT 0',
    );
  }
}

/// İlk açılışta hazır gelen çalışma alanının adı; kullanıcı değiştirebilir.
const ilkAlanAdi = 'Kişisel@alan';

/// Örnek notların durumu: `bekliyor`, `eklendi` ya da `gecildi`. Boşsa
/// kayıt eski sürümden gelmiştir, örnek konmaz.
const ornekAyari = 'ornek';

/// Uygulamanın kullandığı veritabanı; denemelerde başkası konur.
DatabaseFactory get veritabaniFabrikasi => _fabrika ?? databaseFactory;
set veritabaniFabrikasi(DatabaseFactory? f) => _fabrika = f;
DatabaseFactory? _fabrika;

Future<Database> veritabaniAc(
  DatabaseFactory fabrika,
  String yol, {
  int surum = veriSurumu,
}) => fabrika.openDatabase(
  yol,
  options: OpenDatabaseOptions(
    version: surum,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onCreate: (db, yeni) async {
      await _gecir(db, 0, yeni);
      // Örnek notlar yalnız ilk kurulumda gelir; güncellemede gelmez.
      await db.insert('ayarlar', {
        'anahtar': ornekAyari,
        'deger': 'bekliyor',
        'degisme': DateTime.now().millisecondsSinceEpoch,
      });
    },
    onUpgrade: _gecir,
  ),
);

Future<void> _gecir(Database db, int eski, int yeni) async {
  for (var s = eski + 1; s <= yeni; s++) {
    await _gecisler[s]!(db);
  }
}
