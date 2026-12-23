import 'dart:io';

import 'package:path/path.dart' as p;

import 'kimlik.dart';

/// Resim, ses, PDF gibi büyük içeriklerin durduğu klasör. Sayfaların içinde
/// yalnız dosya adı yazılıdır; ad kimlik olduğu için hiç çakışmaz.
class Dosyalar {
  Dosyalar(String kok) : kok = Directory(kok);

  final Directory kok;

  static final adKalibi = RegExp(
    r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.[a-z0-9]+',
  );

  File dosya(String ad) => File(p.join(kok.path, p.basename(ad)));

  /// Dosyayı kopyalar ve yeni adını döndürür. Yarım kalan kopya asıl adıyla
  /// görünmez: önce geçici ada yazılır, bitince adı değişir.
  Future<String> ekle(File kaynak, {String? uzanti}) =>
      _yaz(uzanti ?? p.extension(kaynak.path), (g) => kaynak.copy(g.path));

  /// Uygulamanın geçici klasöründeki dosyayı buraya taşır.
  Future<String> tasi(File kaynak, {String? uzanti}) =>
      _yaz(uzanti ?? p.extension(kaynak.path), (g) async {
        try {
          return await kaynak.rename(g.path);
        } on FileSystemException {
          final y = await kaynak.copy(g.path);
          await kaynak.delete();
          return y;
        }
      });

  Future<void> sil(String ad) async {
    final f = dosya(ad);
    if (f.existsSync()) await f.delete();
  }

  Future<String> ekleBayt(List<int> b, String uzanti) =>
      _yaz(uzanti, (g) => g.writeAsBytes(b, flush: true));

  Future<String> _yaz(
    String uzanti,
    Future<File> Function(File gecici) yaz,
  ) async {
    await kok.create(recursive: true);
    var u = uzanti.replaceAll('.', '').toLowerCase();
    if (!RegExp(r'^[a-z0-9]{1,6}$').hasMatch(u)) u = 'dat';
    final ad = '${yeniKimlik()}.$u';
    final gecici = dosya('$ad.tmp');
    try {
      await yaz(gecici);
      await gecici.rename(dosya(ad).path);
    } on Object {
      if (gecici.existsSync()) gecici.deleteSync();
      rethrow;
    }
    return ad;
  }

  /// [kullanilan] dışında kalan dosyaları siler. Yeni eklenmiş olanlara
  /// dokunmaz: belki henüz sayfaya yazılmamıştır.
  Future<int> temizle(
    Set<String> kullanilan, {
    Duration enAz = const Duration(days: 1),
  }) async {
    if (!kok.existsSync()) return 0;
    var n = 0;
    final sinir = DateTime.now().subtract(enAz);
    await for (final f in kok.list()) {
      if (f is! File || kullanilan.contains(p.basename(f.path))) continue;
      if ((await f.lastModified()).isAfter(sinir)) continue;
      await f.delete();
      n++;
    }
    return n;
  }
}
