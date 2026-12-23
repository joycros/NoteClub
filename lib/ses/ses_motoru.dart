import 'package:flutter/services.dart';

typedef KayitDurumu = ({String? yol, String durum, Duration sure, int seviye});
typedef CalmaDurumu = ({String? dosya, Duration yer, bool caliyor, bool bitti});

/// Mikrofon ve hoparlör. Denemelerde sahtesi konur.
abstract class SesMotoru {
  static SesMotoru ornek = TelefonSesMotoru();

  Future<void> kayitBasla(String yol, String ad);
  Future<void> kayitDuraklat();
  Future<void> kayitSurdur();
  Future<void> kayitBitir();

  /// Biten kaydın yazıldığını bildirir; yenisi başlayabilir.
  Future<void> kayitUnut();
  Future<KayitDurumu> kayitDurum();

  /// Ham kaydı dinlenecek dosyaya çevirir, süresini döndürür.
  Future<Duration> cevir(String ham, String hedef);

  Future<Duration> ac(String yol);
  Future<bool> cal();
  Future<void> dur();
  Future<void> git(Duration yer);
  Future<void> hiz(double kat);
  Future<CalmaDurumu> konum();
  Future<void> kapat([String? yalniz]);
}

class TelefonSesMotoru implements SesMotoru {
  static const _k = MethodChannel('noteclub/ses');

  @override
  Future<void> kayitBasla(String yol, String ad) =>
      _k.invokeMethod('kayitBasla', {'yol': yol, 'ad': ad});
  @override
  Future<void> kayitDuraklat() => _k.invokeMethod('kayitDuraklat');
  @override
  Future<void> kayitSurdur() => _k.invokeMethod('kayitSurdur');
  @override
  Future<void> kayitBitir() => _k.invokeMethod('kayitBitir');
  @override
  Future<void> kayitUnut() => _k.invokeMethod('kayitUnut');

  @override
  Future<KayitDurumu> kayitDurum() async {
    final m = (await _k.invokeMapMethod<String, Object?>('kayitDurum'))!;
    return (
      yol: m['yol'] as String?,
      durum: m['durum']! as String,
      sure: Duration(milliseconds: m['sure']! as int),
      seviye: m['seviye']! as int,
    );
  }

  @override
  Future<Duration> cevir(String ham, String hedef) async => Duration(
    milliseconds: (await _k.invokeMethod<int>('cevir', {
      'ham': ham,
      'hedef': hedef,
    }))!,
  );

  @override
  Future<Duration> ac(String yol) async =>
      Duration(milliseconds: (await _k.invokeMethod<int>('ac', yol))!);
  @override
  Future<bool> cal() async => await _k.invokeMethod<bool>('cal') ?? false;
  @override
  Future<void> dur() => _k.invokeMethod('dur');
  @override
  Future<void> git(Duration yer) => _k.invokeMethod('git', yer.inMilliseconds);
  @override
  Future<void> hiz(double kat) => _k.invokeMethod('hiz', kat);

  @override
  Future<CalmaDurumu> konum() async {
    final m = (await _k.invokeMapMethod<String, Object?>('konum'))!;
    return (
      dosya: m['dosya'] as String?,
      yer: Duration(milliseconds: m['ms']! as int),
      caliyor: m['caliyor']! as bool,
      bitti: m['bitti']! as bool,
    );
  }

  @override
  Future<void> kapat([String? yalniz]) => _k.invokeMethod('kapat', yalniz);
}
