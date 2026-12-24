/// Android'in yazdırma ekranı. Uygulama kâğıda uygun PDF üretir, gerisini
/// telefonun kendi yazdırma ekranı yapar; uygulama internete bağlanmaz.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';

import '../dil/dil.dart';
import 'pencere.dart';

/// Seçilen kâğıda göre PDF üretir.
typedef PdfUreten = Future<Uint8List> Function(PdfPageFormat kagit);

enum YazdirmaSonucu { acildi, servisYok }

class Yazdirma {
  static Yazdirma ornek = Yazdirma();
  static const _kanal = MethodChannel('noteclub/yazdir');

  /// Mektup boyu kâğıt kullanan ülkeler; ötekilerde A4 ile başlanır.
  static const _mektup = {
    'US', 'CA', 'MX', 'PH', 'CO', 'CL', 'VE', 'CR', 'GT', 'NI', 'PA', 'SV', //
    'DO', 'PR',
  };
  static PdfPageFormat get ilkKagit =>
      _mektup.contains(PlatformDispatcher.instance.locale.countryCode)
      ? PdfPageFormat.letter
      : PdfPageFormat.a4;

  final _hazir = <String, String>{};
  PdfUreten? _uret;
  int _is = 0;

  static String _boy(double en, double boy) => '${en.round()}x${boy.round()}';

  /// Önceki yazdırmadan kalan dosyalar silinir, yeni işin klasörü açılır.
  Future<Directory> _klasor() async {
    final k = Directory(p.join((await getTemporaryDirectory()).path, 'yazdir'));
    if (_hazir.isEmpty && k.existsSync()) await k.delete(recursive: true);
    return k.create(recursive: true);
  }

  Future<String> _dosya(PdfPageFormat k) async {
    final ad = _boy(k.width, k.height);
    final eski = _hazir[ad];
    if (eski != null) return eski;
    final is_ = _is;
    final b = await _uret!(k);
    final f = File(p.join((await _klasor()).path, '$is_-$ad.pdf'));
    await f.writeAsBytes(b, flush: true);
    if (is_ == _is) _hazir[ad] = f.path;
    return f.path;
  }

  /// Yazdırma ekranı kâğıt değişince buradan yenisini ister. Üretilemezse ilk
  /// hazırlanan verilir; telefon onu kâğıda sığdırır.
  Future<Object?> _iste(MethodCall c) async {
    switch (c.method) {
      case 'kagit':
        final m = c.arguments as Map;
        final k = PdfPageFormat(
          (m['en'] as num).toDouble(),
          (m['boy'] as num).toDouble(),
        );
        try {
          return await _dosya(k).timeout(const Duration(seconds: 40));
        } on Object catch (e) {
          debugPrint('Kâğıda göre hazırlanamadı: $e');
          return _hazir.values.firstOrNull;
        }
      case 'bitti':
        _uret = null;
    }
    return null;
  }

  Future<YazdirmaSonucu> ac(String ad, PdfUreten uret) async {
    if (!(await _kanal.invokeMethod<bool>('var') ?? false)) {
      return YazdirmaSonucu.servisYok;
    }
    _is++;
    _hazir.clear();
    _uret = uret;
    _kanal.setMethodCallHandler(_iste);
    final k = ilkKagit;
    // Uygulama arkaya geçmeden bir kâğıt hazır olsun.
    final yol = await _dosya(k);
    final oldu = await _kanal.invokeMethod<bool>('ac', {
      'ad': ad,
      'yol': yol,
      'en': k.width,
      'boy': k.height,
    });
    return oldu ?? false ? YazdirmaSonucu.acildi : YazdirmaSonucu.servisYok;
  }
}

/// Yazdırma ekranını açar. Telefonda yazdırma yoksa söyler, [paylas] ile PDF
/// olarak paylaşmayı önerir.
Future<void> yazdir(
  BuildContext context, {
  required String ad,
  required PdfUreten uret,
  required Future<void> Function() paylas,
}) async {
  try {
    final s = await Yazdirma.ornek.ac(ad, uret);
    if (s == YazdirmaSonucu.servisYok && context.mounted) {
      bildir(
        context,
        'Telefonunda yazdırma hizmeti yok'.tr,
        eylem: 'PDF olarak paylaş'.tr,
        onEylem: () => unawaited(paylas()),
      );
    }
  } on Object catch (e, iz) {
    debugPrint('Yazdırılamadı: $e\n$iz');
    if (context.mounted) bildir(context, 'Yazdırma ekranı açılamadı'.tr);
  }
}

/// [en]×[boy] sayfayı [kagit]a kenar bırakarak sığdırır.
PdfRect kagidaSigdir(PdfPageFormat kagit, double en, double boy) {
  final kenar = math.min(18.0, kagit.width * .03);
  final k = math.min(
    (kagit.width - kenar * 2) / en,
    (kagit.height - kenar * 2) / boy,
  );
  return PdfRect(
    (kagit.width - en * k) / 2,
    (kagit.height - boy * k) / 2,
    en * k,
    boy * k,
  );
}
