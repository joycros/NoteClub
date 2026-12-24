import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'ayarlar/lisanslar.dart';
import 'dil/dil.dart';
import 'ornek/ornekler.dart';
import 'ortak/hata.dart';
import 'ses/kayit_denetimi.dart';
import 'uygulama.dart';
import 'veri/depo.dart';
import 'veri/veritabani.dart';
import 'yedek/yedek.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  yaziTipiLisanslariniEkle();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // Pencerenin değil ekranın boyu: tablet bölünmüş ekranda da tablettir.
  final ekran = PlatformDispatcher.instance.views.first.display;
  if (ekran.size.shortestSide / ekran.devicePixelRatio < 600) {
    // Telefon yalnız dikey; tablet iki yönde de çalışır.
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  hatalariDinle();
  await _baslat();
}

Future<void> _baslat() async {
  // İlk çalışma alanının adı da bu dilde konur.
  Dil.simdi = Dil.telefonunki();
  try {
    final klasor = await getDatabasesPath();
    final yol = p.join(klasor, 'noteclub.db');
    yarimYuklemeyiToparla(yol);
    final depo = await Depo.ac(veritabaniFabrikasi, yol);
    await ilkOrnekleriKoy(depo);
    runApp(NoteclubUygulamasi(depo: depo));
    unawaited(
      YedekKapisi.ornek
          .otomatik(depo.ayar('yedek_otomatik') != '0')
          .onError((e, _) => debugPrint('Gece yedeği kurulamadı: $e')),
    );
    // Kayıt sürerken uygulama kapandıysa ses kaybolmasın.
    unawaited(
      KayitDenetimi.ornek
          .kurtar(depo)
          .onError((e, _) => debugPrint('Kayıt kurtarılamadı: $e')),
    );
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
