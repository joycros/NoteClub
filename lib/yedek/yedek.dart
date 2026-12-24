import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../dil/dil.dart';
import '../veri/depo.dart';
import '../veri/veritabani.dart';

typedef YedekBilgisi = ({int veri, int sayfa, DateTime? zaman});
typedef IcYedek = ({String yol, DateTime zaman, int boyut});
typedef YedekDurumu = ({DateTime? son, String? hata, List<IcYedek> yedekler});

DateTime? _an(Object? ms) =>
    ms is int && ms > 0 ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

/// Yedeği hazırlayan ve açan Android tarafı. Denemelerde sahtesi konur.
class YedekKapisi {
  static YedekKapisi ornek = YedekKapisi();
  static const _kanal = MethodChannel('noteclub/yedek');

  /// Her gece çalışan yedeği kurar ya da kaldırır.
  Future<void> otomatik(bool acik) async {
    try {
      await _kanal.invokeMethod<void>('otomatik', acik);
    } on MissingPluginException {
      // Denemelerde Android tarafı yoktur.
    }
  }

  Future<YedekDurumu> durum() async {
    final m = (await _kanal.invokeMapMethod<String, Object?>('durum'))!;
    return (
      son: _an(m['son']),
      hata: m['hata'] as String?,
      yedekler: [
        for (final y in m['yedekler']! as List)
          if (y is Map)
            (
              yol: y['yol'] as String,
              zaman: _an(y['zaman']) ?? DateTime(2000),
              boyut: y['boyut'] as int,
            ),
      ],
    );
  }

  /// Telefonun Belgeler klasörüne yazar, dosyanın adresini döndürür.
  Future<String> belgelere() async =>
      (await _kanal.invokeMethod<String>('belgelere'))!;

  /// Uygulamanın içine, geri yüklemeden önceki hali saklamak için.
  Future<void> iceride() => _kanal.invokeMethod<void>('iceride');

  Future<YedekBilgisi> coz(String yol, String hedef) async {
    final m = (await _kanal.invokeMapMethod<String, Object?>('coz', {
      'yol': yol,
      'hedef': hedef,
    }))!;
    return (
      veri: m['veri']! as int,
      sayfa: m['sayfa']! as int,
      zaman: _an(m['zaman']),
    );
  }

  Future<void> paylas(String adres) =>
      _kanal.invokeMethod<void>('paylas', adres);
}

/// Yedekle ilgili hatanın kullanıcıya söylenen hali.
String yedekHatasi(Object e) => switch (e) {
  PlatformException(code: 'yer') =>
    'Telefonda yeterince boş yer yok. Biraz yer açıp yeniden dene'.tr,
  PlatformException(code: 'izin') => 'Dosya izni verilmedi'.tr,
  PlatformException(code: 'bozuk') =>
    'Bu yedek dosyası bozuk ya da yarım. Hiçbir şey değişmedi'.tr,
  PlatformException(code: 'yabanci') =>
    'Bu dosya bir NoteClub Go yedeği değil'.tr,
  YeniYedek() =>
    'Bu yedek daha yeni bir NoteClub Go ile yapılmış. Önce uygulamayı '
            'güncelle'
        .tr,
  FileSystemException() =>
    'Telefonda yeterince boş yer yok. Biraz yer açıp yeniden dene'.tr,
  _ => 'Olmadı. Hiçbir şey değişmedi, yeniden deneyebilirsin'.tr,
};

/// Yedek, bu uygulamanın bilmediği bir veri düzeninde.
class YeniYedek implements Exception {}

const _yan = ['', '-wal', '-shm', '-journal'];

/// Bu telefona özel ayarlar; yedekten gelenin yerine şimdikiler kalır.
bool _yerel(String ad) => ad.startsWith('kilit') || ad.startsWith('yedek');

/// Açılmış yedeği dener, sorunsuzsa şimdiki notların yerine koyar ve yeni
/// depoyu döndürür. Yarıda bir şey ters giderse eski notlar yerinde kalır.
Future<Depo> yedegiKoy(
  DatabaseFactory f,
  String yol, {
  required Depo simdiki,
  required Directory gelen,
  required YedekBilgisi bilgi,
}) async {
  if (bilgi.veri > veriSurumu) throw YeniYedek();
  final gelenYol = p.join(gelen.path, p.basename(yol));
  // Boş dosya da hatasız açılır ve notların yerine boşluk koyardı.
  final v = File(gelenYol);
  if (!v.existsSync() || v.lengthSync() < 512) throw const FormatException();
  // Önce kenarda açılıp eski sürümse güncellenir; bozuksa burada anlaşılır.
  final deneme = await Depo.ac(f, gelenYol);
  try {
    await deneme.saglamMi();
    for (final MapEntry(:key, :value) in simdiki.ayarlar.entries) {
      if (_yerel(key)) await deneme.ayarYaz(key, value);
    }
  } finally {
    await deneme.kapat();
  }
  await simdiki.kapat();
  final dosyalar = Directory(p.join(p.dirname(yol), 'dosyalar'));
  final eskiDosyalar = Directory('${dosyalar.path}.onceki');
  try {
    if (eskiDosyalar.existsSync()) await eskiDosyalar.delete(recursive: true);
    if (dosyalar.existsSync()) await dosyalar.rename(eskiDosyalar.path);
    for (final e in _yan) {
      final d = File('$yol$e');
      if (d.existsSync()) await d.rename('$yol.onceki$e');
    }
    final yeni = Directory(p.join(gelen.path, 'dosyalar'));
    if (yeni.existsSync()) await yeni.rename(dosyalar.path);
    await File(gelenYol).rename(yol);
    final d = await Depo.ac(f, yol);
    yarimYuklemeyiToparla(yol);
    return d;
  } on Object catch (e) {
    debugPrint('Yedek konamadı, eskiye dönülüyor: $e');
    for (final e in _yan) {
      final d = File('$yol$e');
      if (d.existsSync()) d.deleteSync();
    }
    yarimYuklemeyiToparla(yol);
    rethrow;
  }
}

/// Geri yükleme yarıda kesildiyse (telefon kapandıysa) ya bitirir ya da eski
/// notları yerine koyar. Her açılışta çağrılır.
void yarimYuklemeyiToparla(String yol) {
  final eski = File('$yol.onceki');
  final dosyalar = Directory(p.join(p.dirname(yol), 'dosyalar'));
  final eskiDosyalar = Directory('${dosyalar.path}.onceki');
  if (File(yol).existsSync() && eski.existsSync()) {
    // Yenisi yerinde; eskiler artık gerekmez.
    if (eskiDosyalar.existsSync()) eskiDosyalar.deleteSync(recursive: true);
    for (final e in _yan) {
      final d = File('$yol.onceki$e');
      if (d.existsSync()) d.deleteSync();
    }
    return;
  }
  if (eskiDosyalar.existsSync()) {
    if (dosyalar.existsSync()) dosyalar.deleteSync(recursive: true);
    eskiDosyalar.renameSync(dosyalar.path);
  }
  for (final e in _yan.reversed) {
    final d = File('$yol.onceki$e');
    if (d.existsSync()) d.renameSync('$yol$e');
  }
}
