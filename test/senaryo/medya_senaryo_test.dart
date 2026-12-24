import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/pdf/pdf_ekle.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/resim/resim_icerigi.dart';
import 'package:noteclub/resim/resim_sayfasi.dart';
import 'package:noteclub/ses/kayit_denetimi.dart';
import 'package:noteclub/ses/ses_icerigi.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/veri/modeller.dart';

import '../pdf_resim_test.dart' show SahteGaleri, png;
import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  late SahteSes s;
  late SahteCihaz c;
  late SahtePdf p;
  late SahteGaleri g;
  late Depo d;

  setUp(() {
    SesMotoru.ornek = s = SahteSes();
    Cihaz.ornek = c = SahteCihaz();
    PdfMotoru.ornek = p = SahtePdf();
    Kamera.ornek = SahteKamera();
    KayitDenetimi.ornek = KayitDenetimi(s);
    ImagePickerPlatform.instance = g = SahteGaleri();
    final gecici = geciciKlasor();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => gecici.path,
        );
  });

  File dosya(Directory k, String ad, [List<int>? v]) =>
      File('${k.path}/$ad')..writeAsBytesSync(v ?? List.filled(500, 7));

  Future<void> ac(WidgetTester t) async {
    d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
  }

  Future<void> ekle(WidgetTester t, String tur) async {
    await t.tap(dugme('Ekle'));
    await t.pumpAndSettle();
    await t.tap(dugme(tur));
    await t.pumpAndSettle();
    await t.tap(dugme('Kişisel kitaplığı'));
    await t.bekle();
  }

  Future<void> bitir(WidgetTester t) async {
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
    await t.bekle();
  }

  group('ses', () {
    senaryo(
      'M01',
      '3 saatlik kayda 400 not ve 200 işaret konur',
      'Hepsi zaman sırasıyla kaydolur ve okunur',
      () async {
        d = await depoAc();
        final x = await d.sesSayfasiEkle(
          const SesIcerigi(dosya: 'a.m4a', sure: Duration(hours: 3)),
          baslik: 'Ders',
        );
        final r = math.Random(1);
        await d.sesDegistir(x.id, (i) {
          for (var k = 0; k < 400; k++) {
            i = i.notEkle(
              SesNotu.yeni(Duration(seconds: r.nextInt(10800)), '$k'),
            );
          }
          for (var k = 0; k < 200; k++) {
            i = i.isaretle(Duration(seconds: k * 50));
          }
          return i;
        });
        final y = await d.sesOku(x.id);
        final an = [for (final n in y.notlar) n.an];
        expect(an, [...an]..sort());
        expect(an, hasLength(400));
        expect(y.isaretler, hasLength(200));
        await d.kapat();
      },
    );

    senaryo(
      'M02',
      'Üç ayrı kayıt yarım kalmışken telefon kapanır, uygulama açılır',
      'Üçü de dinlenir hale gelir, notları yanlarındadır',
      () async {
        d = await depoAc();
        await d.dosyalar.kok.create(recursive: true);
        for (var i = 0; i < 3; i++) {
          d.dosyalar.dosya('$i.ham').writeAsBytesSync(List.filled(4000, 1));
          await d.sesSayfasiEkle(
            SesIcerigi(
              ham: '$i.ham',
            ).notEkle(SesNotu.yeni(const Duration(seconds: 3), 'not $i')),
            baslik: 'Kayıt $i',
          );
        }
        await KayitDenetimi.ornek.kurtar(d);
        for (final x in d.sayfalar) {
          final i = await d.sesOku(x.id);
          expect(d.dosyalar.dosya(i.dosya!).existsSync(), isTrue);
          expect('Kayıt ${i.notlar.single.metin.substring(4)}', x.baslik);
        }
        await d.kapat();
      },
    );

    senaryo(
      'M03',
      'Yarım kalan kaydın sayfası çöpteyken uygulama açılır, sayfa geri alınır',
      'Ses sayfada durur, ikinci bir "Kurtarılan kayıt" oluşmaz',
      () async {
        d = await depoAc();
        await d.dosyalar.kok.create(recursive: true);
        d.dosyalar.dosya('a.ham').writeAsBytesSync(List.filled(4000, 1));
        final x = await d.sesSayfasiEkle(
          const SesIcerigi(ham: 'a.ham'),
          baslik: 'Ders',
        );
        await d.sil(Secim(sayfalar: {x.id}));
        await KayitDenetimi.ornek.kurtar(d);
        await d.geriGetir(Secim(sayfalar: {x.id}));
        expect(d.sayfalar.single.baslik, 'Ders');
        expect((await d.sesOku(x.id)).dosya, isNotNull);
        await d.kapat();
      },
    );

    ekranda(
      'M04',
      'Ses kaydı sürerken not sayfası açılıp yazı yazılır, kayda dönülür',
      'Kayıt hiç durmaz, ikisi de kaydolur',
      (t) async {
        await ac(t);
        await ekle(t, 'Ses');
        await t.tap(dugme('Kayda başla'));
        await t.ilerle(10);
        await t.tap(dugme('Geri'));
        await t.ilerle(8);
        await t.tap(dugme('Ekle'));
        await t.ilerle(8);
        await t.tap(dugme('Not'));
        await t.ilerle(8);
        await t.tap(dugme('Kişisel kitaplığı'));
        await t.ilerle(10);
        await t.enterText(find.byType(TextField).first, 'Ders notu');
        await t.ilerle(20);
        expect(s.durum, 'kayit');
        await t.tap(dugme('Geri'));
        await t.ilerle(8);
        s.kayitSure = const Duration(seconds: 40);
        await t.tap(dugme(RegExp('Ses kaydı sürüyor')));
        await t.ilerle(8);
        await t.tap(dugme('Kaydı bitir'));
        await t.ilerle();
        await t.bekle();
        expect(d.sayfalar, hasLength(2));
        expect(d.sayfalar.map((x) => x.baslik), contains('Ders notu'));
        await bitir(t);
      },
    );

    ekranda(
      'M05',
      'Kayıt sürerken ikinci bir ses kaydı başlatılmak istenir',
      'İki kayıt birden olmaz, ilk kayıt bozulmaz',
      (t) async {
        await ac(t);
        await ekle(t, 'Ses');
        await t.tap(dugme('Kayda başla'));
        await t.ilerle(10);
        await t.tap(dugme('Geri'));
        await t.ilerle(8);
        await t.tap(dugme('Ekle'));
        await t.ilerle(8);
        await t.tap(dugme('Ses'));
        await t.ilerle(8);
        final yer = dugme('Kişisel kitaplığı').hitTestable();
        if (yer.evaluate().isNotEmpty) await t.tap(yer);
        await t.ilerle(8);
        final b = dugme('Kayda başla').hitTestable();
        if (b.evaluate().isNotEmpty) await t.tap(b);
        await t.ilerle(8);
        expect(s.durum, 'kayit');
        expect(d.sayfalar, hasLength(1));
        while (dugme(
          RegExp('Ses kaydı sürüyor'),
        ).hitTestable().evaluate().isEmpty) {
          await t.binding.handlePopRoute();
          await t.ilerle(8);
        }
        await t.tap(dugme(RegExp('Ses kaydı sürüyor')).hitTestable());
        await t.ilerle(8);
        await t.tap(dugme('Kaydı bitir'));
        await t.ilerle();
        await t.bekle();
        await bitir(t);
      },
    );
  });

  group('resim', () {
    senaryo(
      'M06',
      '100 resimlik sayfada resimler karışık taşınır, açıklanır, silinir',
      'Hiçbir resim iki kez görünmez, sıra bozulmaz',
      () async {
        final r = math.Random(3);
        var i = ResimIcerigi([
          for (var k = 0; k < 100; k++)
            GaleriResmi(id: '$k', dosya: '$k.jpg', en: 4, boy: 3),
        ]);
        var kalan = 100;
        for (var k = 0; k < 300; k++) {
          final id = i.resimler[r.nextInt(i.resimler.length)].id;
          switch (r.nextInt(5)) {
            case 0 when kalan > 1:
              i = i.sil(id);
              kalan--;
            case 1:
              i = i.aciklamaYaz(id, 'a$k');
            default:
              i = i.tasi(id, r.nextInt(kalan));
          }
          expect(i.resimler.map((x) => x.id).toSet(), hasLength(kalan));
          expect(ResimIcerigi.oku(i.yaz).yaz, i.yaz);
        }
      },
    );

    ekranda(
      'M07',
      'Galeriden 12 resim birden seçilir, geri çıkılıp girilir',
      'Tek sayfa olur, 12si de görünür, dosyaları uygulamanın içine kopyalanır',
      (t) async {
        final y = geciciKlasor();
        final b = (await t.runAsync(() => png(const Color(0xFF2255AA))))!;
        g.dosyalar = [for (var i = 0; i < 12; i++) dosya(y, '$i.png', b)];
        await ac(t);
        await ekle(t, 'Resim');
        await t.gorun(find.byType(ResimSayfasi), 400);
        await t.bekle(200);
        expect(d.sayfalar.single.ek['adet'], 12);
        y.deleteSync(recursive: true);
        expect(d.dosyalar.kok.listSync(), hasLength(12));
        await bitir(t);
      },
    );

    ekranda(
      'M08',
      'Galeri açılır, hiçbir resim seçilmeden geri dönülür',
      'Boş sayfa oluşmaz, hata yazısı çıkmaz',
      (t) async {
        g.dosyalar = [];
        await ac(t);
        await ekle(t, 'Resim');
        await t.bekle();
        expect(d.sayfalar, isEmpty);
        expect(find.byType(SnackBar), findsNothing);
        await bitir(t);
      },
    );

    ekranda(
      'M09',
      'Galeri izni tamamen kapatılmışken Resim seçilir',
      'Ne yapılacağı söylenir, uygulama donmaz',
      (t) async {
        g.hata = PlatformException(code: 'photo_access_denied');
        await ac(t);
        await ekle(t, 'Resim');
        await t.bekle();
        expect(find.byType(SnackBar), findsOneWidget);
        expect(d.sayfalar, isEmpty);
        await t.pump(const Duration(seconds: 8));
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await bitir(t);
      },
    );
  });

  group('PDF', () {
    senaryo(
      'M10',
      '600 sayfalık ders kitabı PDF olarak eklenir',
      'Bir saniyeden kısa sürede açılacak hale gelir, sayfalar tamdır',
      () async {
        d = await depoAc();
        p.sayfalar = List.filled(600, const ui.Size(595, 842));
        final z = Stopwatch()..start();
        final x = await pdfSayfasiYap(
          d,
          dosya(geciciKlasor(), 'kitap.pdf'),
          baslik: 'Kitap',
        );
        expect(z.elapsedMilliseconds, lessThan(1000));
        expect(x.ek['sayfa'], 600);
        await d.kapat();
      },
    );

    senaryo(
      'M11',
      'Aynı PDF iki kez eklenir, biri kalıcı silinir',
      'Öteki açılmaya devam eder',
      () async {
        d = await depoAc();
        final k0 = geciciKlasor();
        final a = await pdfSayfasiYap(d, dosya(k0, 'föy.pdf'), baslik: 'A');
        final b = await pdfSayfasiYap(d, dosya(k0, 'föy.pdf'), baslik: 'B');
        await d.sayfaYokEt(a.id);
        await d.ayarYaz('temizlik', '');
        await d.dosyalariTemizle();
        final k = await d.cizimOku(b.id);
        final ad = RegExp(r'"p":\["([^"]+)"').firstMatch(k!.yapi)![1]!;
        expect(d.dosyalar.dosya(ad).existsSync(), isTrue);
        await d.kapat();
      },
    );

    ekranda(
      'M12',
      'PDF açılıp üstüne çizilir, bütün çizilenler geri alınır',
      'PDF sayfası durur, listeden kaybolmaz',
      (t) async {
        c.secilecek = [(dosya: dosya(geciciKlasor(), 'a.pdf'), ad: 'Föy')];
        await ac(t);
        await ekle(t, 'PDF');
        await t.gorun(find.byType(CizimAlani));
        final q = await t.startGesture(const Offset(100, 250));
        await q.moveTo(const Offset(250, 300));
        await t.pump();
        await q.up();
        await t.pump();
        await t.tap(dugme('Geri al'));
        await t.pump(const Duration(seconds: 1));
        await t.bekle();
        await t.tap(dugme('Geri'));
        await t.bekle();
        await t.bekle();
        expect(d.sayfalar.single.baslik, 'Föy');
        await bitir(t);
      },
    );
  });
}
