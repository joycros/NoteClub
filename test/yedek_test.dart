import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kimlik.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/ortak/hata.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/veri/veritabani.dart';
import 'package:noteclub/yedek/yedek.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'sahte.dart';
import 'yardimci.dart';

/// Başka bir klasörde, yedek gibi duran kayıt.
Future<Directory> yedekYap({
  int sayfa = 3,
  int surum = veriSurumu,
  bool bozuk = false,
}) async {
  final k = geciciKlasor();
  final yol = '${k.path}/noteclub.db';
  if (surum < veriSurumu) {
    await (await veritabaniAc(
      databaseFactoryFfiNoIsolate,
      yol,
      surum: surum,
    )).close();
  }
  final d = await depoAc(k);
  for (var i = 0; i < sayfa; i++) {
    await d.sayfaEkle(SayfaTuru.not, baslik: 'Yedekteki $i');
  }
  await d.ayarYaz('tema', 'acik');
  await d.kapat();
  Directory('${k.path}/dosyalar').createSync();
  File('${k.path}/dosyalar/a.png').writeAsBytesSync([1, 2, 3]);
  if (bozuk) {
    final b = File(yol).readAsBytesSync();
    File(
      yol,
    ).writeAsBytesSync([...b.take(200), ...List.filled(b.length - 200, 7)]);
  }
  return k;
}

