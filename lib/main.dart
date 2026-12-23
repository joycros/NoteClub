import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'ayarlar/lisanslar.dart';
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
  final klasor = await getDatabasesPath();
  final depo = await Depo.ac(databaseFactory, p.join(klasor, 'noteclub.db'));
  runApp(NoteclubUygulamasi(depo: depo));
}
