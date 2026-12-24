import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' hide Image;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_araclari.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_denetimi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/ogeler.dart';
import 'package:noteclub/cizim/sekiller.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

Cizgi cizgi(
  List<Offset> l, {
  CizgiTuru tur = CizgiTuru.tukenmez,
  HatTuru hat = HatTuru.duz,
  double kalinlik = 4,
  int renk = 0,
}) => Cizgi(
  tur: tur,
  hat: hat,
  renk: renk,
  kalinlik: kalinlik,
  noktalar: Float32List.fromList([
    for (final o in l) ...[o.dx, o.dy, .5],
  ]),
);

List<Offset> duz(Offset a, Offset b, [int n = 20]) => [
  for (var i = 0; i <= n; i++) Offset.lerp(a, b, i / n)!,
];

CizimDenetimi denetim([List<Oge> l = const []]) => CizimDenetimi(
  CizimBelgesi([CizimSayfa(id: 'a', ogeler: l), const CizimSayfa(id: 'b')]),
  AracAyarlari(),
)..gorunum.alanKoy(const Size(420, 700));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kayıt düzeni', () {
    test('her öğe aynı değerlerle geri okunur', () {
      final l = <Oge>[
        cizgi(duz(Offset.zero, const Offset(100, 50)), hat: HatTuru.kesikli),
        cizgi([const Offset(5, 5)], renk: 0xFF12AB34),
        sekilYap(
          SekilTuru.daire,
          const Offset(10, 10),
          const Offset(90, 60),
          renk: 3,
          kalinlik: 2,
        ),
        ResimOge(
          dosya: 'a.jpg',
          merkez: const Offset(50, 60),
          en: 100,
          boy: 40,
          aci: .5,
        ),
        YaziOge(
          metin: 'Işık hızı ğüşöçİ 🙂',
          renk: 7,
          boyut: 20,
          merkez: const Offset(100, 100),
        ),
      ];
      final y = ogeleriOku(ogeleriYaz(l));
      expect(y, hasLength(5));
      final c = y[0] as Cizgi;
      expect(c.hat, HatTuru.kesikli);
      expect(c.adet, 21);
      expect(c.nokta(20), const Offset(100, 50));
      expect((y[1] as Cizgi).renk, 0xFF12AB34);
      expect((y[2] as Cizgi).kapali, isTrue);
      expect((y[3] as ResimOge).aci, closeTo(.5, 1e-6));
      expect((y[4] as YaziOge).metin, 'Işık hızı ğüşöçİ 🙂');
      expect(y[4].sinir.width, closeTo(l[4].sinir.width, .01));
    });

    test('bozuk ve yarım kayıt çökertmez, sağlam öğeler kalır', () {
      final b = ogeleriYaz([
        cizgi(duz(Offset.zero, const Offset(10, 10))),
        cizgi(duz(Offset.zero, const Offset(20, 20))),
        cizgi(duz(Offset.zero, const Offset(30, 30))),
      ]);
      expect(
        ogeleriOku(Uint8List.sublistView(b, 0, b.length - 7)),
        hasLength(2),
      );
      final bozuk = Uint8List.fromList(b);
      bozuk[5] = 99; // ilk öğenin türü tanınmıyor
      // Tanınmayan öğe çizilmez ama kaydın içinde durur.
      final tanimsiz = ogeleriOku(bozuk);
      expect(tanimsiz.whereType<Cizgi>(), hasLength(2));
      expect(tanimsiz.whereType<BilinmeyenOge>(), hasLength(1));
      expect(ogeleriYaz(tanimsiz), bozuk);
      final r = math.Random(4);
      for (var i = 0; i < 300; i++) {
        final x = Uint8List.fromList(b);
        for (var k = 0; k < 6; k++) {
          x[r.nextInt(x.length)] = r.nextInt(256);
        }
        ogeleriOku(x);
      }
      expect(ogeleriOku(Uint8List(0)), isEmpty);
    });

    test('yapısı bozuk belge çizgileri kaybetmez', () {
      final v = {
        'a': ogeleriYaz([cizgi(duz(Offset.zero, const Offset(10, 10)))]),
      };
      final b = CizimBelgesi.oku('{bozuk', v, yoksa: const Kagit());
      expect(b.sayfalar.single.ogeler, hasLength(1));
      expect(
        CizimBelgesi.oku('', {}, yoksa: const Kagit()).sayfalar,
        hasLength(1),
      );
    });
  });

  group('silgi', () {
    test('değdiği yeri siler, iki parça kalır', () {
      final c = cizgi([Offset.zero, const Offset(100, 0)]);
      final k = c.sil(const Offset(50, -5), const Offset(50, 5), 8);
      expect(k, hasLength(2));
      expect(k[0].sinir.right, lessThan(48));
      expect(k[1].sinir.left, greaterThan(52));
    });

    test('değmeyince çizgi aynı nesne kalır', () {
      final c = cizgi([Offset.zero, const Offset(100, 0)]);
      expect(
        c.sil(const Offset(50, 40), const Offset(60, 40), 8).single,
        same(c),
      );
    });

    test('kapalı şekil bir yerden kesilince tek açık parça olur', () {
      final c = sekilYap(
        SekilTuru.dikdortgen,
        Offset.zero,
        const Offset(100, 100),
        renk: 0,
        kalinlik: 2,
      );
      final k = c.sil(const Offset(100, 50), const Offset(100, 50), 8);
      expect(k, hasLength(1));
      expect(k.single.kapali, isFalse);
    });

    test('her şey silinince parça kalmaz', () {
      final c = cizgi(duz(Offset.zero, const Offset(10, 0)));
      expect(c.sil(Offset.zero, const Offset(10, 0), 20), isEmpty);
    });

    test('yalnız fosforluyu silme seçeneği kaleme dokunmaz', () {
      final kalem = cizgi(duz(Offset.zero, const Offset(100, 0)));
      final fosfor = cizgi(
        duz(Offset.zero, const Offset(100, 0)),
        tur: CizgiTuru.fosforUclu,
      );
      final d = denetim([kalem, fosfor]);
      d.araclar.yalnizFosforlu = true;
      d.silgi('a', const Offset(50, 0), const Offset(50, 0), 5);
      expect(d.belge.sayfalar.first.ogeler, [kalem]);
    });

    test('silgi resme ve yazıya dokunmaz', () {
      final r = ResimOge(
        dosya: 'x.png',
        merkez: const Offset(50, 0),
        en: 60,
        boy: 60,
      );
      final d = denetim([r]);
      d.silgi('a', const Offset(50, 0), const Offset(50, 0), 5);
      expect(d.belge.sayfalar.first.ogeler, [r]);
    });

    test('bir geçişte silinenler tek geri almada döner', () {
      final l = [
        for (var i = 0; i < 5; i++)
          cizgi(duz(Offset(i * 20, 0), Offset(i * 20, 50))),
      ];
      final d = denetim(l);
      d.isBasla();
      for (var x = 0; x < 80; x += 10) {
        d.silgi('a', Offset(x + 0.0, 20), Offset(x + 10.0, 20), 5);
      }
      d.isBitir();
      expect(d.belge.sayfalar.first.ogeler, isEmpty);
      d.geriAl();
      expect(d.belge.sayfalar.first.ogeler, l);
      expect(d.geriVar, isFalse);
      d.yinele();
      expect(d.belge.sayfalar.first.ogeler, isEmpty);
    });
  });

  group('kement ve seçim', () {
    final icerde = cizgi(duz(const Offset(20, 20), const Offset(60, 60)));
    final yarim = cizgi(duz(const Offset(60, 20), const Offset(200, 20)));
    final disarda = cizgi(duz(const Offset(300, 300), const Offset(350, 350)));
    const kement = [
      Offset.zero,
      Offset(100, 0),
      Offset(100, 100),
      Offset(0, 100),
    ];

    test('bir kısmı değeni de seçer, kapalıysa yalnız tam içeridekini', () {
      final d = denetim([icerde, yarim, disarda]);
      expect(d.kementte('a', kement), [icerde, yarim]);
      d.araclar.kismenSec = false;
      expect(d.kementte('a', kement), [icerde]);
    });

    test('taşıma, geri alma ve başka kâğıda bırakma', () {
      final d = denetim([icerde, disarda]);
      d.sec('a', [icerde]);
      d.gecici = Donusum.tasi(const Offset(10, 5));
      d.geciciyiYaz();
      expect(
        d.belge.sayfalar.first.ogeler.first.sinir.topLeft,
        offsetMoreOrLessEquals(
          icerde.sinir.topLeft + const Offset(10, 5),
          epsilon: .01,
        ),
      );
      d.geriAl();
      expect(d.belge.sayfalar.first.ogeler.first, same(icerde));
      expect(d.secili, isEmpty);
      // İkinci kâğıdın ortasına bırak.
      d.sec('a', [icerde]);
      d.gecici = Donusum.tasi(const Offset(0, 700));
      d.geciciyiYaz();
      expect(d.belge.sayfalar[0].ogeler, [disarda]);
      expect(d.belge.sayfalar[1].ogeler, hasLength(1));
      expect(d.secimSayfasi, 'b');
      d.geriAl();
      expect(d.belge.sayfalar[0].ogeler, [icerde, disarda]);
      expect(d.belge.sayfalar[1].ogeler, isEmpty);
    });

    test('kes, yapıştır ve arka arkaya yapıştırma', () {
      final d = denetim([icerde]);
      d.sec('a', [icerde]);
      d.kes();
      expect(d.belge.sayfalar.first.ogeler, isEmpty);
      d
        ..yapistir()
        ..yapistir();
      final l = d.belge.sayfalar.first.ogeler;
      expect(l, hasLength(2));
      expect(l[0].sinir.topLeft, isNot(l[1].sinir.topLeft));
      d.yapistir(yer: const Offset(200, 500));
      expect(
        d.secili.single.sinir.center,
        offsetMoreOrLessEquals(const Offset(200, 500), epsilon: 1),
      );
    });

    test('döndürme ve büyütme merkezini ve kalınlığı korur', () {
      final d = Donusum.cevre(icerde.sinir.center, aci: math.pi / 2, olcekX: 2);
      final y = icerde.donustur(d);
      expect(
        y.sinir.center,
        offsetMoreOrLessEquals(icerde.sinir.center, epsilon: .01),
      );
      expect(y.kalinlik, closeTo(8, 1e-6));
      final r = ResimOge(
        dosya: 'x',
        merkez: const Offset(10, 10),
        en: 20,
        boy: 10,
      ).donustur(Donusum.cevre(const Offset(10, 10), aci: math.pi / 2));
      expect(r.sinir.width, closeTo(10, 1e-6));
      expect(r.sinir.height, closeTo(20, 1e-6));
    });
  });

  group('sayfalar', () {
    test('yeni sayfa öncekinin kâğıdını alır, son sayfa silinmez', () {
      final d = denetim();
      const k = Kagit(desen: KagitDeseni.cornell, renk: KagitRengi.krem);
      d.kagitYaz(1, k);
      expect(d.sayfaEkle(sonra: 1), 2);
      expect(d.belge.sayfalar[2].kagit, k);
      expect(d.belge.sayfalar[0].kagit, const Kagit());
      d
        ..sayfaSil(2)
        ..sayfaSil(1);
      d.ogeEkle(d.belge.sayfalar.single.id, [
        cizgi([Offset.zero]),
      ]);
      d.sayfaSil(0);
      expect(d.belge.sayfalar, hasLength(1));
      expect(d.belge.bos, isTrue);
    });

    test('kâğıt değişince çizilenler durur', () {
      final c = cizgi(duz(Offset.zero, const Offset(10, 10)));
      final d = denetim([c]);
      d.kagitYaz(0, const Kagit(desen: KagitDeseni.nota));
      expect(d.belge.sayfalar.first.ogeler, [c]);
    });

    test('sayfa taşıma ve kopyalama', () {
      final d = denetim([
        cizgi([Offset.zero]),
      ]);
      d.sayfaTasi(0, 1);
      expect(d.belge.sayfalar.map((s) => s.id), ['b', 'a']);
      d.sayfaKopyala(1);
      expect(d.belge.sayfalar, hasLength(3));
      expect(d.belge.sayfalar[2].id, isNot('a'));
      expect(d.belge.sayfalar[2].ogeler, hasLength(1));
    });
  });

  test('mürekkep her kâğıtta okunur', () {
    for (final k in KagitRengi.values) {
      for (final r in [
        for (var i = 0; i < 8; i++) i,
        0xFF000000,
        0xFFFFFFFF,
        0xFF1B1B1C,
        0xFFF5ECD9,
      ]) {
        final c = Murekkep.kagitta(r, k).computeLuminance();
        final z = k.zemin.computeLuminance();
        final oran = (math.max(c, z) + .05) / (math.min(c, z) + .05);
        expect(oran, greaterThan(1.5), reason: '$r ${k.ad}');
      }
    }
  });

  test('bütün çizgi türleri çizilir yol üretir', () {
    for (final t in CizgiTuru.values) {
      for (final h in HatTuru.values) {
        for (final n in [1, 2, 3, 200]) {
          final c = Cizgi(
            tur: t,
            hat: h,
            renk: 0,
            kalinlik: 5,
            noktalar: Float32List.fromList([
              for (var i = 0; i < n; i++) ...[
                i * 2.0,
                20 * math.sin(i / 5),
                (i % 10) / 10,
              ],
            ]),
          );
          final b = c.cizim.yol.getBounds();
          expect(b.isFinite, isTrue, reason: '$t $h $n');
          expect(c.sinir.inflate(3).contains(b.topLeft), isTrue);
        }
      }
    }
  });

  group('veritabanı', () {
    test('çizim yazılır, okunur, kopyalanır, silinince gider', () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Dalga');
      final b = CizimBelgesi([
        CizimSayfa(
          id: 'a',
          ogeler: [cizgi(duz(Offset.zero, const Offset(9, 9)))],
        ),
        const CizimSayfa(id: 'b'),
      ]);
      Future<void> yaz(CizimBelgesi b, Iterable<String> degisen) =>
          d.cizimKaydet(
            s.id,
            sayfaId: s.id,
            yapi: b.yapi(),
            degisen: {
              for (final x in b.sayfalar)
                if (degisen.contains(x.id)) x.id: ogeleriYaz(x.ogeler),
            },
            kalan: [for (final x in b.sayfalar) x.id],
            ozet: 'aranan',
          );
      await yaz(b, ['a', 'b']);
      final o = (await d.cizimOku(s.id))!;
      final y = CizimBelgesi.oku(o.yapi, o.kagitlar, yoksa: const Kagit());
      expect(y.sayfalar.map((x) => x.id), ['a', 'b']);
      expect(y.sayfalar.first.ogeler, hasLength(1));
      expect(d.ara('aranan').sayfalar.single.id, s.id);

      await yaz(CizimBelgesi([b.sayfalar.first]), []);
      expect((await d.cizimOku(s.id))!.kagitlar.keys, ['a']);

      final k = await d.kopyala(Secim(sayfalar: {s.id}));
      final kopya = await d.cizimOku(k.sayfalar.single);
      expect(kopya!.kagitlar['a'], o.kagitlar['a']);
      expect(await d.boyut(Secim(sayfalar: {s.id})), greaterThan(100));

      await d.sil(Secim(sayfalar: {s.id}));
      await d.yokEt(Secim(sayfalar: {s.id}));
      expect(await d.cizimOku(s.id), isNull);
      expect(await d.cizimOku(k.sayfalar.single), isNotNull);
      await d.kapat();
    });

    test('2 MB sınırını aşan kâğıt ve not parça parça okunur', () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(SayfaTuru.cizim);
      final r = math.Random(1);
      final v = Uint8List.fromList(
        List.generate(3 * 1024 * 1024 + 17, (_) => r.nextInt(256)),
      );
      await d.cizimKaydet(
        s.id,
        sayfaId: s.id,
        yapi: '{}',
        degisen: {'a': v},
        kalan: ['a'],
      );
      expect((await d.cizimOku(s.id))!.kagitlar['a'], v);
      final uzun = 'şğü🙂abc' * 120000;
      final n = await d.sayfaEkle(SayfaTuru.not, icerik: uzun);
      expect(await d.icerikOku(n.id) == uzun, isTrue);
      await d.kapat();
    });

    test('notun içindeki çizim kopyada ayrı kimlik alır', () async {
      final d = await depoAc();
      final n = await d.sayfaEkle(SayfaTuru.not, icerik: '{"cizim":"cizim-1"}');
      await d.cizimKaydet(
        'cizim-1',
        sayfaId: n.id,
        yapi: '{}',
        degisen: {
          'a': Uint8List.fromList([1, 2]),
        },
        kalan: ['a'],
      );
      final k = (await d.kopyala(Secim(sayfalar: {n.id}))).sayfalar.single;
      final icerik = await d.icerikOku(k);
      expect(icerik, isNot(contains('cizim-1')));
      final id = RegExp('"cizim":"([^"]+)"').firstMatch(icerik)![1]!;
      expect((await d.cizimOku(id))!.kagitlar['a'], [1, 2]);
      await d.kapat();
    });
  });

  group('ekranda', () {
    Future<Depo> ac(WidgetTester t) async {
      final d = await t.runAsync(depoAc) as Depo;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çizim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya ekle'));
      await t.bekle();
      await t.bekle();
      return d;
    }

    CizimDenetimi den(WidgetTester t) =>
        t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;

    Future<void> surukle(
      WidgetTester t,
      List<Offset> l, {
      PointerDeviceKind tur = PointerDeviceKind.touch,
      int no = 7,
      bool birak = true,
    }) async {
      final g = await t.startGesture(l.first, kind: tur, pointer: no);
      for (final o in l.skip(1)) {
        await g.moveTo(o);
        await t.pump(const Duration(milliseconds: 8));
      }
      if (birak) {
        await g.up();
        await t.pump();
      }
    }

    int adet(WidgetTester t) =>
        den(t).belge.sayfalar.fold(0, (n, s) => n + s.ogeler.length);

    Future<void> bitir(WidgetTester t, Depo d) async {
      await t.pump(const Duration(seconds: 3));
      await t.bekle();
      await t.pumpWidget(const Placeholder());
      await t.bekle();
      await t.runAsync(d.kapat);
    }

    testWidgets('parmakla çizer, kaydeder, geri alır, yeniden açılır', (
      t,
    ) async {
      final d = await ac(t);
      await surukle(t, duz(const Offset(100, 200), const Offset(250, 260)));
      await surukle(t, duz(const Offset(100, 300), const Offset(250, 260)));
      expect(adet(t), 2);
      await t.tap(dugme('Geri al'));
      await t.pump();
      expect(adet(t), 1);
      await t.pump(const Duration(seconds: 1));
      await t.bekle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      expect(find.byType(CizimAlani), findsNothing);
      final s = d.sayfalar.single;
      expect(s.gorunenAd, 'Adsız çizim');
      await t.tap(find.text('Adsız çizim').first);
      await t.bekle();
      await t.bekle();
      expect(adet(t), 1);
      await bitir(t, d);
    });

    testWidgets('dokunulmamış çizim listede kalmaz', (t) async {
      final d = await ac(t);
      expect(d.sayfalar, hasLength(1));
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      expect(d.sayfalar, isEmpty);
      await bitir(t, d);
    });

    testWidgets('iki parmak yakınlaştırır, çizgi bırakmaz', (t) async {
      final d = await ac(t);
      final a = await t.startGesture(const Offset(150, 300), pointer: 1);
      await t.pump(const Duration(milliseconds: 20));
      final b = await t.startGesture(const Offset(250, 300), pointer: 2);
      for (var i = 1; i <= 10; i++) {
        await a.moveTo(Offset(150 - i * 8, 300));
        await b.moveTo(Offset(250 + i * 8, 300));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pumpAndSettle();
      expect(den(t).gorunum.yakinlik, greaterThan(2));
      expect(adet(t), 0);
      await bitir(t, d);
    });

    testWidgets('kalem görülünce parmak kaydırır, avuç yok sayılır', (t) async {
      final d = await ac(t);
      await surukle(
        t,
        duz(const Offset(100, 200), const Offset(200, 200)),
        tur: PointerDeviceKind.stylus,
      );
      expect(adet(t), 1);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 550)),
      );
      final once = den(t).gorunum.kayma;
      await surukle(t, duz(const Offset(100, 400), const Offset(100, 200)));
      await t.pumpAndSettle();
      expect(adet(t), 1, reason: 'Parmak çizmemeli');
      expect(den(t).gorunum.kayma.dy, lessThan(once.dy + .1));
      // Kalem yazarken avuç değiyor.
      final k = await t.startGesture(
        const Offset(100, 250),
        kind: PointerDeviceKind.stylus,
        pointer: 11,
      );
      await k.moveTo(const Offset(120, 250));
      final avuc = await t.startGesture(const Offset(200, 500), pointer: 12);
      final yer = den(t).gorunum.kayma;
      await avuc.moveTo(const Offset(200, 420));
      await k.moveTo(const Offset(180, 250));
      await avuc.up();
      await k.up();
      await t.pump();
      expect(adet(t), 2);
      expect(den(t).gorunum.kayma, yer);
      await bitir(t, d);
    });

    testWidgets('kement seçer, sürükler, siler; kilit çizdirmez', (t) async {
      final d = await ac(t);
      await surukle(t, duz(const Offset(120, 220), const Offset(200, 260)));
      await t.tap(dugme('Seç'));
      await t.pump();
      await surukle(t, const [
        Offset(100, 200),
        Offset(220, 200),
        Offset(220, 280),
        Offset(100, 280),
        Offset(100, 210),
      ]);
      await t.pumpAndSettle();
      expect(den(t).secili, hasLength(1));
      final once = den(t).secili.single.sinir.center;
      await surukle(t, duz(const Offset(160, 240), const Offset(200, 300)));
      await t.pumpAndSettle();
      expect(den(t).secili.single.sinir.center.dx, greaterThan(once.dx + 30));
      await t.tap(dugme('Sil'));
      await t.pumpAndSettle();
      expect(adet(t), 0);
      await t.tap(dugme('Kalem'));
      await t.pump();
      await t.dragUntilVisible(
        dugme('Sayfayı kilitle'),
        dugme('Lazer işaretçi'),
        const Offset(-60, 0),
      );
      await t.tap(dugme('Sayfayı kilitle'));
      await t.pump();
      await surukle(t, duz(const Offset(120, 220), const Offset(200, 260)));
      expect(adet(t), 0);
      expect(find.text('Sayfa kilitli, çizim yapılmıyor'), findsOneWidget);
      await bitir(t, d);
    });

    testWidgets('açık kutu çizince kapanır, dokunuş nokta bırakmaz', (t) async {
      final d = await ac(t);
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      expect(find.text('Çizgileri düzleştir'), findsOneWidget);
      await t.tapAt(const Offset(200, 150));
      await t.pumpAndSettle();
      expect(find.text('Çizgileri düzleştir'), findsNothing);
      expect(adet(t), 0);
      await t.tapAt(const Offset(200, 150));
      await t.pump();
      expect(adet(t), 1, reason: 'Kutu kapalıyken dokunmak nokta koyar');
      await bitir(t, d);
    });

    testWidgets('lazer kaydedilmez, solunca kalkar', (t) async {
      final d = await ac(t);
      await t.tap(dugme('Lazer işaretçi'));
      await t.pump();
      await surukle(t, duz(const Offset(100, 200), const Offset(250, 260)));
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(adet(t), 0);
      expect(den(t).geriVar, isFalse);
      await bitir(t, d);
    });

    testWidgets('kâğıt seçilir, tek geri almada döner', (t) async {
      final d = await ac(t);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kâğıt'));
      await t.bekle();
      await t.pumpAndSettle();
      final ilk = den(t).belge.sayfalar.single.kagit;
      expect(ilk, const Kagit(renk: KagitRengi.beyaz));
      await t.tap(dugme('Kareli'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kâğıt rengi: Beyaz'));
      await t.pumpAndSettle();
      await t.tap(dugme('Şablon'));
      await t.pumpAndSettle();
      await t.tap(dugme('Cornell'));
      await t.pumpAndSettle();
      await t.tap(dugme('Tamam'));
      await t.pumpAndSettle();
      final k = den(t).belge.sayfalar.single.kagit;
      expect(k.desen, KagitDeseni.cornell);
      expect(k.renk, KagitRengi.beyaz);
      await t.tap(dugme('Geri al'));
      await t.pump();
      expect(den(t).belge.sayfalar.single.kagit, ilk);
      await bitir(t, d);
    });
  });
}
