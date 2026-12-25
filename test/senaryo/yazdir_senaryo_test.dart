import 'dart:io';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/cizim_paylas.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/ogeler.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/bilgi_kutusu.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/ortak/yazdir.dart';
import 'package:noteclub/veri/dosyalar.dart';
import 'package:pdf/pdf.dart';

import '../yardimci.dart';
import 'senaryo.dart';

const kanal = MethodChannel('noteclub/yazdir');

/// Telefonun yazdırma ekranının yerine geçer.
class SahteYazici {
  SahteYazici(this.t, {this.var_ = true, this.bozuk = false}) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(kanal, (c) async {
      switch (c.method) {
        case 'var':
          return var_;
        case 'ac':
          if (bozuk) throw PlatformException(code: 'acilamadi');
          acilan.add(c.arguments as Map<Object?, Object?>);
          return true;
      }
      return null;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        kanal,
        null,
      ),
    );
  }
  final WidgetTester t;
  final bool var_, bozuk;
  final acilan = <Map<Object?, Object?>>[];

  Uint8List get dosya => File(acilan.last['yol']! as String).readAsBytesSync();

  /// Yazdırma ekranında kâğıt değiştirilir; uygulamanın verdiği dosya döner.
  Future<Uint8List> kagit(double en, double boy) async {
    final c = await t.runAsync(() async {
      ByteData? s;
      await t.binding.defaultBinaryMessenger.handlePlatformMessage(
        kanal.name,
        kanal.codec.encodeMethodCall(
          MethodCall('kagit', {'en': en, 'boy': boy}),
        ),
        (d) => s = d,
      );
      return kanal.codec.decodeEnvelope(s!) as String;
    });
    return File(c!).readAsBytesSync();
  }
}

String _metin(List<int> b) => String.fromCharCodes(b);

/// PDF'teki sayfaların boyları.
List<(int, int)> sayfalari(List<int> b) => [
  for (final m in RegExp(
    r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]',
  ).allMatches(_metin(b)))
    (double.parse(m[1]!).round(), double.parse(m[2]!).round()),
];

Document belge(List<Node> l) => Document.blank()..insert([0], l);

Future<Depo> _ac(WidgetTester t, {String ulke = 'TR'}) async {
  final k = geciciKlasor();
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (c) async => k.path,
  );
  t.platformDispatcher.localeTestValue = Locale('tr', ulke);
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  final d = (await t.runAsync(depoAc))!;
  await t.uygulamayiAc(d);
  return d;
}

/// PDF arkada hazırlanırken bekler.
Future<void> _olana(WidgetTester t, bool Function() oldu) async {
  for (var i = 0; i < 200 && !oldu(); i++) {
    await t.bekle(50);
  }
  await t.bekle();
}

Future<void> _bitir(WidgetTester t, Depo d) async {
  await t.pump(const Duration(seconds: 6));
  await t.bekle();
  await t.pumpWidget(const SizedBox());
  await t.bekle();
  await t.runAsync(d.kapat);
}

Future<void> _menudenYazdir(WidgetTester t) async {
  await t.tap(dugme('Menü'));
  await t.pumpAndSettle();
  await t.tap(dugme('Yazdır'));
  await t.pumpAndSettle();
}

Cizgi _cizgi([int renk = 7]) => Cizgi(
  tur: CizgiTuru.tukenmez,
  renk: renk,
  kalinlik: 3,
  noktalar: Float32List.fromList([100, 100, .5, 300, 300, .5]),
);

