import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/cizim_paylas.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/pdf/pdf_ekle.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/resim/resim_icerigi.dart';
import 'package:noteclub/resim/resim_sayfasi.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/tara/kenar_bul.dart';
import 'package:noteclub/tara/kose_duzelt.dart';
import 'package:noteclub/tara/perspektif.dart';
import 'package:noteclub/veri/modeller.dart';

import 'sahte.dart';
import 'tarama_test.dart' show sahne;
import 'yardimci.dart';

/// Galeri yerine denemenin verdiği dosyaları döndürür.
class SahteGaleri extends ImagePickerPlatform {
  List<File> dosyalar = [];
  PlatformException? hata;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    if (hata != null) throw hata!;
    return [for (final f in dosyalar) XFile(f.path)];
  }
}

Future<Uint8List> png(ui.Color r, [int en = 60, int boy = 40]) async {
  final k = ui.PictureRecorder();
  ui.Canvas(k).drawColor(r, ui.BlendMode.src);
  final i = await k.endRecording().toImage(en, boy);
  return (await i.toByteData(
    format: ui.ImageByteFormat.png,
  ))!.buffer.asUint8List();
}

void main() {
  late SahteCihaz c;
  late SahtePdf p;
  late SahteKamera k;
  late SahteGaleri g;

  setUp(() {
    Cihaz.ornek = c = SahteCihaz();
    PdfMotoru.ornek = p = SahtePdf();
    Kamera.ornek = k = SahteKamera();
    ImagePickerPlatform.instance = g = SahteGaleri();
    KoseDuzelt.hal = TaramaHali.belge;
    final gecici = geciciKlasor();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => gecici.path,
        );
  });

  File dosya(Directory k, String ad, [List<int>? v]) =>
      File('${k.path}/$ad')..writeAsBytesSync(v ?? List.filled(500, 7));

  Future<void> ekle(WidgetTester t, String tur) async {
    await t.tap(dugme('Ekle'));
    await t.pumpAndSettle();
    await t.tap(dugme(tur));
    await t.pumpAndSettle();
    await t.tap(dugme('Buraya ekle'));
    await t.pump();
  }

  Future<void> ac(WidgetTester t, String id) async {
    sayfaAc(Kabuk.anahtar.currentContext!, id).ignore();
    await t.bekle();
    await t.bekle();
  }

  group('PDF', () {
    test('sayfalar aynı ende durur, özgün dosya değişmez', () async {
      final d = await depoAc();
      p.sayfalar = const [
        ui.Size(595, 842),
        ui.Size(842, 595),
        ui.Size(10, 90000),
      ];
      final f = dosya(geciciKlasor(), 'föy.pdf');
      final s = await pdfSayfasiYap(d, f, baslik: 'Föy');
      expect(s.ek, {'sayfa': 3});
      final x = (await d.cizimOku(s.id))!;
      final b = CizimBelgesi.oku(x.yapi, x.kagitlar, yoksa: const Kagit());
      expect(b.sayfalar.map((s) => s.boyut.width).toSet(), {a4.width});
      expect(b.sayfalar[1].boyut.height, closeTo(a4.width * 595 / 842, .1));
      expect(b.sayfalar[2].boyut.height, a4.width * 20);
      final ad = b.sayfalar.first.arka!.dosya;
      expect(d.dosyalar.dosya(ad).lengthSync(), 500);
      // Üstüne yazılmasa da sondaki PDF sayfaları paylaşılır.
      expect(paylasilacaklar(b).length, 3);
      Future<void> temizle() async {
        await d.ayarYaz('temizlik', '');
        await d.dosyalariTemizle();
      }

      d.dosyalar
          .dosya(ad)
          .setLastModifiedSync(
            DateTime.now().subtract(const Duration(days: 3)),
          );
      await temizle();
      expect(d.dosyalar.dosya(ad).existsSync(), isTrue);
      // Kopya aynı dosyayı gösterir; özgünü kalıcı silinince dosya durur.
      final kop = (await d.kopyala(Secim(sayfalar: {s.id}))).sayfalar.single;
      await d.sayfaYokEt(s.id);
      await temizle();
      expect(d.dosyalar.dosya(ad).existsSync(), isTrue);
      await d.sayfaYokEt(kop);
      await temizle();
      expect(d.dosyalar.dosya(ad).existsSync(), isFalse);
    });

    testWidgets('parolalı ve bozuk dosya söylenir, iz bırakmaz', (t) async {
      final d = (await t.runAsync(depoAc))!, y = geciciKlasor();
      await t.uygulamayiAc(d);
      for (final (h, yazi) in [
        (const PdfHatasi(sifreli: true), 'Bu PDF parolalı, açılamadı'),
        (const PdfHatasi(), 'Bu dosya açılamadı, bozuk olabilir'),
      ]) {
        p.hata = h;
        c.secilecek = [(dosya: dosya(y, 'a.pdf'), ad: 'a')];
        await ekle(t, 'PDF');
        await t.gorun(find.text(yazi));
        await t.pump(const Duration(seconds: 3));
        await t.pumpAndSettle();
      }
      expect(d.sayfalar, isEmpty);
      expect(d.dosyalar.kok.listSync(), isEmpty);
      c.secilecek = [];
      await ekle(t, 'PDF');
      await t.bekle();
      expect(find.text('Bugün'), findsWidgets);
    });

    testWidgets('açılır, üstüne çizilir, sayfa eklenir', (t) async {
      final d = (await t.runAsync(depoAc))!;
      p.sayfalar = const [ui.Size(595, 842), ui.Size(595, 842)];
      c.secilecek = [(dosya: dosya(geciciKlasor(), 'a.pdf'), ad: 'Föy')];
      await t.uygulamayiAc(d);
      await ekle(t, 'PDF');
      await t.gorun(find.byType(CizimAlani));
      await t.bekle();
      await t.bekle();
      expect(find.text('Föy'), findsWidgets);
      expect(find.textContaining('PDF · Kişisel'), findsOneWidget);
      expect(p.cizilen, isNotEmpty);
      final a = t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
      int cizgi() => a.belge.sayfalar.fold(0, (n, s) => n + s.ogeler.length);
      // Okuma halinde parmak çizmez.
      await t.drag(find.byType(CizimAlani), const Offset(60, 40));
      await t.pumpAndSettle();
      expect(cizgi(), 0);
      await t.aracSec('Kalem');
      await t.drag(find.byType(CizimAlani), const Offset(60, 40));
      await t.pump(const Duration(seconds: 1));
      await t.bekle();
      expect(cizgi(), 1);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      expect(find.text('Kâğıt'), findsNothing);
      await t.tap(find.text('Paylaş'));
      await t.pumpAndSettle();
      expect(find.text('Özgün PDF'), findsOneWidget);
      expect(find.text('Çizimlerle birlikte PDF'), findsOneWidget);
      Navigator.of(t.element(find.text('Özgün PDF'))).pop();
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sayfa'));
      await t.pump(const Duration(seconds: 1));
      await t.bekle();
      expect(d.sayfalar.single.ek['sayfa'], 3);
      await t.tap(dugme('Geri'));
      await t.bekle();
      expect(d.sayfalar.single.tur, SayfaTuru.pdf);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });

    test('çizimlerle paylaşılan PDF bütün sayfaları içerir', () async {
      final d = await depoAc();
      p.sayfalar = List.filled(3, const ui.Size(300, 300));
      final s = await pdfSayfasiYap(
        d,
        dosya(geciciKlasor(), 'a.pdf'),
        baslik: 'A',
      );
      final x = (await d.cizimOku(s.id))!;
      final b = CizimBelgesi.oku(x.yapi, x.kagitlar, yoksa: const Kagit());
      final r = ResimBellegi(d.dosyalar);
      final v = await cizimPdf(b, r, baslik: 'A');
      r.dispose();
      expect(String.fromCharCodes(v.take(5)), '%PDF-');
      expect(p.cizilen.map((c) => c.$1).toSet(), {0, 1, 2});
    });
  });

  group('resim', () {
    test('içerik aynen okunur, sıralanır', () {
      GaleriResmi r(String id) =>
          GaleriResmi(id: id, dosya: '$id.png', en: 4, boy: 3);
      var i = const ResimIcerigi().ekle([r('a'), r('b'), r('c')]);
      i = i.aciklamaYaz('b', 'tahta').tasi('c', 0);
      final y = ResimIcerigi.oku(i.yaz);
      expect(y.resimler.map((r) => r.id), ['c', 'a', 'b']);
      expect(y.ozet, 'tahta');
      expect(y.sil('a').ekle([r('a')], sira: 1).yaz, i.yaz);
      for (final b in ['', '{', '{"resimler":[{}]}']) {
        expect(ResimIcerigi.oku(b).resimler, isEmpty);
      }
    });

    testWidgets('birden çok resim tek sayfaya gider', (t) async {
      final d = (await t.runAsync(depoAc))!, y = geciciKlasor();
      final a = (await t.runAsync(() => png(const Color(0xFF00AA00))))!;
      g.dosyalar = [
        dosya(y, 'a.png', a),
        dosya(y, 'bozuk.png'),
        dosya(y, 'b.png', a),
      ];
      await t.uygulamayiAc(d);
      await ekle(t, 'Resim');
      await t.gorun(find.byType(ResimSayfasi));
      await t.bekle();
      expect(d.sayfalar.single.ek['adet'], 2);
      expect(d.dosyalar.kok.listSync().length, 2);
      await t.longPress(dugme('Resim 2'));
      await t.pumpAndSettle();
      await t.tap(find.textContaining('çıklama').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'Kurduğumuz devre');
      await t.pump();
      await t.tap(find.text('Kaydet'));
      await t.bekle();
      expect(find.text('Kurduğumuz devre'), findsOneWidget);
      expect(d.sayfalar.single.ozet, 'Kurduğumuz devre');
      await t.longPress(dugme('Resim 1'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sil'));
      await t.silmeyiOnayla();
      await t.bekle();
      expect(d.sayfalar.single.ek['adet'], 1);
      await t.tap(find.text('Geri al'));
      await t.bekle();
      expect(d.sayfalar.single.ek['adet'], 2);
      expect(dugme('Resim, Kurduğumuz devre'), findsOneWidget);
      await t.pump(const Duration(seconds: 8));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });

    testWidgets('dosyası kaybolan resim sayfayı bozmaz', (t) async {
      final d = (await t.runAsync(depoAc))!;
      final s = (await t.runAsync(
        () => d.resimSayfasiEkle(
          const ResimIcerigi([
            GaleriResmi(id: 'a', dosya: 'yok.png', en: 40, boy: 30),
          ]),
          baslik: 'X',
        ),
      ))!;
      await t.uygulamayiAc(d);
      await ac(t, s.id);
      expect(dugme('Resim 1'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('tarama ekranı', () {
    final kagit = [
      const Offset(130, 90),
      const Offset(540, 150),
      const Offset(470, 720),
      const Offset(70, 650),
    ];
    Future<Uint8List> foto() async {
      final r = await sahne(kagit);
      return (await r.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
    }

    testWidgets('çeker, düzeltir, PDF sayfası yapar', (t) async {
      final d = (await t.runAsync(depoAc))!;
      k.foto = (await t.runAsync(foto))!;
      final gri = (await t.runAsync(() async => griYap(await sahne(kagit))))!;
      await t.uygulamayiAc(d);
      await ekle(t, 'Tara');
      await t.gorun(dugme('Çek'));
      await t.gorun(find.text('Belgeyi ekrana sığdır'));
      for (var i = 0; i < 3; i++) {
        await t.runAsync(() => k.kare(gri));
        await t.pump();
      }
      expect(find.text('Belge bulundu'), findsOneWidget);
      // Kâğıt birkaç kare görünmezse yazı geri döner.
      final bos = GriResim(120, 160, Uint8List(120 * 160));
      for (var i = 0; i < 5; i++) {
        await t.runAsync(() => k.kare(bos));
        await t.pump();
      }
      expect(find.text('Belge bulundu'), findsNothing);

      for (var i = 0; i < 2; i++) {
        await t.tap(dugme('Çek'));
        await t.gorun(dugme('Kullan'));
        await t.gorun(find.byType(RawImage));
        await t.pumpAndSettle();
        await t.tap(dugme('Kullan'));
        await t.gorun(dugme('Bitti, ${i + 1} sayfa'));
        await t.ilerle(4);
        await t.pumpAndSettle();
      }
      await t.tap(dugme('Son sayfayı çıkar'));
      await t.pumpAndSettle();
      expect(dugme('Bitti, 1 sayfa'), findsOneWidget);
      await t.tap(find.text('Geri al'));
      await t.pumpAndSettle();
      p.sayfalar = const [ui.Size(595, 842), ui.Size(595, 842)];
      await t.tap(dugme('Bitti, 2 sayfa'));
      await t.gorun(find.byType(CizimAlani));
      await t.bekle();
      final s = d.sayfalar.single;
      expect((s.tur, s.ek['sayfa']), (SayfaTuru.pdf, 2));
      expect(s.baslik, startsWith('Tarama, '));
      final f = d.dosyalar.kok.listSync().single as File;
      expect(f.path, endsWith('.pdf'));
      expect(k.acik, isFalse);
      await t.pump(const Duration(seconds: 8));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });

    testWidgets('izin yok, kamera yok, vazgeçme', (t) async {
      final d = (await t.runAsync(depoAc))!;
      k.foto = (await t.runAsync(foto))!;
      c.izinler[Izin.kamera] = IzinDurumu.kapali;
      await t.uygulamayiAc(d);
      await ekle(t, 'Tara');
      await t.gorun(find.text('Taramak için kamera izni gerekiyor'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarları aç'));
      expect(c.ayar, 1);
      await t.tap(dugme('Kapat'));
      await t.bekle();
      c.izinler[Izin.kamera] = IzinDurumu.var_;
      k.yok = true;
      await ekle(t, 'Tara');
      await t.gorun(find.text('Kamera açılamadı'));
      await t.pumpAndSettle();
      k.yok = false;
      await t.tap(dugme('Yeniden dene'));
      await t.gorun(find.text('Belgeyi ekrana sığdır'));
      // Kamera çekemezse söyler, ekran açık kalır.
      k.cekilemez = true;
      await t.tap(dugme('Çek'));
      await t.gorun(find.text('Fotoğraf çekilemedi, yeniden dene'));
      k.cekilemez = false;
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      // Çekim takılırsa ekran kilitlenmez; kamera hızlı kipte yeniden açılır.
      k.takilir = true;
      await t.tap(dugme('Çek'));
      await t.pump(const Duration(seconds: 5));
      expect(k.hizli, isFalse);
      await t.pump(const Duration(seconds: 8));
      await t.gorun(find.text('Fotoğraf çekilemedi, yeniden dene'));
      expect(k.hizli, isTrue);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      g.dosyalar = [dosya(geciciKlasor(), 'g.png', k.foto)];
      await t.tap(dugme('Galeriden al').first);
      await t.gorun(find.byType(RawImage));
      await t.pumpAndSettle();
      await t.tap(dugme('Kullan'));
      await t.gorun(dugme('Bitti, 1 sayfa'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kapat'));
      await t.pumpAndSettle();
      expect(find.text('Tarama silinsin mi?'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(dugme('Bitti, 1 sayfa'), findsOneWidget);
      await t.tap(dugme('Kapat'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sil'));
      await t.bekle();
      expect(d.sayfalar, isEmpty);
      expect(k.acik, isFalse);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });

    testWidgets('bozuk fotoğraf söylenir, köşe sürüklenir', (t) async {
      final d = (await t.runAsync(depoAc))!;
      k.foto = Uint8List.fromList(List.filled(300, 9));
      await t.uygulamayiAc(d);
      await ekle(t, 'Tara');
      await t.gorun(find.text('Belgeyi ekrana sığdır'));
      await t.tap(dugme('Çek'));
      await t.gorun(find.text('Fotoğraf açılamadı'));
      await t.pumpAndSettle();
      await t.tap(dugme('Vazgeç'));
      // Önceki fotoğraf silinene kadar düğme kapalıdır; yavaş makinede uzun sürer.
      await t.gorun(
        find.byWidgetPredicate(
          (w) => w is Dokun && w.etiket == 'Çek' && w.onTap != null,
        ),
      );
      await t.pumpAndSettle();
      k.foto = (await t.runAsync(foto))!;
      await t.tap(dugme('Çek'));
      await t.gorun(find.byType(RawImage));
      await t.pumpAndSettle();
      final o = t.getRect(find.byType(RawImage));
      final g = await t.startGesture(
        o.topLeft + Offset(o.width * 130 / 600, o.height * 90 / 800),
      );
      await g.moveBy(const Offset(-20, -10));
      await g.moveBy(const Offset(-10, -5));
      await t.pump();
      await g.up();
      await t.pumpAndSettle();
      await t.tap(find.text('Siyah beyaz'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kullan'));
      await t.gorun(dugme('Bitti, 1 sayfa'));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });
  });
}
