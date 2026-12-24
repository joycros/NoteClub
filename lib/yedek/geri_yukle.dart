import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../dil/dil.dart';
import '../ayarlar/ayar_parcalari.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/surum.dart';
import '../ortak/bicim.dart';
import '../ortak/cihaz.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ses/kayit_denetimi.dart';
import '../uygulama.dart';
import '../veri/depo.dart';
import '../veri/veritabani.dart';
import 'yedek.dart';

String boyutYazisi(int b) => b < 1000 * 1000
    ? '{0} KB'.trp([(b / 1000).ceil()])
    : '{0} MB'.trp([ondalik((b / 1e6).toStringAsFixed(b < 1e7 ? 1 : 0))]);

/// Uzun süren işte ekranı kaplayan bekleme penceresi.
Future<T> beklet<T>(
  BuildContext context,
  String yazi,
  Future<T> Function() is_,
) async {
  final yol = Navigator.of(context, rootNavigator: true);
  final pencere = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
            decoration: BoxDecoration(
              color: context.renk.kart,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: context.renk.yazi,
                ),
                const SizedBox(height: 18),
                Text(
                  yazi,
                  style: TextStyle(fontSize: 15.5, color: context.renk.yazi),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  yol.push(pencere).ignore();
  try {
    return await is_();
  } finally {
    if (pencere.isActive) yol.removeRoute(pencere);
  }
}

/// Otomatik yedeklerden biri ya da telefondaki bir dosya seçilir.
class GeriYukleSayfasi extends StatefulWidget {
  const GeriYukleSayfasi({super.key});

  @override
  State<GeriYukleSayfasi> createState() => _GeriYukleSayfasiState();
}

class _GeriYukleSayfasiState extends State<GeriYukleSayfasi> {
  late final Future<YedekDurumu> _durum = YedekKapisi.ornek.durum();

  Future<void> _dosyadan() async {
    final List<GelenDosya> l;
    try {
      l = await Cihaz.ornek.dosyaSec(const [
        'application/zip',
        'application/x-zip-compressed',
        'application/octet-stream',
      ], klasor: 'Documents/$uygulamaAdi');
    } on Object catch (e) {
      if (mounted) bildir(context, yedekHatasi(e));
      return;
    }
    if (l.isEmpty || !mounted) return;
    try {
      await _yukle(l.single.dosya.path);
    } finally {
      if (l.single.dosya.existsSync()) l.single.dosya.deleteSync();
    }
  }

  Future<void> _yukle(String kaynak) async {
    if (KayitDenetimi.ornek.suruyor) {
      bildir(context, 'Önce süren ses kaydını bitir'.tr);
      return;
    }
    final depo = context.depoOku;
    final gecici = Directory(
      p.join((await getTemporaryDirectory()).path, 'geri_yukle'),
    );
    if (!mounted) return;
    try {
      final b = await beklet(
        context,
        'Yedek okunuyor…'.tr,
        () => YedekKapisi.ornek.coz(kaynak, gecici.path),
      );
      if (!mounted) return;
      final evet = await onayla(
        context,
        baslik: 'Bu yedeğe dönülsün mü?'.tr,
        metin:
            '${b.zaman == null ? 'Yedekte {0} sayfa var.'.trp([b.sayfa]) : '{0} yedeğinde {1} sayfa var.'.trp([gunSaatYazisi(b.zaman!), b.sayfa])} '
            '${'Şimdiki notlarının yerine bunlar gelecek. Şimdiki halin de '
                'otomatik yedeklere eklenecek, istersen ona dönebilirsin.'.tr}',
        evet: 'Geri yükle'.tr,
      );
      if (!evet || !mounted) return;
      final yeni = await beklet(context, 'Geri yükleniyor…'.tr, () async {
        // Yanda açık sayfalar son yazılanları kaydedip kapansın.
        acikSayfalar.toList().forEach(acikSayfayiKapat);
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await YedekKapisi.ornek.iceride();
        return yedegiKoy(
          veritabaniFabrikasi,
          depo.yol,
          simdiki: depo,
          gelen: gecici,
          bilgi: b,
        );
      });
      await uygulamayiYenile(yeni, 'Geri yüklendi: {0} sayfa'.trp([b.sayfa]));
    } on Object catch (e) {
      debugPrint('Geri yüklenemedi: $e');
      if (depo.kapandi) {
        // Eski notlar yerine kondu; yeniden açılmaları gerekir.
        await uygulamayiYenile(
          await Depo.ac(veritabaniFabrikasi, depo.yol),
          yedekHatasi(e),
        );
      } else if (mounted) {
        bildir(context, yedekHatasi(e));
      }
    } finally {
      if (gecici.existsSync()) gecici.deleteSync(recursive: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return FutureBuilder(
      future: _durum,
      builder: (context, d) => AltSayfa(
        baslik: 'Yedekten geri yükle'.tr,
        alt: Text(
          'Otomatik yedekler uygulamanın içinde durur; uygulama '
                  'silinirse onlar da silinir. Telefon değiştirirken "Şimdi '
                  'yedekle" ile çıkan dosyayı yeni telefona taşı.'
              .tr,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, height: 1.5, color: r.ikincil),
        ),
        children: [
          AyarKarti(
            children: [
              AyarSatiri(
                simge: S.kitaplik,
                ad: 'Dosyadan seç'.tr,
                aciklama: 'Belgeler › {uygulama} klasöründeki yedek'.tr,
                ok: true,
                onTap: _dosyadan,
              ),
            ],
          ),
          if (d.data case final y?)
            AyarKarti(
              baslik: 'Otomatik yedekler'.tr,
              children: [
                if (y.yedekler.isEmpty)
                  AyarSatiri(
                    ad: 'Henüz yok'.tr,
                    aciklama: 'İlk yedek bu gece alınır'.tr,
                  ),
                for (final x in y.yedekler)
                  AyarSatiri(
                    simge: S.gecmis,
                    ad: gunSaatYazisi(x.zaman),
                    aciklama: boyutYazisi(x.boyut),
                    ok: true,
                    onTap: () => _yukle(x.yol),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
