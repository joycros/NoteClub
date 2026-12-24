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
import 'package:noteclub/veri/modeller.dart';

import '../cizim_test.dart' show cizgi, denetim, duz;
import '../yardimci.dart';
import 'senaryo.dart';

/// Belgenin yazıya dökülmüş hali; iki belge aynı mı diye bakılır.
String resim(CizimBelgesi b) => [
  b.yapi(),
  for (final s in b.sayfalar) '${s.id}:${ogeleriYaz(s.ogeler)}',
].join('\n');

CizimBelgesi diskten(CizimBelgesi b) => CizimBelgesi.oku(b.yapi(), {
  for (final s in b.sayfalar) s.id: ogeleriYaz(s.ogeler),
}, yoksa: const Kagit());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Cizgi yatay(double y, {CizgiTuru tur = CizgiTuru.tukenmez}) =>
      cizgi(duz(Offset(50, y), Offset(350, y)), tur: tur);

  group('araçlar', () {
    senaryo(
      'Ç01',
      '120 çizgi çizilip 130 kez geri alınır, 130 kez yinelenir',
      'En çok 100 adım geri gider, yinelenince hepsi döner',
      () async {
        final d = denetim();
        for (var i = 0; i < 120; i++) {
          d.ogeEkle('a', [yatay(i * 4)]);
        }
        for (var i = 0; i < 130; i++) {
          d.geriAl();
        }
        expect(d.belge.sayfalar.first.ogeler, hasLength(20));
        for (var i = 0; i < 130; i++) {
          d.yinele();
        }
        expect(d.belge.sayfalar.first.ogeler, hasLength(120));
      },
    );

    senaryo(
      'Ç02',
      'Geri alınıp yeni çizgi çizilir, sonra Yinele ye basılır',
      'Eski çizgi dönmez, yeni çizgi durur',
      () async {
        final d = denetim();
        d.ogeEkle('a', [yatay(10)]);
        d.geriAl();
        d.ogeEkle('a', [yatay(99)]);
        expect(d.ileriVar, isFalse);
        d.yinele();
        expect(
          d.belge.sayfalar.first.ogeler.single.sinir.center.dy,
          closeTo(99, .5),
        );
      },
    );

    senaryo(
      'Ç03',
      'Alan silgisiyle uzun çizginin 3 ayrı yeri silinir',
      '4 parça kalır, geri alınca tek çizgi olur',
      () async {
        final d = denetim([yatay(100)])..araclar.alanSilgisi = true;
        for (final x in [120.0, 200.0, 280.0]) {
          d
            ..isBasla()
            ..silgi('a', Offset(x, 80), Offset(x, 120), 8)
            ..isBitir();
        }
        expect(d.belge.sayfalar.first.ogeler, hasLength(4));
        for (var i = 0; i < 3; i++) {
          d.geriAl();
        }
        expect(d.belge.sayfalar.first.ogeler, hasLength(1));
      },
    );

    senaryo(
      'Ç04',
      'Silgi sayfanın bir ucundan ötekine çok hızlı geçirilir',
      'Aradaki 40 çizginin hepsi silinir, atlanan olmaz',
      () async {
        final d = denetim([
          for (var i = 0; i < 40; i++)
            cizgi(duz(Offset(20.0 + i * 9, 80), Offset(20.0 + i * 9, 120))),
        ]);
        d
          ..isBasla()
          ..silgi('a', const Offset(0, 100), const Offset(420, 100), 6)
          ..isBitir();
        expect(d.belge.sayfalar.first.ogeler, isEmpty);
      },
    );

    senaryo(
      'Ç05',
      'Seçim kesilir, başka kâğıda yapıştırılır, iki kez geri alınır',
      'Çizgi ilk yerine döner, iki yerde birden durmaz',
      () async {
        final d = denetim([yatay(100)]);
        final ilk = resim(d.belge);
        d
          ..sec('a', d.belge.sayfalar.first.ogeler)
          ..kes();
        expect(d.belge.sayfalar.first.ogeler, isEmpty);
        d.yapistir();
        d
          ..geriAl()
          ..geriAl();
        expect(resim(d.belge), ilk);
      },
    );

    senaryo(
      'Ç06',
      'Seçim kâğıdın çok dışına sürüklenip bırakılır',
      'Çizgi kaybolmaz, geri alınca yerine gelir',
      () async {
        final d = denetim([yatay(100)]);
        final ilk = resim(d.belge);
        d
          ..sec('a', d.belge.sayfalar.first.ogeler)
          ..gecici = Donusum.tasi(const Offset(5000, -5000))
          ..geciciyiYaz();
        expect(d.belge.sayfalar.expand((s) => s.ogeler), hasLength(1));
        d.geriAl();
        expect(resim(d.belge), ilk);
      },
    );

    senaryo(
      'Ç07',
      'Kopyalanan sayfadaki çizgi silinir',
      'Asıl sayfadaki aynı çizgi durur',
      () async {
        final d = denetim([yatay(100)])..sayfaKopyala(0);
        final k = d.belge.sayfalar[1];
        d
          ..sec(k.id, k.ogeler)
          ..seciliyiSil();
        expect(d.belge.sayfalar[0].ogeler, hasLength(1));
        expect(d.belge.sayfalar[1].ogeler, isEmpty);
      },
    );

    senaryo(
      'Ç08',
      'Seçim varken geri alınır, sonra Sil denir',
      'Seçim bırakılmıştır, yanlış bir şey silinmez',
      () async {
        final d = denetim([yatay(50)]);
        d
          ..ogeEkle('a', [yatay(100)])
          ..sec('a', [d.belge.sayfalar.first.ogeler.last])
          ..geriAl()
          ..seciliyiSil();
        expect(d.belge.sayfalar.first.ogeler, hasLength(1));
      },
    );

    senaryo(
      'Ç09',
      'Boş yere kement çizilir, sonra Kopyala ve Yapıştır denir',
      'Hiçbir şey eklenmez, hata çıkmaz',
      () async {
        CizimDenetimi.pano = const [];
        final d = denetim([yatay(50)]);
        d
          ..sec('a', d.kementte('a', duz(Offset.zero, const Offset(5, 5))))
          ..kopyala()
          ..yapistir();
        expect(d.belge.sayfalar.first.ogeler, hasLength(1));
        expect(d.geriVar, isFalse);
      },
    );

    senaryo(
      'Ç10',
      '25 sayfa eklenir, son sayfa en başa taşınır, hepsi tek tek silinir',
      'Sıra doğru kalır, sonunda bir boş sayfa durur',
      () async {
        final d = denetim();
        while (d.belge.sayfalar.length < 25) {
          d.sayfaEkle(sonra: d.belge.sayfalar.length - 1);
        }
        final son = d.belge.sayfalar.last.id;
        d.sayfaTasi(24, 0);
        expect(d.belge.sayfalar.first.id, son);
        for (var i = 0; i < 40; i++) {
          d.sayfaSil(0);
        }
        expect(d.belge.sayfalar.single.bos, isTrue);
      },
    );

    senaryo(
      'Ç11',
      '12 kâğıt deseninin her biri 3 aralık ve bütün renklerle denenir',
      'Hepsi kapanıp açılınca aynı döner',
      () async {
        for (final de in KagitDeseni.values) {
          for (final r in KagitRengi.values) {
            for (final a in Aralik.values) {
              final k = Kagit(desen: de, renk: r, aralik: a);
              expect(diskten(CizimBelgesi.yeni(k)).sayfalar.single.kagit, k);
            }
          }
        }
      },
    );

    senaryo(
      'Ç12',
      'Seçim 0 a yakın küçültülür, sonra 1000 kat büyütülür',
      'Çizgi bozulmaz, kayıttan okunur',
      () async {
        final d = denetim([yatay(100)]);
        for (final k in [.001, 1000.0]) {
          d
            ..sec('a', d.belge.sayfalar.first.ogeler)
            ..gecici = Donusum.cevre(const Offset(200, 100), olcekX: k)
            ..geciciyiYaz();
        }
        final o = diskten(d.belge).sayfalar.first.ogeler.single;
        expect(o.sinir.isFinite, isTrue);
        expect(o.sinir.width, greaterThan(100));
      },
    );

    senaryo(
      'Ç13',
      '20.000 noktalı tek çizgi çizilir (elini hiç kaldırmadan)',
      'Kaydedilir, okunur, silgi yarım saniyeden kısa sürer',
      () async {
        final d = denetim([
          cizgi([
            for (var i = 0; i < 20000; i++)
              Offset(
                210 + 150 * math.sin(i / 90),
                300 + 200 * math.cos(i / 70),
              ),
          ]),
        ])..araclar.alanSilgisi = true;
        final s = Stopwatch()..start();
        d.silgi('a', const Offset(200, 100), const Offset(210, 110), 8);
        expect(s.elapsedMilliseconds, lessThan(500));
        final o = diskten(d.belge).sayfalar.first.ogeler;
        expect(o.length, d.belge.sayfalar.first.ogeler.length);
      },
    );

    senaryo(
      'Ç14',
      'Araç ayarı kaydı bozulur (yazılar yerine saçma değerler)',
      'Araçlar baştaki ayarlarla açılır',
      () async {
        final d = await depoAc();
        for (final x in ['', '{', '[]', '{"kalem":7}', '{"kalem":{"t":"x"}}']) {
          await d.ayarYaz('cizim_araclari', x);
          final a = AracAyarlari.oku(d);
          expect(a.kalem.kalinlik, inInclusiveRange(1, 100));
          expect(a.arac, Arac.kalem);
        }
        await d.kapat();
      },
    );

    senaryo(
      'Ç15',
      'Kayıt sırasında bir çizim kâğıdının verisi yarıda kesilmiş bulunur',
      'Öteki kâğıtlar eksiksiz açılır',
      () async {
        final d = denetim([yatay(10), yatay(20)]);
        d.ogeEkle('b', [yatay(30)]);
        final a = ogeleriYaz(d.belge.sayfalar[0].ogeler);
        for (var n = 0; n < a.length; n += 7) {
          final y = CizimBelgesi.oku(d.belge.yapi(), {
            'a': Uint8List.sublistView(a, 0, n),
            'b': ogeleriYaz(d.belge.sayfalar[1].ogeler),
          }, yoksa: const Kagit());
          expect(y.sayfalar[1].ogeler, hasLength(1));
          expect(y.sayfalar[0].ogeler.length, lessThan(2));
        }
      },
    );
  });

  group('rastgele', () {
    for (var tohum = 1; tohum <= 20; tohum++) {
      senaryo(
        'ÇR${'$tohum'.padLeft(2, '0')}',
        'Karışık 80 çizim işlemi: çiz, sil, seç, taşı, döndür, kes, yapıştır, '
            'sayfa ekle, taşı, kopyala, kâğıt değiştir (dizi $tohum)',
        'Hepsi geri alınınca baştaki, yinelenince sondaki çizim çıkar; '
            'kaydedilip okunan aynıdır',
        () async {
          final r = math.Random(tohum);
          CizimDenetimi.pano = const [];
          final d = denetim();
          final ilk = resim(d.belge);
          Offset n() => Offset(r.nextDouble() * 420, r.nextDouble() * 594);
          for (var i = 0; i < 80; i++) {
            final l = d.belge.sayfalar, j = r.nextInt(l.length), s = l[j];
            switch (r.nextInt(12)) {
              case 0 || 1 || 2:
                d.ogeEkle(s.id, [
                  cizgi(
                    duz(n(), n(), 2 + r.nextInt(30)),
                    tur: CizgiTuru.values[r.nextInt(7)],
                    hat: HatTuru.values[r.nextInt(4)],
                  ),
                ]);
              case 3:
                d.araclar.alanSilgisi = r.nextBool();
                d
                  ..isBasla()
                  ..silgi(s.id, n(), n(), 12)
                  ..silgi(s.id, n(), n(), 12)
                  ..isBitir();
              case 4 || 5:
                d.sec(s.id, s.ogeler.where((_) => r.nextBool()).toList());
                d
                  ..gecici = Donusum.cevre(
                    n(),
                    aci: r.nextDouble() * 6,
                    olcekX: .5 + r.nextDouble(),
                    tasi: Offset(0, r.nextInt(900) - 450),
                  )
                  ..geciciyiYaz();
              case 6:
                d.sec(s.id, s.ogeler.where((_) => r.nextBool()).toList());
                r.nextBool() ? d.kes() : d.kopyala();
              case 7:
                if (CizimDenetimi.pano.length < 30) d.yapistir();
              case 8:
                d.sayfaEkle(sonra: j);
              case 9:
                d.sayfaTasi(j, r.nextInt(l.length));
              case 10:
                r.nextBool() ? d.sayfaSil(j) : d.sayfaKopyala(j);
              case 11:
                d.kagitYaz(j, Kagit(desen: KagitDeseni.values[r.nextInt(12)]));
            }
            expect(
              d.belge.sayfalar.map((s) => s.id).toSet(),
              hasLength(d.belge.sayfalar.length),
            );
          }
          final son = resim(d.belge);
          expect(resim(diskten(d.belge)), son);
          while (d.geriVar) {
            d.geriAl();
          }
          expect(resim(d.belge), ilk);
          while (d.ileriVar) {
            d.yinele();
          }
          expect(resim(d.belge), son);
        },
      );
    }
  });

  group('ekranda', () {
    setUpAll(yaziTipleriniYukle);
    late Depo d;

    Future<void> ac(WidgetTester t) async {
      d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çizim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kişisel kitaplığı'));
      await t.bekle();
      await t.bekle();
    }

    CizimDenetimi den(WidgetTester t) =>
        t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
    List<Oge> ogeler(WidgetTester t) => [
      for (final s in den(t).belge.sayfalar) ...s.ogeler,
    ];

    Future<void> surukle(
      WidgetTester t,
      List<Offset> l, {
      PointerDeviceKind tur = PointerDeviceKind.touch,
    }) async {
      final g = await t.startGesture(l.first, kind: tur);
      for (final o in l.skip(1)) {
        await g.moveTo(o);
        await t.pump(const Duration(milliseconds: 8));
      }
      await g.up();
      await t.pump();
    }

    Future<void> kapatAc(WidgetTester t) async {
      await t.pump(const Duration(seconds: 1));
      await t.bekle();
      await t.tap(dugme('Geri'));
      await t.bekle();
      await t.bekle();
      await t.tap(find.text('Adsız çizim').first);
      await t.bekle();
      await t.bekle();
    }

    Future<void> bitir(WidgetTester t) async {
      await t.pump(const Duration(seconds: 3));
      await t.bekle();
      await t.pumpWidget(const Placeholder());
      await t.bekle();
      await t.runAsync(d.kapat);
    }

    for (final (i, tur) in CizgiTuru.values.take(7).indexed) {
      ekranda(
        'Ç${16 + i}',
        '${tur.ad} seçilip çizilir, çizim kapatılıp açılır',
        'Çizgi aynı kalemle, aynı yerde döner',
        (t) async {
          await ac(t);
          final a = den(t).araclar;
          if (tur.fosforlu) {
            a.fosforlu = a.fosforlu.degistir(tur: tur);
            den(t).aracSec(Arac.fosforlu);
          } else {
            a.kalem = a.kalem.degistir(tur: tur);
          }
          den(t).ayarDegisti();
          await t.pump();
          await surukle(t, duz(const Offset(80, 220), const Offset(300, 330)));
          final once = ogeler(t).single as Cizgi;
          expect(once.tur, tur);
          await kapatAc(t);
          final sonra = ogeler(t).single as Cizgi;
          expect(sonra.tur, tur);
          expect(ogeleriYaz([sonra]), ogeleriYaz([once]));
          await bitir(t);
        },
      );
    }

    for (final (i, s) in SekilTuru.values.indexed) {
      ekranda(
        'Ç${23 + i}',
        'Şekil aracıyla ${s.ad.toLowerCase()} çizilir',
        'Sürüklenen alan kadar tek bir şekil oluşur, geri alınca gider',
        (t) async {
          await ac(t);
          den(t).araclar.sekil = s;
          den(t).aracSec(Arac.sekil);
          await t.pump();
          await surukle(t, duz(const Offset(100, 220), const Offset(280, 360)));
          final o = ogeler(t).single as Cizgi;
          expect(o.tur, CizgiTuru.sekil);
          expect(o.sinir.width, greaterThan(100));
          await t.tap(dugme('Geri al'));
          await t.pump();
          expect(ogeler(t), isEmpty);
          await bitir(t);
        },
      );
    }

    ekranda(
      'Ç28',
      'Çizerken telefon çalar, uygulama arka plana gider',
      'O ana kadarki çizim kaydolur, dönünce çizmeye devam edilir',
      (t) async {
        await ac(t);
        await surukle(t, duz(const Offset(80, 220), const Offset(300, 330)));
        final g = await t.startGesture(const Offset(100, 400));
        await g.moveTo(const Offset(200, 420));
        await t.pump();
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
        await g.cancel();
        await t.bekle();
        await t.bekle();
        final k = await t.runAsync(() => d.cizimOku(d.sayfalar.single.id));
        final b = CizimBelgesi.oku(k!.yapi, k.kagitlar, yoksa: const Kagit());
        expect(b.sayfalar.first.ogeler, isNotEmpty);
        for (final s in [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
        await t.pump();
        final n = ogeler(t).length;
        await surukle(t, duz(const Offset(80, 260), const Offset(300, 380)));
        expect(ogeler(t), hasLength(n + 1));
        await bitir(t);
      },
    );

    ekranda(
      'Ç29',
      '15 çizgi ard arda, hiç beklemeden çizilip hemen geri çıkılır',
      'Hepsi kaydolur',
      (t) async {
        await ac(t);
        for (var i = 0; i < 15; i++) {
          await surukle(
            t,
            duz(Offset(80, 200.0 + i * 20), Offset(300, 200.0 + i * 20), 4),
          );
        }
        await t.tap(dugme('Geri'));
        await t.bekle();
        await t.bekle();
        await t.tap(find.text('Adsız çizim').first);
        await t.bekle();
        await t.bekle();
        expect(ogeler(t), hasLength(15));
        await bitir(t);
      },
    );

    ekranda(
      'Ç30',
      'Hep silinip boşaltılan çizimden çıkılır',
      'Boş çizim listede kalmaz, hata çıkmaz',
      (t) async {
        await ac(t);
        await surukle(t, duz(const Offset(80, 220), const Offset(300, 330)));
        await t.tap(dugme('Geri al'));
        await t.pump(const Duration(seconds: 1));
        await t.bekle();
        await t.tap(dugme('Geri'));
        await t.bekle();
        await t.bekle();
        expect(d.sayfalar, isEmpty);
        expect(find.byType(CizimAlani), findsNothing);
        await bitir(t);
      },
    );

    ekranda(
      'Ç31',
      'Üç parmakla dokunulur, biri kaldırılır, ötekiler sürüklenir',
      'Çizgi oluşmaz, sayfa kayıp gitmez',
      (t) async {
        await ac(t);
        final l = [
          for (final (i, o) in const [
            Offset(100, 300),
            Offset(200, 320),
            Offset(300, 300),
          ].indexed)
            await t.startGesture(o, pointer: 20 + i),
        ];
        await t.pump(const Duration(milliseconds: 16));
        await l[2].up();
        for (var i = 0; i < 10; i++) {
          await l[0].moveBy(const Offset(-3, 4));
          await l[1].moveBy(const Offset(6, 4));
          await t.pump(const Duration(milliseconds: 16));
        }
        await l[0].up();
        await l[1].up();
        await t.pump(const Duration(seconds: 1));
        expect(ogeler(t), isEmpty);
        expect(den(t).gorunum.yerler, isNotEmpty);
        await bitir(t);
      },
    );

    ekranda(
      'Ç32',
      'Kalemle çizilirken avuç içi ekrana değer ve kalkar',
      'Yalnız kalemin çizgisi kalır, bölünmez',
      (t) async {
        await ac(t);
        final k = await t.startGesture(
          const Offset(100, 250),
          kind: PointerDeviceKind.stylus,
          pointer: 31,
        );
        await k.moveTo(const Offset(140, 260));
        await t.pump();
        final a = await t.startGesture(const Offset(300, 500), pointer: 32);
        await k.moveTo(const Offset(200, 280));
        await a.moveTo(const Offset(310, 520));
        await t.pump();
        await a.up();
        await k.moveTo(const Offset(260, 300));
        await t.pump();
        await k.up();
        await t.pump(const Duration(milliseconds: 500));
        expect(ogeler(t), hasLength(1));
        expect(ogeler(t).single.sinir.width, greaterThan(120));
        await bitir(t);
      },
    );
  });
}
