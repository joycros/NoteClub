import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_denetimi.dart';
import 'package:noteclub/cizim/cizim_seridi.dart';
import 'package:noteclub/cizim/gorunum.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/sayfa_tutamagi.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/pdf/pdf_ekle.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/veri/modeller.dart';

import '../cizim_test.dart' show duz;
import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

/// PDF'in okuma hali, akıcı kaydırma, sayfa numaralı tutamak ve sayfa kilidi.
void main() {
  setUpAll(yaziTipleriniYukle);
  tearDown(() => Dil.simdi = Dil.tr);
  late Depo d;
  late String id;

  CizimDenetimi den(WidgetTester t) =>
      t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
  Gorunum gor(WidgetTester t) => den(t).gorunum;
  int adet(WidgetTester t) =>
      den(t).belge.sayfalar.fold(0, (n, s) => n + s.ogeler.length);

  Future<void> sayfayiAc(WidgetTester t) async {
    sayfaAc(Kabuk.anahtar.currentContext!, id).ignore();
    await t.bekle();
    await t.gorun(find.byType(CizimAlani));
    await t.bekle(120);
  }

  Future<void> ac(
    WidgetTester t, {
    int sayfa = 40,
    Size boyut = telefon,
    Size kagit = const Size(595, 842),
    bool pdf = true,
    String? dil,
    String? tema,
  }) async {
    PdfMotoru.ornek = SahtePdf()..sayfalar = List.filled(sayfa, kagit);
    d = (await t.runAsync(() async {
      final d = await depoAc();
      if (dil != null) await d.ayarYaz('dil', dil);
      if (tema != null) await d.ayarYaz('tema', tema);
      id = pdf
          ? (await pdfSayfasiYap(
              d,
              File('${geciciKlasor().path}/a.pdf')..writeAsBytesSync([1, 2, 3]),
              baslik: 'Kitap',
            )).id
          : (await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Karalama')).id;
      return d;
    }))!;
    await t.uygulamayiAc(d, boyut: boyut);
    await sayfayiAc(t);
  }

  Future<void> bitir(WidgetTester t) async {
    await t.pump(const Duration(seconds: 3));
    await t.bekle();
    await t.pumpWidget(const Placeholder());
    await t.bekle();
    await t.runAsync(d.kapat);
  }

  Offset orta(WidgetTester t) => t.getCenter(find.byType(CizimAlani));

  /// Zamanı da ilerleten sürükleme; hız buradan ölçülür.
  Future<void> surukle(
    WidgetTester t,
    List<Offset> yol, {
    int parmak = 1,
    int ms = 10,
    ui.PointerDeviceKind tur = ui.PointerDeviceKind.touch,
    Duration arayla = Duration.zero,
  }) async {
    var an = Duration.zero;
    final l = [
      for (var i = 0; i < parmak; i++)
        await t.createGesture(kind: tur, pointer: 21 + i),
    ];
    Offset kay(int i) => Offset(i * 90.0, 0);
    for (final (i, g) in l.indexed) {
      await g.down(yol.first + kay(i), timeStamp: an);
    }
    for (final o in yol.skip(1)) {
      an += Duration(milliseconds: ms);
      for (final (i, g) in l.indexed) {
        await g.moveTo(o + kay(i), timeStamp: an);
      }
      await t.pump(Duration(milliseconds: ms));
    }
    for (final g in l) {
      await g.up(timeStamp: an);
      an += arayla;
      if (arayla > Duration.zero) await t.pump(arayla);
    }
    await t.pump();
  }

  List<Offset> yukari(WidgetTester t, double boy, {int adim = 10}) {
    final o = orta(t);
    return [
      for (var i = 0; i <= adim; i++) o + Offset(0, boy / 2 - boy * i / adim),
    ];
  }

  final tutamak = find.descendant(
    of: find.byType(SayfaTutamagi),
    matching: find.byType(GestureDetector),
  );
  double gorunurluk(WidgetTester t) => t
      .widgetList<AnimatedOpacity>(
        find.descendant(
          of: find.byType(SayfaTutamagi),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .first
      .opacity;

  const ekranlar = {
    'telefon': telefon,
    'dar katlanan telefon': Size(280, 653),
    'dikey tablet': Size(800, 1280),
    'yatay tablet': Size(1280, 800),
  };

  var no = 0;
  String sira(String on) => '$on${'${++no}'.padLeft(2, '0')}';

  for (final MapEntry(key: ekran, value: boyut) in ekranlar.entries) {
    for (final sayfa in [1, 2, 40, 300]) {
      ekranda(
        sira('OK'),
        '$ekran: $sayfa sayfalık PDF açılır, parmakla kaydırılır',
        'Çizgi çıkmaz, sayfa parmakla kayar; hiçbir araç seçili değildir',
        (t) async {
          await ac(t, sayfa: sayfa, boyut: boyut);
          final once = gor(t).kayma.dy;
          await surukle(t, yukari(t, 240), ms: 30);
          await t.pumpAndSettle();
          expect(adet(t), 0);
          if (gor(t).enCokKayma > 0) {
            expect(gor(t).kayma.dy, lessThan(once));
          } else {
            expect(gor(t).kayma.dy, once);
          }
          expect(t.takeException(), isNull);
          await bitir(t);
        },
      );
    }

    ekranda(
      sira('OK'),
      '$ekran: 300 sayfalık PDF’in numaralı tutamağı en alta çekilir',
      'Son sayfaya kadar gidilir, numara 300 olur; geri çekince başa dönülür',
      (t) async {
        await ac(t, sayfa: 300, boyut: boyut);
        await surukle(t, yukari(t, 60), ms: 30);
        await t.pump(const Duration(milliseconds: 200));
        expect(gorunurluk(t), 1);
        final g = await t.startGesture(t.getCenter(tutamak));
        for (var i = 0; i < 40; i++) {
          await g.moveBy(Offset(0, boyut.height / 30));
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(gor(t).ortadaki, 299);
        expect(gor(t).oran, closeTo(1, .001));
        expect(find.text('300 / 300'), findsOneWidget);
        expect(find.text('300'), findsOneWidget);
        for (var i = 0; i < 50; i++) {
          await g.moveBy(Offset(0, -boyut.height / 30));
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(gor(t).ortadaki, 0);
        await g.up();
        await t.pumpAndSettle();
        expect(adet(t), 0);
        await bitir(t);
      },
    );

    ekranda(
      sira('OK'),
      '$ekran: sayfa kilitlenir; bir parmakla, sonra iki parmakla sürüklenir',
      'Bir parmak çizer; sayfa ne kayar ne büyür, tutamak görünmez',
      (t) async {
        await ac(t, boyut: boyut);
        await surukle(t, yukari(t, 200), ms: 30);
        await t.pumpAndSettle();
        await t.aracSec('Sayfayı kilitle');
        final once = gor(t).kayma, buyuk = gor(t).yakinlik;
        await surukle(t, yukari(t, 160), ms: 30);
        expect(adet(t), 1);
        final a = await t.startGesture(orta(t), pointer: 31);
        final b = await t.startGesture(
          orta(t) + const Offset(60, 0),
          pointer: 32,
        );
        for (var i = 1; i < 10; i++) {
          await a.moveBy(const Offset(-8, -6));
          await b.moveBy(const Offset(8, -6));
          await t.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        await t.pumpAndSettle();
        expect(gor(t).kayma, once);
        expect(gor(t).yakinlik, buyuk);
        expect(find.byType(SayfaTutamagi), findsNothing);
        await bitir(t);
      },
    );

    for (final parmak in [1, 2]) {
      ekranda(
        sira('OK'),
        '$ekran: $parmak parmakla hızla itilip bırakılır',
        'Sayfa bırakıldıktan sonra da akar, yavaşlayıp durur',
        (t) async {
          await ac(t, boyut: boyut);
          await surukle(
            t,
            yukari(t, 220),
            parmak: parmak,
            arayla: Duration(milliseconds: parmak == 2 ? 24 : 0),
          );
          final birakinca = gor(t).kayma.dy;
          await t.pump(const Duration(milliseconds: 16));
          await t.pump(const Duration(milliseconds: 200));
          expect(gor(t).kayma.dy, lessThan(birakinca - 20));
          await t.pumpAndSettle();
          final son = gor(t).kayma.dy;
          await t.pump(const Duration(seconds: 1));
          expect(gor(t).kayma.dy, son);
          expect(gor(t).yakinlik, closeTo(1, .05));
          expect(adet(t), 0);
          await bitir(t);
        },
      );
    }
  }

  ekranda(
    sira('OK'),
    'Yalnızca bir sayfası olan PDF kaydırılır',
    'Sayfa numaralı tutamak hiç çıkmaz',
    (t) async {
      await ac(t, sayfa: 1);
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(SayfaTutamagi), findsNothing);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Okuma halinde ekran kalemiyle çizilir, ardından parmakla kaydırılır',
    'Kalem hemen çizer, parmak yine kaydırır',
    (t) async {
      await ac(t);
      await surukle(
        t,
        duz(const Offset(100, 250), const Offset(240, 300)),
        tur: ui.PointerDeviceKind.stylus,
      );
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 550)),
      );
      final once = gor(t).kayma.dy;
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(gor(t).kayma.dy, lessThan(once));
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  for (final ad in ['Kalem', 'Fosforlu']) {
    ekranda(
      sira('OK'),
      'PDF’te $ad seçilir, çizilir; Gezinme düğmesine dokunulur, kaydırılır',
      'Açılınca hiçbir şey seçili değildir; araçla çizer, Gezinme ile yine kaydırır',
      (t) async {
        await ac(t);
        bool secili(String x) => t.widget<Dokun>(dugme(x)).secili ?? false;
        expect(secili('Gezinme'), isFalse);
        expect(secili('Kalem'), isFalse);
        await t.aracSec(ad);
        expect(secili(ad), isTrue);
        expect(secili('Gezinme'), isFalse);
        await surukle(t, duz(const Offset(80, 300), const Offset(260, 300)));
        await t.pumpAndSettle();
        expect(adet(t), 1);
        await t.tap(dugme('Gezinme'));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('Gezinme açık, hiçbir şey çizilmez'), findsOneWidget);
        final once = gor(t).kayma.dy;
        await surukle(t, yukari(t, 200), ms: 30);
        await t.pumpAndSettle();
        expect(gor(t).kayma.dy, lessThan(once));
        expect(adet(t), 1);
        await bitir(t);
      },
    );
  }

  ekranda(
    sira('OK'),
    'PDF’te kaleme iki kez, ayar kutusu açıkken bir daha dokunulur',
    'İlk dokunuş kalemi verir, ikincisi ayarlarını açar, üçüncüsü kapatır; '
        'kalem elde kalır',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      expect(find.text('Çizgileri düzleştir'), findsNothing);
      await t.aracSec('Kalem');
      expect(find.text('Çizgileri düzleştir'), findsOneWidget);
      await t.aracSec('Kalem');
      expect(find.text('Çizgileri düzleştir'), findsNothing);
      await surukle(t, duz(const Offset(80, 300), const Offset(260, 300)));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Sayfa kilitliyken Gezinme düğmesine dokunulur',
    'Kilit açılır, parmak yeniden kaydırır',
    (t) async {
      await ac(t);
      await t.aracSec('Sayfayı kilitle');
      await t.aracSec('Gezinme');
      expect(dugme('Sayfayı kilitle'), findsOneWidget);
      final once = gor(t).kayma.dy;
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(gor(t).kayma.dy, lessThan(once));
      expect(adet(t), 0);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'PDF okunurken menüden "Parmakla çiz" kapatılıp yeniden açılır',
    'Kapalıyken okuma sürer; açılınca parmak çizer',
    (t) async {
      await ac(t);
      for (final beklenen in [0, 1]) {
        await t.tap(dugme('Menü'));
        await t.pumpAndSettle();
        await t.tap(find.text('Parmakla çiz'));
        await t.bekle();
        await surukle(t, duz(const Offset(80, 300), const Offset(260, 300)));
        await t.pumpAndSettle();
        expect(adet(t), beklenen);
      }
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Koyu temada beyaz sayfalı PDF açılır, sonra koyu kâğıtlı çizim açılır',
    'Şeritteki kalem ve seçilen renkler kâğıda göredir: beyaz kâğıtta siyah, '
        'koyu kâğıtta beyaz',
    (t) async {
      for (final (pdf, koyu) in [(true, false), (false, true)]) {
        await ac(t, pdf: pdf, tema: 'koyu');
        expect(den(t).belge.sayfalar.first.kagit.renk.koyuMu, koyu);
        expect(KagitTonu.of(t.element(find.byType(CizimSeridi))), koyu);
        await bitir(t);
      }
    },
  );

  ekranda(
    sira('OK'),
    'Okuma halinde "Geri al" ile son çizgi alınır',
    'Çizgi gider, okuma hali bozulmaz',
    (t) async {
      await ac(t);
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await surukle(t, duz(const Offset(80, 300), const Offset(260, 300)));
      await t.pumpAndSettle();
      await t.aracSec('Gezinme');
      await t.tap(dugme('Geri al'));
      await t.pumpAndSettle();
      expect(adet(t), 0);
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(adet(t), 0);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Tutamağa dokunulmadan 2 saniye beklenir, sonra yerine dokunulur',
    'Tutamak gizlenir ve altındaki kâğıda dokunmaya engel olmaz',
    (t) async {
      await ac(t);
      await surukle(t, yukari(t, 60), ms: 30);
      await t.pump(const Duration(milliseconds: 100));
      expect(gorunurluk(t), 1);
      final yer = t.getCenter(tutamak);
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(gorunurluk(t), 0);
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await surukle(t, duz(yer, yer - const Offset(0, 60)));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Tutamak basılı tutulup 5 saniye kıpırdatılmaz',
    'Bırakılana kadar gizlenmez; bırakınca bir süre sonra gider',
    (t) async {
      await ac(t);
      await surukle(t, yukari(t, 60), ms: 30);
      await t.pump(const Duration(milliseconds: 100));
      final g = await t.startGesture(t.getCenter(tutamak));
      await g.moveBy(const Offset(0, 30));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 5));
      expect(gorunurluk(t), 1);
      await g.up();
      await t.pump(const Duration(seconds: 2));
      expect(gorunurluk(t), 0);
      await bitir(t);
    },
  );

  ekranda(sira('OK'), 'Sayfa akarken parmakla dokunulur', 'Akış o anda durur', (
    t,
  ) async {
    await ac(t);
    await surukle(t, yukari(t, 240), ms: 8);
    await t.pump(const Duration(milliseconds: 60));
    final g = await t.startGesture(orta(t));
    await t.pump();
    final yer = gor(t).kayma.dy;
    await t.pump(const Duration(milliseconds: 300));
    expect(gor(t).kayma.dy, yer);
    await g.up();
    await t.pumpAndSettle();
    expect(gor(t).kayma.dy, yer);
    expect(adet(t), 0);
    await bitir(t);
  });

  ekranda(
    sira('OK'),
    'Sayfa akarken kilit düğmesine basılır',
    'Akış durur, sayfa olduğu yerde kalır',
    (t) async {
      await ac(t);
      await t.ensureVisible(dugme('Sayfayı kilitle'));
      await t.pumpAndSettle();
      await surukle(t, yukari(t, 240), ms: 8);
      await t.pump(const Duration(milliseconds: 60));
      await t.tap(dugme('Sayfayı kilitle'));
      await t.pump();
      final yer = gor(t).kayma.dy;
      await t.pump(const Duration(milliseconds: 400));
      expect(gor(t).kayma.dy, yer);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Yavaşça kaydırılıp durulur, sonra bırakılır',
    'Sayfa bırakıldığı yerde kalır, kendiliğinden kaymaz',
    (t) async {
      await ac(t);
      await surukle(t, yukari(t, 60, adim: 30), ms: 40);
      final yer = gor(t).kayma.dy;
      await t.pumpAndSettle();
      expect(gor(t).kayma.dy, closeTo(yer, 1));
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'İki parmak açılarak büyütülür ve bırakılır',
    'Sayfa büyür, bırakınca kaçmaz',
    (t) async {
      await ac(t);
      final o = orta(t);
      final a = await t.startGesture(o - const Offset(30, 0), pointer: 41);
      final b = await t.startGesture(o + const Offset(30, 0), pointer: 42);
      for (var i = 1; i <= 10; i++) {
        await a.moveBy(const Offset(-6, 0));
        await b.moveBy(const Offset(6, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pump();
      expect(gor(t).yakinlik, greaterThan(2));
      final yer = gor(t).kayma;
      await t.pumpAndSettle();
      expect((gor(t).kayma - yer).distance, lessThan(2));
      expect(adet(t), 0);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Üç kat büyütülüp kilitlenir, parmakla çizilir, kilit açılır',
    'Büyüklük ve yer hiç değişmez, çizgi parmağın altındadır',
    (t) async {
      await ac(t);
      gor(t).yakinlastir(3, orta(t));
      await t.pumpAndSettle();
      final yer = gor(t).kayma;
      await t.aracSec('Sayfayı kilitle');
      await surukle(t, duz(const Offset(100, 300), const Offset(220, 300)));
      await t.pumpAndSettle();
      expect(gor(t).yakinlik, 3);
      expect(gor(t).kayma, yer);
      final cizgi = den(t).belge.sayfalar.expand((s) => s.ogeler).single;
      final ust = t.getTopLeft(find.byType(CizimAlani));
      final p = gor(t).belgeye(const Offset(160, 300) - ust);
      expect(cizgi.sinir.inflate(6).center.dx, closeTo(p.dx, 8));
      await t.aracSec('Sayfanın kilidini aç');
      expect(gor(t).yakinlik, 3);
      expect(gor(t).kayma, yer);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Kilitliyken kalemle yazılır, avuç ekrana değer',
    'Kalemin çizgisi kalır; avuç çizmez, sayfa oynamaz',
    (t) async {
      await ac(t);
      await t.aracSec('Sayfayı kilitle');
      final yer = gor(t).kayma;
      final k = await t.startGesture(
        const Offset(100, 300),
        kind: ui.PointerDeviceKind.stylus,
        pointer: 51,
      );
      await k.moveTo(const Offset(130, 300));
      final avuc = await t.startGesture(const Offset(220, 500), pointer: 52);
      await avuc.moveBy(const Offset(0, -80));
      await k.moveTo(const Offset(200, 300));
      await avuc.up();
      await k.up();
      await t.pumpAndSettle();
      expect(adet(t), 1);
      expect(gor(t).kayma, yer);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Kilitliyken parmakla çizerken ikinci parmak da değer',
    'Süren çizgi bozulmaz, sayfa oynamaz',
    (t) async {
      await ac(t);
      await t.aracSec('Sayfayı kilitle');
      final yer = gor(t).kayma;
      final a = await t.startGesture(const Offset(100, 300), pointer: 61);
      await a.moveTo(const Offset(110, 300));
      final b = await t.startGesture(const Offset(250, 520), pointer: 62);
      await b.moveBy(const Offset(0, -60));
      await a.moveTo(const Offset(180, 300));
      await a.moveTo(const Offset(240, 300));
      await b.up();
      await a.up();
      await t.pumpAndSettle();
      expect(adet(t), 1);
      expect(gor(t).kayma, yer);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    '"Parmakla çiz" kapatılır, sayfa kilitlenir',
    'Parmak ne çizer ne kaydırır, kalem çizer',
    (t) async {
      await ac(t);
      den(t).araclar.parmakla = false;
      await t.aracSec('Sayfayı kilitle');
      final yer = gor(t).kayma;
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(adet(t), 0);
      expect(gor(t).kayma, yer);
      await surukle(
        t,
        duz(const Offset(100, 300), const Offset(200, 300)),
        tur: ui.PointerDeviceKind.stylus,
      );
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Kilitliyken sayfadan çıkılır, PDF yeniden açılır',
    'Kilitsiz ve okuma halinde açılır; çizilenler durur',
    (t) async {
      await ac(t);
      await t.aracSec('Sayfayı kilitle');
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      await sayfayiAc(t);
      expect(adet(t), 1);
      expect(dugme('Sayfayı kilitle'), findsOneWidget);
      final once = gor(t).kayma.dy;
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(gor(t).kayma.dy, lessThan(once));
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'v1.0.3’te kilitli bırakılmış PDF bu sürümde açılır',
    'Kilitsiz ve okuma halinde açılır; çizgileri durur, kaydırılır, çizilir',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      await t.runAsync(() async {
        final k = (await d.cizimOku(id))!;
        final y = jsonDecode(k.yapi) as Map<String, Object?>;
        await d.cizimKaydet(
          id,
          sayfaId: id,
          yapi: jsonEncode({'v': y.remove('v'), 'kilit': true, ...y}),
          degisen: const {},
          kalan: [
            for (final x in y['sayfalar']! as List) (x as Map)['id']! as String,
          ],
        );
      });
      await sayfayiAc(t);
      expect(adet(t), 1);
      expect(dugme('Sayfayı kilitle'), findsOneWidget);
      final once = gor(t).kayma.dy;
      await surukle(t, yukari(t, 200), ms: 30);
      await t.pumpAndSettle();
      expect(gor(t).kayma.dy, lessThan(once));
      await t.aracSec('Kalem');
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Kilitliyken telefon yan çevrilir, geri çevrilir',
    'Aynı sayfa önde kalır, kilit açılmaz, çizilebilir',
    (t) async {
      await ac(t);
      gor(t).sayfayaGit(17);
      await t.pumpAndSettle();
      await t.aracSec('Sayfayı kilitle');
      final ust = gor(t).sayfaSirasi(const Offset(100, 40));
      for (final b in [const Size(844, 390), telefon]) {
        t.view.physicalSize = b * t.view.devicePixelRatio;
        await t.pumpAndSettle();
        expect(gor(t).sayfaSirasi(const Offset(100, 40)), ust);
        expect(dugme('Sayfanın kilidini aç'), findsWidgets);
      }
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Okurken telefon yan çevrilir',
    'Okunan yer kaybolmaz, tutamak ekranda kalır',
    (t) async {
      await ac(t, sayfa: 120);
      gor(t).sayfayaGit(63);
      await t.pumpAndSettle();
      t.view.physicalSize = const Size(844, 390) * t.view.devicePixelRatio;
      await t.pumpAndSettle();
      expect(gor(t).sayfaSirasi(const Offset(100, 40)), 63);
      await surukle(t, yukari(t, 60), ms: 30);
      await t.pump(const Duration(milliseconds: 100));
      final k = t.getRect(tutamak);
      expect(k.top, greaterThanOrEqualTo(0));
      expect(k.bottom, lessThanOrEqualTo(390));
      expect(k.right, lessThanOrEqualTo(844));
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    '300. sayfaya çizilir, çıkılır, yeniden açılır',
    'Çizgi yine 300. sayfadadır',
    (t) async {
      await ac(t, sayfa: 300);
      gor(t).sayfayaGit(299);
      await t.pumpAndSettle();
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      await surukle(t, duz(const Offset(100, 250), const Offset(200, 250)));
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      await sayfayiAc(t);
      expect(den(t).belge.sayfalar.last.ogeler, hasLength(1));
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    '1200 sayfalık PDF, en büyük yazı boyuyla hızla sona çekilir',
    'Dört haneli numara tutamağa sığar, taşma olmaz',
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await ac(t, sayfa: 1200, boyut: const Size(320, 568));
      gor(t).oranaGit(1);
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('1200'), findsOneWidget);
      expect(gorunurluk(t), 1);
      expect(t.takeException(), isNull);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Arapça arayüzde PDF kaydırılır',
    'Tutamak yine sağda, kitabın kenarındadır; sürüklenebilir',
    (t) async {
      await ac(t, dil: 'ar');
      await surukle(t, yukari(t, 60), ms: 30);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.getCenter(tutamak).dx, greaterThan(telefon.width / 2));
      final g = await t.startGesture(t.getCenter(tutamak));
      await g.moveBy(const Offset(0, 200));
      await t.pump();
      expect(gor(t).ortadaki, greaterThan(5));
      await g.up();
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Boş çizim sayfası açılır ve parmakla çizilir',
    'Çizimlerde okuma hali yoktur, parmak hemen çizer',
    (t) async {
      await ac(t, pdf: false);
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Çizimde sayfa kilitlenir, en alta bakılır, kilit açılır',
    'Kilitliyken "Sayfa ekle" görünmez; açılınca kalem elde kalır',
    (t) async {
      await ac(t, pdf: false);
      await t.aracSec('Sayfayı kilitle');
      expect(find.text('Sayfa kilitlendi, çizebilirsin'), findsOneWidget);
      gor(t).oranaGit(1);
      await t.pumpAndSettle();
      expect(find.text('Sayfa ekle'), findsNothing);
      await t.aracSec('Sayfanın kilidini aç');
      gor(t).oranaGit(0);
      await t.pumpAndSettle();
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Kilitliyken silgi seçilir ve çizginin üstünden geçilir',
    'Çizgi silinir, sayfa yerinde kalır',
    (t) async {
      await ac(t);
      await t.aracSec('Sayfayı kilitle');
      final yer = gor(t).kayma;
      await surukle(t, duz(const Offset(100, 300), const Offset(200, 300)));
      expect(adet(t), 1);
      await t.aracSec('Silgi');
      await surukle(t, duz(const Offset(150, 260), const Offset(150, 340)));
      await t.pumpAndSettle();
      expect(adet(t), 0);
      expect(gor(t).kayma, yer);
      await bitir(t);
    },
  );

  ekranda(
    sira('OK'),
    'Yatay sayfalı ve çok küçük sayfalı PDF’ler açılıp kaydırılır',
    'İkisi de sığar, hata olmaz',
    (t) async {
      for (final k in const [Size(1600, 600), Size(120, 180)]) {
        await ac(t, sayfa: 12, kagit: k);
        await surukle(t, yukari(t, 200), ms: 12);
        await t.pumpAndSettle();
        expect(adet(t), 0);
        expect(t.takeException(), isNull);
        await bitir(t);
      }
    },
  );
}
