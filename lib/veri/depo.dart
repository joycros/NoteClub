import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../ortak/bicim.dart';
import '../ortak/renkler.dart';
import '../dil/dil.dart';
import 'dosyalar.dart';
import 'ileri_uyum.dart';
import 'kimlik.dart';
import 'modeller.dart';
import 'veritabani.dart';

part 'depo_alanlar.dart';
part 'depo_cizimler.dart';
part 'depo_gorevler.dart';
part 'depo_islemler.dart';
part 'depo_kilit.dart';
part 'depo_klasorler.dart';
part 'depo_ornekler.dart';
part 'depo_sayfalar.dart';
part 'depo_surumler.dart';

/// Uygulamanın tek kayıt kapısı. Ekranlar veritabanına yalnız buradan ulaşır;
/// v2'de eşitleme eklenirken değişecek yer burasıdır.
class Depo extends ChangeNotifier {
  Depo._(this._db, this.dosyalar);

  final Dosyalar dosyalar;

  final Database _db;

  @visibleForTesting
  Database get db => _db;

  final Map<String, Alan> _alanlar = {};
  final Map<String, Klasor> _klasorler = {};
  final Map<String, Sayfa> _sayfalar = {};
  final Map<String, Gorev> _gorevler = {};
  final Map<String, String> _ayarlar = {};

  /// Çizim her yazıldığında artar; önizlemeler buna bakıp yenilenir.
  final Map<String, int> _cizimSayaci = {};

  static Future<Depo> ac(DatabaseFactory fabrika, String yol) async {
    final d = Depo._(
      await veritabaniAc(fabrika, yol),
      Dosyalar(p.join(p.dirname(yol), 'dosyalar')),
    );
    await d._yukle();
    return d;
  }

  Future<void> _yukle() async {
    _alanlar.clear();
    for (final m in await _db.query('alanlar')) {
      _alanlar[m['id']! as String] = Alan.oku(m);
    }
    _ayarlar.clear();
    for (final m in await _db.query('ayarlar')) {
      _ayarlar[m['anahtar']! as String] = m['deger']! as String;
    }
    await _klasorleriYukle();
    await _sayfalariYukle();
    await _gorevleriYukle();
  }

  Future<void> _klasorleriYukle() async {
    final l = await _db.query('klasorler');
    _klasorler
      ..clear()
      ..addEntries([
        for (final m in l) MapEntry(m['id']! as String, Klasor.oku(m)),
      ]);
  }

  Future<void> _sayfalariYukle() async {
    final l = await _db.query('sayfalar', columns: Sayfa.sutunlar);
    _sayfalar
      ..clear()
      ..addEntries([
        for (final m in l) MapEntry(m['id']! as String, Sayfa.oku(m)),
      ]);
  }

  /// Kayıt dosyasının yeri.
  String get yol => _db.path;

  bool get kapandi => !_db.isOpen;

  Future<void> kapat() => _db.close();

  /// Dosya bozuksa hata verir.
  Future<void> saglamMi() async {
    final l = await _db.rawQuery('PRAGMA quick_check(1)');
    if (l.firstOrNull?.values.firstOrNull != 'ok') {
      throw const FormatException('Kayıt dosyası bozuk');
    }
  }

  static int _simdi() => DateTime.now().millisecondsSinceEpoch;

  /// Klasör başına sayfa sayısı; veri değişince baştan hesaplanır.
  Map<String, int>? _sayilar;

  /// Gün değişince "Bugün" yazan yerler yenilensin.
  void gunDegisti() => _bildir();

  void _bildir() {
    _sayilar = null;
    notifyListeners();
  }

  // Ayarlar

  Map<String, String> get ayarlar => Map.unmodifiable(_ayarlar);

  String? ayar(String anahtar) => _ayarlar[anahtar];

  Future<void> ayarYaz(String anahtar, String deger) async {
    if (_ayarlar[anahtar] == deger) return;
    _ayarlar[anahtar] = deger;
    _bildir();
    await _db.insert('ayarlar', {
      'anahtar': anahtar,
      'deger': deger,
      'degisme': _simdi(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Satırı değiştirir ve bellekteki kopyayı yeniler. Satır yoksa boş döner.
  Future<Map<String, Object?>?> _satirYaz(
    String tablo,
    String id,
    Map<String, Object?> alanlar, {
    List<String>? sutunlar,
  }) async {
    final n = await _db.update(
      tablo,
      alanlar,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (n == 0) return null;
    final l = await _db.query(
      tablo,
      columns: sutunlar,
      where: 'id = ?',
      whereArgs: [id],
    );
    return l.firstOrNull;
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
