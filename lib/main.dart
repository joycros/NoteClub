import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'ayarlar/lisanslar.dart';
import 'ortak/hata.dart';
import 'uygulama.dart';
import 'veri/depo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  yaziTipiLisanslariniEkle();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final ekran = PlatformDispatcher.instance.views.first;
  if (ekran.physicalSize.shortestSide / ekran.devicePixelRatio < 600) {
    // Telefon yalnız dikey; tablet iki yönde de çalışır.
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  hatalariDinle();
  await _baslat();
}

Future<void> _baslat() async {
  try {
    final klasor = await getDatabasesPath();
    final depo = await Depo.ac(databaseFactory, p.join(klasor, 'noteclub.db'));
    runApp(NoteclubUygulamasi(depo: depo));
    // Açılışı yavaşlatmasın diye biraz sonra.
    Future<void>.delayed(const Duration(seconds: 12), () async {
      try {
        await depo.dosyalariTemizle();
      } on Object catch (e) {
        debugPrint('Temizlik yarım kaldı: $e');
      }
    });
  } on Object catch (e, iz) {
    // Kayıt açılamazsa hiçbir şey silinmez; yalnız durum söylenir.
    debugPrint('Kayıt açılamadı: $e\n$iz');
    runApp(const AcilamadiEkrani(yeniden: _baslat));
  }
}