void main() {
  sqfliteFfiInit();
  final f = databaseFactoryFfiNoIsolate;
  const bilgi = (veri: veriSurumu, sayfa: 3, zaman: null);

  Future<(Directory, Depo)> simdiki() async {
    final k = geciciKlasor();
    final d = await depoAc(k);
    await d.sayfaEkle(SayfaTuru.not, baslik: 'Şimdiki');
    await d.ayarYaz('kilit_sifre', 'k:buradaki');
    await d.ayarYaz('yedek_otomatik', '0');
    Directory('${k.path}/dosyalar').createSync();
    File('${k.path}/dosyalar/eski.png').writeAsBytesSync([9]);
    return (k, d);
  }

  test('yedek şimdikinin yerine geçer, bu telefonun kilidi kalır', () async {
    final (k, d) = await simdiki();
    final y = await yedegiKoy(
      f,
      d.yol,
      simdiki: d,
      gelen: await yedekYap(),
      bilgi: bilgi,
    );
    expect(y.sayfalar.map((s) => s.baslik).toSet(), {
      'Yedekteki 0',
      'Yedekteki 1',
      'Yedekteki 2',
    });
    expect(y.ayar('tema'), 'acik');
    expect(y.ayar('kilit_sifre'), 'k:buradaki');
    expect(y.ayar('yedek_otomatik'), '0');
    expect(File('${k.path}/dosyalar/a.png').existsSync(), isTrue);
    expect(File('${k.path}/dosyalar/eski.png').existsSync(), isFalse);
    expect(k.listSync().where((e) => e.path.contains('onceki')), isEmpty);
    await y.kapat();
    final yine = await depoAc(k);
    expect(yine.sayfalar, hasLength(3));
    await yine.kapat();
  });

  test('bozuk yedekte şimdiki notlar olduğu gibi kalır', () async {
    final (k, d) = await simdiki();
    final gelen = await yedekYap(bozuk: true);
    await expectLater(
      yedegiKoy(f, d.yol, simdiki: d, gelen: gelen, bilgi: bilgi),
      throwsA(anything),
    );
    if (d.kapandi) {
      final y = await depoAc(k);
      expect(y.sayfalar.single.baslik, 'Şimdiki');
      await y.kapat();
    } else {
      expect(d.sayfalar.single.baslik, 'Şimdiki');
      await d.kapat();
    }
    expect(File('${k.path}/dosyalar/eski.png').existsSync(), isTrue);
  });

  test('daha yeni sürümün yedeği alınmaz', () async {
    final (_, d) = await simdiki();
    await expectLater(
      yedegiKoy(
        f,
        d.yol,
        simdiki: d,
        gelen: await yedekYap(),
        bilgi: (veri: veriSurumu + 1, sayfa: 3, zaman: null),
      ),
      throwsA(isA<YeniYedek>()),
    );
    expect(d.kapandi, isFalse);
    await d.kapat();
  });

  for (var s = 1; s < veriSurumu; s++) {
    test('veri düzeni $s olan eski yedek güncellenerek açılır', () async {
      final (_, d) = await simdiki();
      final y = await yedegiKoy(
        f,
        d.yol,
        simdiki: d,
        gelen: await yedekYap(surum: s),
        bilgi: (veri: s, sayfa: 3, zaman: null),
      );
      expect(y.sayfalar, hasLength(3));
      await y.kapat();
    });
  }

  group('geri yükleme yarıda kesilirse', () {
    Future<Directory> kur(List<String> adimlar) async {
      final (k, d) = await simdiki();
      await d.kapat();
      final y = await yedekYap();
      final db = '${k.path}/noteclub.db', ds = '${k.path}/dosyalar';
      for (final a in adimlar) {
        switch (a) {
          case 'dosya kenara':
            Directory(ds).renameSync('$ds.onceki');
          case 'kayıt kenara':
            File(db).renameSync('$db.onceki');
          case 'yeni dosya':
            Directory('${y.path}/dosyalar').renameSync(ds);
          case 'yeni kayıt':
            File('${y.path}/noteclub.db').renameSync(db);
          case 'eski dosya silindi':
            Directory('$ds.onceki').deleteSync(recursive: true);
        }
      }
      yarimYuklemeyiToparla(db);
      return k;
    }

    const adimlar = [
      'dosya kenara',
      'kayıt kenara',
      'yeni dosya',
      'yeni kayıt',
      'eski dosya silindi',
    ];
    for (var n = 0; n <= adimlar.length; n++) {
      test(n == 0 ? 'hiç başlamadan' : adimlar[n - 1], () async {
        final k = await kur(adimlar.sublist(0, n));
        final d = await depoAc(k);
        final yeni = n >= 4;
        expect(d.sayfalar, hasLength(yeni ? 3 : 1));
        expect(
          File('${k.path}/dosyalar/${yeni ? 'a' : 'eski'}.png').existsSync(),
          isTrue,
        );
        expect(k.listSync().where((e) => e.path.contains('onceki')), isEmpty);
        await d.kapat();
      });
    }
  });

  group('ekran', () {
    setUpAll(yaziTipleriniYukle);
    late SahteYedek kapi;
    setUp(() {
      KilitKapisi.ornek = SahteKilit();
      final geciciYol = geciciKlasor().path;
      YedekKapisi.ornek = kapi = SahteYedek(geciciKlasor());
      Cihaz.ornek = SahteCihaz();
      veritabaniFabrikasi = f;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (c) async => geciciYol,
          );
    });

    Future<Depo> ayarlar(WidgetTester t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => d.sayfaEkle(SayfaTuru.not, baslik: 'Şimdiki'));
      await t.uygulamayiAc(d);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      await t.bekle();
      return d;
    }

    testWidgets('şimdi yedekle: nereye gittiğini söyler', (t) async {
      await ayarlar(t);
      expect(find.textContaining('Son yedek: Dün'), findsOneWidget);
      await t.tap(dugme(RegExp('^Şimdi yedekle')));
      await t.bekle();
      expect(find.textContaining('Belgeler › $uygulamaAdi'), findsOneWidget);
      expect(find.text('Paylaş'), findsOneWidget);
    });

    testWidgets('kilitli sayfa varsa yedeğin şifresiz olduğunu söyler', (
      t,
    ) async {
      final d = await ayarlar(t);
      await t.runAsync(
        () => d.kilitle(Secim(sayfalar: {d.sayfalar.single.id}), true),
      );
      await t.pumpAndSettle();
      await t.tap(dugme(RegExp('^Şimdi yedekle')));
      await t.pumpAndSettle();
      expect(find.textContaining('şifresi yoktur'), findsOneWidget);
      await t.tap(find.text('Yedekle'));
      await t.bekle();
      expect(find.textContaining('Belgeler › $uygulamaAdi'), findsOneWidget);
    });

    testWidgets('yer yoksa söyler', (t) async {
      await ayarlar(t);
      kapi.hata = PlatformException(code: 'yer');
      await t.tap(dugme(RegExp('^Şimdi yedekle')));
      await t.bekle();
      expect(find.textContaining('boş yer yok'), findsOneWidget);
    });

    testWidgets('otomatik yedek kapanır', (t) async {
      final d = await ayarlar(t);
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is Anahtar && w.etiket == 'Otomatik yedek',
        ),
      );
      await t.bekle();
      expect(kapi.otomatikAcik, isFalse);
      expect(d.ayar('yedek_otomatik'), '0');
    });

    testWidgets('otomatik yedekten geri yükler', (t) async {
      final y = (await t.runAsync(yedekYap))!;
      kapi
        ..bilgi = (veri: veriSurumu, sayfa: 3, zaman: DateTime(2026, 12, 23))
        ..yedekler = [
          (yol: y.path, zaman: DateTime(2026, 12, 23), boyut: 5000),
        ];
      await ayarlar(t);
      await t.tap(dugme('Yedekten geri yükle'));
      await t.pumpAndSettle();
      await t.bekle();
      await t.tap(find.textContaining('00:00'));
      await t.gorun(find.text('Bu yedeğe dönülsün mü?'));
      await t.pumpAndSettle();
      expect(find.textContaining('3 sayfa var'), findsOneWidget);
      await t.tap(find.text('Geri yükle'));
      await t.gorun(find.text('Yedekteki 2'));
      expect(kapi.icerideSayisi, 1, reason: 'Önceki hal saklanır');
      expect(mesajAnahtari.currentState, isNotNull);
      expect(find.text('Şimdiki'), findsNothing);
      await t.pumpAndSettle();
      expect(find.textContaining('Geri yüklendi'), findsOneWidget);
    });

    testWidgets('bozuk dosyada söyler, notlar durur', (t) async {
      kapi
        ..hata = PlatformException(code: 'bozuk')
        ..yedekler = [(yol: '/yok', zaman: DateTime(2026, 12, 23), boyut: 10)];
      final d = await ayarlar(t);
      await t.tap(dugme('Yedekten geri yükle'));
      await t.pumpAndSettle();
      await t.bekle();
      await t.tap(find.textContaining('00:00'));
      await t.bekle();
      await t.bekle();
      expect(find.textContaining('bozuk'), findsOneWidget);
      expect(d.sayfalar.single.baslik, 'Şimdiki');
    });
  });
}