void main() {
  setUpAll(yaziTipleriniYukle);
  tearDown(() => Dil.simdi = Dil.tr);

  ekranda(
    'YZ01',
    'Yazılı bir notun ⋯ menüsünden Yazdır’a basılır',
    'Yazdırma ekranı notun adıyla açılır, A4 bir PDF hazırdır',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      await t.yeniNot();
      await t.basligaYaz('Ders: Fizik/1');
      await t.imlec([0]);
      await t.editor.insertTextAtCurrentSelection('Hız ve ivme');
      await t.bekle(200);
      await _menudenYazdir(t);
      await _olana(t, () => y.acilan.isNotEmpty);
      expect(y.acilan, hasLength(1));
      expect(y.acilan.single['ad'], 'Ders Fizik 1');
      expect(sayfalari(y.dosya), [(595, 842)]);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ02',
    'Yazdırma ekranında kâğıt mektup boyu, sonra yatay A4, sonra yine A4 '
        'yapılır',
    'Her seferinde o kâğıda göre yeni dizilmiş PDF verilir; aynı kâğıt '
        'yeniden üretilmez',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      await t.yeniNot();
      await t.imlec([0]);
      await t.editor.insertTextAtCurrentSelection('uzun yazı ' * 700);
      await t.bekle(200);
      await _menudenYazdir(t);
      await _olana(t, () => y.acilan.isNotEmpty);
      final a4 = sayfalari(y.dosya);
      expect(a4.toSet(), {(595, 842)});
      final mektup = sayfalari(await y.kagit(612, 792));
      expect(mektup.toSet(), {(612, 792)});
      final yatay = sayfalari(await y.kagit(841.89, 595.28));
      expect(yatay.toSet(), {(842, 595)});
      final yine = await y.kagit(595.28, 841.89);
      expect(sayfalari(yine), a4);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ03',
    'Hiç yazılmamış, adsız bir not yazdırılmak istenir',
    '"Yazdırılacak bir şey yok" denir, ekran açılmaz',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      await t.yeniNot();
      await _menudenYazdir(t);
      await t.bekle(200);
      expect(find.text('Yazdırılacak bir şey yok'), findsOneWidget);
      expect(y.acilan, isEmpty);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ04',
    'Yazdırma hizmeti olmayan telefonda Yazdır’a basılır',
    'Bunu söyler ve PDF olarak paylaşmayı önerir',
    (t) async {
      final y = SahteYazici(t, var_: false);
      final d = await _ac(t);
      await t.yeniNot();
      await t.basligaYaz('Deneme');
      await t.bekle(200);
      await _menudenYazdir(t);
      await t.bekle(200);
      expect(find.text('Telefonunda yazdırma hizmeti yok'), findsOneWidget);
      expect(find.text('PDF olarak paylaş'), findsOneWidget);
      expect(y.acilan, isEmpty);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ05',
    'Android yazdırma ekranını açarken hata verir',
    'Uygulama kapanmaz, "Yazdırma ekranı açılamadı" der, not yerindedir',
    (t) async {
      SahteYazici(t, bozuk: true);
      final d = await _ac(t);
      await t.yeniNot();
      await t.basligaYaz('Deneme');
      await t.bekle(200);
      await _menudenYazdir(t);
      final hata = find.text('Yazdırma ekranı açılamadı');
      await _olana(t, () => hata.evaluate().isNotEmpty);
      expect(hata, findsOneWidget);
      expect(find.text('Deneme'), findsWidgets);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ06',
    'Çok uzun paragraf, madde, alıntı, bilgi kutusu ve tablo hücresi olan not '
        'yazdırılır (A4, mektup, yatay A5 ve küçük A6 kâğıt)',
    'Hiçbiri sayfaya sığmadığı için hata vermez, hepsi sayfalara bölünür',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      final uzun = Delta()..insert('çok uzun bir söz, ğüşıöç ' * 260);
      final tablo = TableNode.fromList([
        ['Konu', 'kısa'],
        ['uzun hücre ' * 500, 'yan'],
      ]).node;
      final b = belge([
        paragraphNode(delta: uzun),
        paragraphNode(delta: Delta()..insert('emoji 😀 arada ' * 300)),
        paragraphNode(delta: Delta()..insert('kısa satır\n' * 200)),
        bulletedListNode(delta: uzun),
        todoListNode(checked: false, delta: uzun),
        quoteNode(delta: uzun),
        bilgiKutusuDugumu(yazi: uzun),
        acKapaDugumu(yazi: Delta()..insert('aç'))
          ..insert(bulletedListNode(delta: uzun)),
        tablo,
      ]);
      for (final k in [
        PdfPageFormat.a4,
        PdfPageFormat.letter,
        PdfPageFormat.a5.landscape,
        PdfPageFormat.a6,
      ]) {
        final p = await t.runAsync(
          () => notPdf(baslik: 'Uzun', belge: b, depo: d, kagit: k),
        );
        expect(sayfalari(p!).length, greaterThan(5), reason: '$k');
        expect(sayfalari(p).toSet(), {
          (k.width.round(), k.height.round()),
        }, reason: '$k');
      }
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'YZ07',
    'Arapça, Hintçe, Japonca ve emoji karışık, sayfalarca süren not PDF '
        'yapılır',
    'Hata vermez; yabancı yazı satır satır sayfalara bölünür',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      final b = belge([
        paragraphNode(delta: Delta()..insert('هذا نص طويل ' * 400)),
        bulletedListNode(delta: Delta()..insert('हिन्दी में लिखा ' * 200)),
        quoteNode(delta: Delta()..insert('日本語の文章 test 😀 ' * 100)),
        paragraphNode(delta: Delta()..insert('Merhaba 😀')),
      ]);
      final p = await t.runAsync(
        () => notPdf(baslik: 'عنوان', belge: b, depo: d),
      );
      expect(sayfalari(p!).length, greaterThan(3));
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'YZ08',
    'Kareli koyu kâğıttaki çizimin menüsünden Yazdır’a basılır, desen '
        'kapatılır',
    'Desen sorulur; seçim hatırlanır, yazdırma ekranı açılır',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çizim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya ekle'));
      await t.bekle();
      await t.bekle();
      final a = t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
      a.kagitYaz(
        0,
        const Kagit(desen: KagitDeseni.kareli, renk: KagitRengi.koyu),
      );
      await t.pump();
      Future<void> yazdir() async {
        await t.tap(dugme('Menü'));
        await t.pumpAndSettle();
        await t.tap(dugme('Yazdır'));
        await t.pumpAndSettle();
      }

      await yazdir();
      expect(find.text('Kâğıt desenini de yazdır'), findsOneWidget);
      expect(t.widget<Anahtar>(find.byType(Anahtar)).acik, isTrue);
      await t.tap(find.byType(Anahtar));
      await t.pumpAndSettle();
      await t.tap(dugme('Yazdır'));
      await t.bekle(600);
      // Desensiz boş sayfada basılacak bir şey yoktur.
      expect(find.text('Yazdırılacak bir şey yok'), findsOneWidget);
      expect(y.acilan, isEmpty);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      await yazdir();
      expect(t.widget<Anahtar>(find.byType(Anahtar)).acik, isFalse);
      await t.tap(find.byType(Anahtar));
      await t.pumpAndSettle();
      await t.tap(dugme('Yazdır'));
      await _olana(t, () => y.acilan.isNotEmpty);
      expect(y.acilan, hasLength(1));
      expect(sayfalari(y.dosya), [(595, 842)]);
      expect(d.ayar(yazdirDeseni), 'evet');
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ09',
    'Koyu kâğıda beyaz ve sarı kalemle çizilmiş sayfa kâğıda basılacak hale '
        'getirilir',
    'Zemin beyaz olur, çizgiler beyaz kâğıtta görünür; PDF sayfası ise '
        'olduğu gibi kalır',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      final r = ResimBellegi(d.dosyalar);
      final sayfa = CizimSayfa(
        id: 'a',
        kagit: const Kagit(desen: KagitDeseni.kareli),
        ogeler: [_cizgi(), _cizgi(0xFFFFFFFF), _cizgi(0xFFFFF59D)],
      );
      for (final desen in [true, false]) {
        final p = await t.runAsync(
          () => cizimBaskisi(
            [sayfa, sayfa.degistir(id: 'b')],
            r,
            PdfPageFormat.letter,
            baslik: 'x',
            desen: desen,
          ),
        );
        expect(sayfalari(p!), [(612, 792), (612, 792)]);
      }
      // Beyaz kâğıtta her mürekkep zeminden ayrılır.
      for (final renk in [7, 1, 0xFFFFFFFF, 0xFFFFF59D]) {
        final c = Murekkep.kagitta(renk, KagitRengi.beyaz);
        final fark =
            (KagitRengi.beyaz.zemin.computeLuminance() + .05) /
            (c.computeLuminance() + .05);
        expect(fark, greaterThan(1.2), reason: '$renk');
      }
      r.dispose();
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    'YZ10',
    'Dik, yatay ve çok uzun çizim sayfaları A4, mektup ve yatay kâğıda '
        'yerleştirilir',
    'Hiçbiri kâğıttan taşmaz, oranı bozulmaz, ortada durur',
    () async {
      for (final k in [
        PdfPageFormat.a4,
        PdfPageFormat.letter,
        PdfPageFormat.a4.landscape,
      ]) {
        for (final (en, boy) in [
          (595.0, 842.0),
          (900.0, 400.0),
          (300.0, 9000.0),
        ]) {
          final y = kagidaSigdir(k, en, boy);
          expect(y.left, greaterThan(10));
          expect(y.bottom, greaterThan(10));
          expect(y.left * 2 + y.width, closeTo(k.width, .01));
          expect(y.bottom * 2 + y.height, closeTo(k.height, .01));
          expect(y.width / y.height, closeTo(en / boy, .001));
        }
      }
    },
  );

  ekranda(
    'YZ11',
    'İki not arka arkaya yazdırılır, birincisinin ekranı kapanmıştır',
    'İkinci ekranda ikinci not vardır; eski dosyalar birikmez',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      for (final ad in ['Birinci', 'İkinci']) {
        await t.yeniNot();
        await t.basligaYaz(ad);
        await t.bekle(200);
        await _menudenYazdir(t);
        await _olana(t, () => y.acilan.lastOrNull?['ad'] == ad);
        expect(y.acilan.last['ad'], ad);
        await t.binding.handlePopRoute();
        await t.bekle(200);
        await t.pumpAndSettle();
      }
      expect(File(y.acilan.first['yol']! as String).existsSync(), isFalse);
      expect(File(y.acilan.last['yol']! as String).existsSync(), isTrue);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ13',
    'Amerika’da kullanılan telefonda not yazdırılır',
    'Kâğıt A4 değil, orada kullanılan mektup boyuyla başlar',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t, ulke: 'US');
      await t.yeniNot();
      await t.basligaYaz('Letter');
      await t.bekle(200);
      await _menudenYazdir(t);
      await _olana(t, () => y.acilan.isNotEmpty);
      expect(sayfalari(y.dosya), [(612, 792)]);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ12',
    'Menü Arapça uygulamada açılır',
    'Yazdır satırı Arapçadır ve menü ekranın sol köşesindedir',
    (t) async {
      final y = SahteYazici(t);
      final d = await _ac(t);
      await t.runAsync(() => d.ayarYaz('dil', 'ar'));
      await t.pumpAndSettle();
      String k(String s) => s.tr;
      await t.tap(dugme(k('Ekle')));
      await t.pumpAndSettle();
      await t.tap(dugme(k('Not')));
      await t.pumpAndSettle();
      await t.tap(dugme(k('Buraya ekle')));
      await t.bekle();
      await t.bekle();
      await t.tap(dugme(k('Menü')));
      await t.pumpAndSettle();
      final yer = t.getRect(dugme(k('Yazdır')));
      expect(yer.center.dx, lessThan(195));
      expect(y.acilan, isEmpty);
      await _bitir(t, d);
    },
  );

  ekranda(
    'YZ14',
    'Koyu kâğıttaki çizim desensiz yazdırılır',
    'Kâğıdın boş yeri bembeyazdır; ekrandaki kırık beyaz basılmaz',
    (t) async {
      await t.runAsync(() async {
        final resimler = ResimBellegi(Dosyalar(geciciKlasor().path));
        final b = await cizimBaskisi(
          [
            const CizimSayfa(
              id: 'a',
              kagit: Kagit(
                desen: KagitDeseni.kareli,
                renk: KagitRengi.koyu,
              ),
            ),
          ],
          resimler,
          PdfPageFormat.a4,
          baslik: 'Beyaz',
          desen: false,
        );
        resimler.dispose();
        final m = _metin(b);
        final r = RegExp(
          r'/Subtype\s*/Image[^>]*?/Length\s+(\d+)[^>]*>>\s*stream\r?\n',
        ).allMatches(m).toList();
        final renkler = <int>{};
        for (final x in r) {
          final veri = b.sublist(x.end, x.end + int.parse(x[1]!));
          renkler.addAll(zlib.decode(veri));
        }
        expect(r, isNotEmpty);
        expect(renkler, {255});
      });
    },
  );
}
