import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../dil/dil.dart';
import 'pencere.dart';

/// Uygulamanın her yerinden bildirim gösterebilmek için.
final mesajAnahtari = GlobalKey<ScaffoldMessengerState>();

String get kayitHatasiYazisi =>
    'Kaydedilemedi. Telefonda boş yer kalmamış olabilir.'.tr;

/// Kayda yazılamadığını gösteren hatalar.
bool kayitHatasi(Object e) =>
    e is DatabaseException || e is FileSystemException;

/// Yakalanmamış kayıt hataları sessizce geçmesin: kullanıcıya söylenir.
void hatalariDinle() {
  PlatformDispatcher.instance.onError = (hata, iz) {
    debugPrint('Yakalanmamış hata: $hata\n$iz');
    if (!kayitHatasi(hata)) return false;
    final m = mesajAnahtari.currentState;
    if (m != null) bildirimGoster(m, kayitHatasiYazisi);
    return true;
  };
}
