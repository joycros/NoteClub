import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../dil/dil.dart';

/// PDF açılamadı. [sifreli] ise parola istiyordur.
class PdfHatasi implements Exception {
  const PdfHatasi({this.sifreli = false});
  final bool sifreli;

  String get yazi => sifreli
      ? 'Bu PDF parolalı, açılamadı'.tr
      : 'Bu dosya açılamadı, bozuk olabilir'.tr;

  @override
  String toString() => 'PdfHatasi(sifreli: {0})'.trp([sifreli]);
}

/// PDF sayfalarını resme çeviren taraf. Denemelerde sahtesi konur.
abstract class PdfMotoru {
  static PdfMotoru ornek = TelefonPdfMotoru();

  /// Sayfa boyutları, sırasıyla.
  Future<List<ui.Size>> bilgi(String yol);
  Future<ui.Image> ciz(String yol, int sayfa, int en);
  Future<void> birak();
}

class TelefonPdfMotoru implements PdfMotoru {
  static const _kanal = MethodChannel('noteclub/pdf');

  Future<T> _cagir<T>(String is_, [Object? girdi]) async {
    try {
      return (await _kanal.invokeMethod<T>(is_, girdi)) as T;
    } on PlatformException catch (e) {
      throw PdfHatasi(sifreli: e.code == 'sifreli');
    }
  }

  @override
  Future<List<ui.Size>> bilgi(String yol) async {
    final l = await _cagir<Float64List>('bilgi', yol);
    if (l.isEmpty) throw const PdfHatasi();
    return [
      for (var i = 0; i < l.length; i += 2)
        ui.Size(l[i] < 1 ? 1 : l[i], l[i + 1] < 1 ? 1 : l[i + 1]),
    ];
  }

  @override
  Future<ui.Image> ciz(String yol, int sayfa, int en) async {
    final m = await _cagir<Map<Object?, Object?>>('ciz', {
      'yol': yol,
      'sayfa': sayfa,
      'en': en,
    });
    final b = await ui.ImmutableBuffer.fromUint8List(m['veri']! as Uint8List);
    final t = ui.ImageDescriptor.raw(
      b,
      width: m['en']! as int,
      height: m['boy']! as int,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    try {
      final k = await t.instantiateCodec();
      final r = (await k.getNextFrame()).image;
      k.dispose();
      return r;
    } finally {
      t.dispose();
      b.dispose();
    }
  }

  @override
  Future<void> birak() async {
    try {
      await _kanal.invokeMethod<void>('birak');
    } on MissingPluginException {
      // Denemelerde Android tarafı yoktur.
    }
  }
}
