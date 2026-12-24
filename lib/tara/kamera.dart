import 'package:flutter/services.dart';

import 'kenar_bul.dart';

/// Açılan kameranın görüntüsü.
typedef KameraGoruntusu = ({
  int doku,
  double en,
  double boy,

  /// Görüntü dik dursun diye kaç çeyrek tur döndürülmeli.
  int ceyrek,
  bool isik,
});

class KameraHatasi implements Exception {
  const KameraHatasi({this.yok = false});

  /// Telefonda arka kamera yok.
  final bool yok;
}

/// Tarama kamerası. Denemelerde sahtesi konur.
abstract class Kamera {
  static Kamera ornek = TelefonKamerasi();

  /// [hizli]: netleme beklenmeden çekilir; bazı kameralar netlemede takılır.
  Future<KameraGoruntusu> ac(
    Future<void> Function(GriResim) kare, {
    bool hizli = false,
  });
  Future<void> cek(String yol);
  Future<void> isik(bool acik);
  Future<void> kapat();
}

class TelefonKamerasi implements Kamera {
  static const _k = MethodChannel('noteclub/kamera');

  @override
  Future<KameraGoruntusu> ac(
    Future<void> Function(GriResim) kare, {
    bool hizli = false,
  }) async {
    _k.setMethodCallHandler((c) async {
      if (c.method != 'kare') return;
      final m = c.arguments as Map;
      await kare(
        GriResim(m['en'] as int, m['boy'] as int, m['veri'] as Uint8List),
      );
    });
    try {
      final m = (await _k.invokeMapMethod<String, Object?>('ac', hizli))!;
      final don = m['donus']! as int;
      final kendi = m['kendiDoner']! as bool;
      final en = (m['en']! as int).toDouble();
      final boy = (m['boy']! as int).toDouble();
      final yatik = don % 180 != 0;
      return (
        doku: m['doku']! as int,
        en: yatik ? boy : en,
        boy: yatik ? en : boy,
        ceyrek: kendi ? 0 : don ~/ 90,
        isik: m['isik']! as bool,
      );
    } on PlatformException catch (e) {
      throw KameraHatasi(yok: e.code == 'yok');
    }
  }

  @override
  Future<void> cek(String yol) => _k.invokeMethod('cek', yol);
  @override
  Future<void> isik(bool acik) => _k.invokeMethod('isik', acik);
  @override
  Future<void> kapat() async {
    _k.setMethodCallHandler(null);
    await _k.invokeMethod<void>('kapat');
  }
}
