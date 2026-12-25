import 'dart:convert';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../cizim/cizim_belgesi.dart';
import '../cizim/cizim_kodu.dart';
import '../cizim/murekkep.dart';
import '../dil/dil.dart';
import '../notlar/not_icerigi.dart';
import '../notlar/parcalar/resim_parcasi.dart';
import '../ortak/bicim.dart';
import '../ortak/renkler.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';
import '../veri/modeller.dart';
import 'ornek_cizimi.dart';
import 'ornek_metni.dart';

/// Örnekleri kendi dilinde yazılmış olanlar; diğerlerinde İngilizcesi gelir.
const ornekDilleri = {'tr', 'en', 'es', 'pt', 'de', 'fr', 'it'};

String get ornekDili =>
    ornekDilleri.contains(Dil.simdi.name) ? Dil.simdi.name : 'en';

/// İlk açılışta örnek notları koyar. Bir aksilik olursa uygulama örneksiz
/// açılır; örnekler sonradan Ayarlar'dan eklenebilir.
Future<void> ilkOrnekleriKoy(Depo depo, {AssetBundle? varliklar}) async {
  if (!depo.ornekBekliyor) return;
  try {
    await ornekleriEkle(depo, varliklar: varliklar);
  } on Object catch (e) {
    debugPrint('Örnek notlar eklenemedi: $e');
    await depo.ornekleriGec();
  }
}

/// "Örnekler" klasörünü açık çalışma alanına ekler. Aynı adda klasör varsa
/// yanına numara gelir, eskisine dokunulmaz.
Future<void> ornekleriEkle(Depo depo, {AssetBundle? varliklar}) async {
  final v = varliklar ?? rootBundle, dil = ornekDili;
  final b = bolumlereAyir(
    await v.loadString('assets/ornek/$dil.txt', cache: false),
  );
  final yazilar =
      jsonDecode(
            await v.loadString('assets/ornek/el_yazisi.json', cache: false),
          )
          as Map;
  final el = <String, List<List<num>>>{
    for (final k in ['ortak', dil])
      for (final e in (yazilar[k] as Map).entries)
        e.key as String: [
          for (final s in e.value as List) (s as List).cast<num>(),
        ],
  };
  final cizer = OrnekCizimi(
    el,
    _koyuMu(depo) ? KagitRengi.koyu : KagitRengi.beyaz,
  );
  final gezi = await v.load('assets/ornek/gezi.jpg');
  final dosya = await depo.dosyalar.ekleBayt(
    gezi.buffer.asUint8List(gezi.offsetInBytes, gezi.lengthInBytes),
    'jpg',
  );

  const sira = ['hosgeldin', 'fizik', 'hafta', 'gezi', 'cizim'];
  final kimlik = {for (final a in sira) a: yeniKimlik()};
  final sayfalar = <OrnekSayfasi>[];
  for (final a in sira) {
    final s = b[a]!, cizimler = <String, CizimKaydi>{};
    var icerik = '', ozet = '';
    if (a == 'cizim') {
      final c = cizer.ornek();
      cizimler[kimlik[a]!] = _kayit(c);
      ozet = c.ozet;
    } else {
      final belge =
          OrnekMetni(
            sayfa: (ad) => kimlik[ad],
            baslik: (ad) => b[ad]!.baslik,
            resim: (_) => resimDugumu(dosya, en: 1200, boy: 750),
            cizim: (_) {
              final id = yeniKimlik();
              cizimler[id] = _kayit(cizer.grafik());
              return id;
            },
          ).belge([
            for (final x in s.satirlar)
              x.replaceAll('{etkinlik}', b['etkinlik']!.baslik),
          ]);
      icerik = belgeYaz(belge);
      ozet = belgeOzeti(belge);
    }
    sayfalar.add((
      id: kimlik[a]!,
      tur: a == 'cizim' ? SayfaTuru.cizim : SayfaTuru.not,
      baslik: s.baslik,
      icerik: icerik,
      ozet: ozet,
      simge: s.simge,
      renk: s.renk,
      sabit: a == 'hosgeldin',
      cizimler: cizimler,
    ));
  }

  final adlar = {for (final k in depo.klasorler()) k.ad};
  final ad = 'Örnekler'.tr;
  var klasor = ad;
  for (var i = 2; adlar.contains(klasor); i++) {
    klasor = '$ad $i';
  }
  final yarin = gunBasi(DateTime.now());
  await depo.ornekleriKoy(
    klasorAdi: klasor,
    sayfalar: sayfalar,
    etkinlik: Gorev(
      id: yeniKimlik(),
      no: depo.butunGorevler.fold(0, (n, g) => g.no > n ? g.no : n) + 1,
      etkinlik: true,
      ad: b['etkinlik']!.baslik,
      gun: DateTime(yarin.year, yarin.month, yarin.day + 1),
      saat: 10 * 60,
      renk: VurguRenk.mercan,
      tamam: null,
      olusturma: DateTime.now(),
    ),
  );
}

CizimKaydi _kayit(CizimBelgesi b) => (
  yapi: b.yapi(),
  kagitlar: {for (final s in b.sayfalar) s.id: ogeleriYaz(s.ogeler)},
);

bool _koyuMu(Depo d) => switch (d.ayar('tema')) {
  'koyu' => true,
  'acik' => false,
  _ => PlatformDispatcher.instance.platformBrightness == Brightness.dark,
};
