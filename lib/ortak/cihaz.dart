import 'package:flutter/services.dart';

/// Android tarafındaki küçük işlere açılan kapı.
abstract final class Cihaz {
  static const _kanal = MethodChannel('noteclub/cihaz');

  /// Android 12 ve sonrasında açılış ekranını uygulama temasına uydurur.
  static Future<void> temaBildir(String tema) async {
    try {
      await _kanal.invokeMethod<void>('tema', tema);
    } on PlatformException {
      // Yalnız açılış ekranının rengini etkiler; uygulama çalışmayı sürdürür.
    } on MissingPluginException {
      // Denemelerde Android tarafı yoktur.
    }
  }
}
