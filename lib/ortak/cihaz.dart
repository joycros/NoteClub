import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import 'pencere.dart';

enum Izin { mikrofon, sesler, kamera, depolama }

enum IzinDurumu { var_, yok, kapali }

typedef GelenDosya = ({File dosya, String ad});
typedef TelefonSesi = ({String adres, String ad, Duration sure});

/// Android tarafındaki küçük işlere açılan kapı. Denemelerde sahtesi konur.
class Cihaz {
  static Cihaz ornek = Cihaz();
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

  /// Bildirimlerde ve parmak izi penceresinde görünen yazıları verir.
  static Future<void> metinleriBildir() async {
    try {
      await _kanal.invokeMethod<void>('metinler', {
        'kanal': 'Hatırlatmalar'.tr,
        'kanalAciklama': 'Saatli görev ve etkinlikler'.tr,
        'sesKaydi': 'Ses kaydı'.tr,
        'suruyor': 'Ses kaydı sürüyor'.tr,
        'durakladi': 'Ses kaydı durakladı'.tr,
        'bitir': 'Bitir'.tr,
        'sifreyle': 'Şifreyle aç'.tr,
      });
    } on PlatformException {
      // Yazılar eski dilde kalır; başka bir şeyi etkilemez.
    } on MissingPluginException {
      // Denemelerde Android tarafı yoktur.
    }
  }

  /// Belgeler klasörüne yazmak yalnız eski Android'de izin ister.
  Future<bool> depolamaIzniGerek() async =>
      await _kanal.invokeMethod<bool>('depolamaIzniGerek') ?? false;

  Future<bool> izinVar(Izin i) async =>
      await _kanal.invokeMethod<bool>('izinVar', i.name) ?? false;

  Future<IzinDurumu> izinIste(Izin i) async =>
      switch (await _kanal.invokeMethod<String>('izinIste', i.name)) {
        'var' => IzinDurumu.var_,
        'kapali' => IzinDurumu.kapali,
        _ => IzinDurumu.yok,
      };

  Future<void> ayarlariAc() => _kanal.invokeMethod<void>('ayarlar');

  /// Telefonun dosya seçicisini açar; vazgeçilirse liste boştur. Dönen
  /// dosyalar geçici kopyalardır. [klasor] verilirse seçici orada açılır.
  Future<List<GelenDosya>> dosyaSec(
    List<String> turler, {
    bool coklu = false,
    String? klasor,
  }) async => _dosyalar(
    await _kanal.invokeListMethod<Object?>('dosyaSec', {
      'turler': turler,
      'coklu': coklu,
      'klasor': klasor,
    }),
  );

  Future<List<TelefonSesi>> telefondakiSesler() async => [
    for (final m
        in await _kanal.invokeListMethod<Object?>('telefondakiSesler') ??
            const [])
      if (m is Map)
        (
          adres: m['adres'] as String,
          ad: m['ad'] as String,
          sure: Duration(milliseconds: m['sure'] as int),
        ),
  ];

  Future<GelenDosya> sesAl(TelefonSesi s) async => _dosyalar(
    await _kanal.invokeListMethod<Object?>('sesAl', s.adres),
  ).single;

  static List<GelenDosya> _dosyalar(List<Object?>? l) => [
    for (final m in l ?? const [])
      if (m is Map) (dosya: File(m['yol'] as String), ad: m['ad'] as String),
  ];
}

/// İzni ister; verilmezse ne olduğunu söyler. Artık sorulamıyorsa telefonun
/// ayarlarına götüren düğme çıkar.
Future<bool> izinAl(BuildContext context, Izin i, String neden) async {
  final d = await Cihaz.ornek.izinIste(i);
  if (d == IzinDurumu.var_) return true;
  if (context.mounted) {
    bildir(
      context,
      neden,
      eylem: d == IzinDurumu.kapali ? 'Ayarlar'.tr : null,
      onEylem: d == IzinDurumu.kapali ? Cihaz.ornek.ayarlariAc : null,
    );
  }
  return false;
}
