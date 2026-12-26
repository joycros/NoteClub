import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/cizim_denetimi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/kalem_hissi.dart';
import 'package:noteclub/cizim/kalem_izi.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/ogeler.dart';

import '../yardimci.dart';
import 'senaryo.dart';

/// Parmakla ya da (basinc verilirse) ekran kalemiyle çizilmiş çizgi. [hiz]:
/// milisaniyede ekran birimi.
Cizgi ciz(
  CizgiTuru tur,
  List<Offset> l, {
  double hiz = .5,
  double Function(double t)? basinc,
  double kalinlik = 6,
  double opaklik = 1,
  int renk = 7,
}) {
  final his = KalemHissi()..basla(basinc?.call(0));
  var n = <double>[l[0].dx, l[0].dy, his.basinc];
  for (var i = 1; i < l.length; i++) {
    final v = l[i] - l[i - 1];
    his.ilerle(
      tur,
      adim: v.distance,
      ms: v.distance / hiz,
      inis: v.dy,
      okunan: basinc?.call(i / (l.length - 1)),
    );
    n.addAll([l[i].dx, l[i].dy, his.basinc]);
  }
  if (basinc == null) n = uclariIncelt(n, tur, kalinlik);
  return Cizgi(
    tur: tur,
    renk: renk,
    kalinlik: kalinlik,
    opaklik: opaklik,
    noktalar: Float32List.fromList(n),
    gercek: gercekKalemler.contains(tur),
  );
}

List<Offset> duz(Offset a, Offset b, [int n = 40]) => [
  for (var i = 0; i <= n; i++) Offset.lerp(a, b, i / n)!,
];

/// Yatay çizginin [x] yerindeki kalınlığı; [y] çizginin ortası.
double en(Cizgi c, double x, double y) {
  var ust = 0.0, alt = 0.0;
  while (ust < 40 && c.cizim.yol.contains(Offset(x, y - ust))) {
    ust += .05;
  }
  while (alt < 40 && c.cizim.yol.contains(Offset(x, y + alt))) {
    alt += .05;
  }
  return ust + alt;
}

/// Dikey çizginin kalınlığı.
double enDikey(Cizgi c, double x, double y) {
  var s = 0.0, g = 0.0;
  while (s < 40 && c.cizim.yol.contains(Offset(x - s, y))) {
    s += .05;
  }
  while (g < 40 && c.cizim.yol.contains(Offset(x + g, y))) {
    g += .05;
  }
  return s + g;
}

/// Çizginin [o] noktasında üst üste gelen katların toplam koyuluğu.
double ton(Cizgi c, Offset o) {
  var kalan = 1.0;
  for (final k in c.katlar) {
    if (k.dolgu && k.yol.contains(o)) kalan *= 1 - k.ton;
  }
  return 1 - kalan;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(yaziTipleriniYukle);
  late Depo d;
  late ResimBellegi resimler;
  setUp(() async {
    d = await depoAc();
    resimler = ResimBellegi(d.dosyalar);
  });

  /// Kâğıdın resmi, nokta nokta. Beyaz kâğıda siyah.
  Future<({int en, ByteData b})> boya(
    List<Oge> l, {
    KagitRengi renk = KagitRengi.beyaz,
    double genislik = 1260,
  }) async {
    final i = await kagitResmi(
      CizimSayfa(
        id: 'a',
        ogeler: l,
        kagit: Kagit(desen: KagitDeseni.duz, renk: renk),
      ),
      resimler,
      en: genislik,
    );
    final b = (await i.toByteData())!;
    final s = (en: i.width, b: b);
    i.dispose();
    return s;
  }

  double parlak(({int en, ByteData b}) r, double x, double y) =>
      r.b.getUint8((y.round() * r.en + x.round()) * 4 + 1) / 255;

  tearDown(() => d.kapat());

  senaryo(
    'KL01',
    'Dolma kalemle parmakla aşağı ve yukarı çizilir',
    'Aşağı inen çizgi kalın, yukarı çıkan ince; uçları incelir, rengi hep koyu',
    () async {
      const a = Offset(50, 50), b = Offset(50, 250);
      final asagi = ciz(CizgiTuru.dolma, duz(a, b));
      final yukari = ciz(CizgiTuru.dolma, duz(b, a));
      expect(
        enDikey(asagi, 50, 150),
        greaterThan(enDikey(yukari, 50, 150) * 1.6),
      );
      expect(enDikey(asagi, 50, 51), lessThan(enDikey(asagi, 50, 150) * .75));
      expect(ton(yukari, const Offset(50, 150)), 1);
    },
  );

  senaryo(
    'KL02',
    'Fırçayla yavaş başlanıp hızla çekilir',
    'Baş sivri ve koyudur; hızlandıkça çizgi incelir ve rengi solar',
    () async {
      const tur = CizgiTuru.firca;
      final his = KalemHissi()..basla(null);
      var n = <double>[20, 50, .5];
      var x = 20.0;
      for (var i = 1; i <= 40; i++) {
        final adim = 1 + i * i * .02;
        x += adim;
        his.ilerle(tur, adim: adim, ms: 8);
        n.addAll([x, 50, his.basinc]);
      }
      n = uclariIncelt(n, tur, 8);
      final c = Cizgi(
        tur: tur,
        renk: 7,
        kalinlik: 8,
        noktalar: Float32List.fromList(n),
        gercek: true,
      );
      expect(en(c, 21, 50), lessThan(3));
      expect(ton(c, const Offset(21, 50)), 1);
      final orta = en(c, 60, 50), son = en(c, x - 60, 50);
      expect(orta, greaterThan(8));
      expect(son, lessThan(orta * .6));
      expect(ton(c, const Offset(60, 50)), 1);
      expect(ton(c, Offset(x - 60, 50)), inInclusiveRange(.35, .75));
    },
  );

  senaryo(
    'KL03',
    'Tükenmezle yavaş, hızlı, aşağı, yukarı çizilir',
    'Çizgi hep aynı kalınlıkta ve aynı koyulukta kalır',
    () async {
      const a = Offset(50, 50), b = Offset(50, 250);
      for (final (l, hiz) in [
        (duz(a, b), .1),
        (duz(a, b), 4.0),
        (duz(b, a), .5),
      ]) {
        final c = ciz(CizgiTuru.tukenmez, l, hiz: hiz);
        expect(c.cizim.dolgu, isFalse, reason: 'eni sabit, tek vuruş');
        expect(c.katlar.single.ton, 1);
      }
    },
  );

  senaryo(
    'KL04',
    'İki keçeli çizgi kesiştirilir; biri çok yavaş, biri hızlı çizilir',
    'Kesişen yer koyulaşır, tek geçiş biraz saydamdır; yavaş çizgi daha dolgun',
    () async {
      final x = ciz(
        CizgiTuru.keceli,
        duz(const Offset(50, 150), const Offset(250, 150)),
        kalinlik: 12,
        hiz: .1,
      );
      final y = ciz(
        CizgiTuru.keceli,
        duz(const Offset(150, 50), const Offset(150, 250)),
        kalinlik: 12,
        hiz: 2,
      );
      expect(en(x, 80, 150), greaterThan(enDikey(y, 150, 80) + .5));
      final r = await boya([x, y]);
      final tek = parlak(r, 80 * 3, 150 * 3), cift = parlak(r, 150 * 3, 450);
      expect(tek, greaterThan(cift + .03));
      expect(tek, lessThan(.35));
    },
  );

  senaryo(
    'KL05',
    'Kurşun kalemle çizilir, sonra ekran kalemiyle bastırarak çizilir',
    'Çizgi pütürlüdür, düz boya değildir; bastırınca koyulaşır, pek kalınlaşmaz',
    () async {
      Cizgi yap(double y, double p) => ciz(
        CizgiTuru.kursun,
        duz(Offset(40, y), Offset(380, y)),
        kalinlik: 6,
        opaklik: .8,
        basinc: (_) => p,
      );
      final hafif = yap(60, .15), orta = yap(120, .5), cok = yap(180, .95);
      final r = await boya([hafif, orta, cok]);
      (double, double) olc(double y) {
        final l = [
          for (var x = 180; x < 1080; x++) parlak(r, x.toDouble(), y * 3),
        ];
        final o = l.reduce((a, b) => a + b) / l.length;
        final v = l.map((e) => (e - o) * (e - o)).reduce((a, b) => a + b);
        return (o, math.sqrt(v / l.length));
      }

      final (o1, _) = olc(60);
      final (o2, s2) = olc(120);
      final (o3, _) = olc(180);
      expect(s2, greaterThan(.05), reason: 'pütür');
      expect(o1, greaterThan(o2 + .1));
      expect(o2, greaterThanOrEqualTo(o3 - .02));
      expect(en(cok, 200, 180), lessThan(en(hafif, 200, 60) * 1.4));
    },
  );

  senaryo(
    'KL06',
    'Kurşunla aynı yer bir ileri bir geri taranır',
    'Üst üste geçilen yer koyulaşır',
    () async {
      const a = Offset(60, 100), b = Offset(300, 100);
      final bir = ciz(CizgiTuru.kursun, duz(a, b), opaklik: .6);
      final uc = ciz(CizgiTuru.kursun, [
        ...duz(a, b),
        ...duz(b, a).skip(1),
        ...duz(a, b).skip(1),
      ], opaklik: .6);
      Future<double> ort(Cizgi c) async {
        final r = await boya([c]);
        var t = 0.0;
        for (var x = 300; x < 800; x++) {
          t += parlak(r, x.toDouble(), 300);
        }
        return t / 500;
      }

      expect(await ort(uc), lessThan(await ort(bir) - .1));
    },
  );

  senaryo(
    'KL07',
    'Ekran kalemi yazarken eğilir (45°), sonra gölge yapmak için yatırılır (75°)',
    'Yazarken bir şey değişmez; yatınca kurşun genişler ve açılır',
    () async {
      final dik = kursunEgimi(45 * math.pi / 180);
      final yatik = kursunEgimi(75 * math.pi / 180);
      expect(dik.en, 1);
      expect(dik.koyuluk, 1);
      expect(yatik.en, greaterThan(3));
      expect(yatik.koyuluk, lessThan(.6));
      expect(kursunEgimi(math.pi / 2), yatik);
    },
  );

  senaryo(
    'KL08',
    'Yeni kalemlerle çizilen kaydedilip okunur; v1.0.4 ten kalan çizgi de okunur',
    'Yenisi kendi iziyle, eskisi çizildiği günkü gibi görünür',
    () async {
      for (final t in CizgiTuru.values) {
        final c = ciz(t, duz(const Offset(10, 10), const Offset(90, 60)));
        final o = ogeleriOku(ogeleriYaz([c])).single as Cizgi;
        expect(o.gercek, gercekKalemler.contains(t), reason: '$t');
        expect(o.uc, 0);
        final eski = Cizgi(
          tur: t,
          renk: c.renk,
          kalinlik: c.kalinlik,
          noktalar: c.noktalar,
        );
        final e = ogeleriOku(ogeleriYaz([eski])).single as Cizgi;
        expect(e.gercek, isFalse);
        // Bayrak baytı v1.0.4'ün yazdığıyla aynı kalır.
        expect(ogeleriYaz([eski])[1 + 4 + 3], 0);
      }
      // Kaligrafinin döndürülmüş ucu yeni işaretle karışmaz.
      final k = Cizgi(
        tur: CizgiTuru.kaligrafi,
        renk: 0,
        kalinlik: 5,
        noktalar: Float32List.fromList([0, 0, .5, 9, 9, .5]),
        uc: math.pi / 64,
      );
      final o = ogeleriOku(ogeleriYaz([k])).single as Cizgi;
      expect(o.gercek, isFalse);
      expect(o.uc, closeTo(math.pi / 64, 1e-9));
    },
  );

  senaryo(
    'KL09',
    'Fırça çizgisinin ortası silinir, kalan parça döndürülüp büyütülür',
    'İki parça kalır, kesilen uç sivrilmez, kalem kendi izini korur',
    () async {
      final c = ciz(
        CizgiTuru.firca,
        duz(const Offset(20, 80), const Offset(320, 80)),
        kalinlik: 10,
      );
      final once = en(c, 120, 80);
      final l = c.sil(const Offset(170, 40), const Offset(170, 120), 8);
      expect(l, hasLength(2));
      expect(l.every((e) => e.gercek), isTrue);
      expect(en(l.first, 120, 80), closeTo(once, .2));
      final kesik = l.first.nokta(l.first.adet - 1).dx - .5;
      expect(en(l.first, kesik, 80), closeTo(once, .6));
      final b = l.last.donustur(
        Donusum.cevre(const Offset(200, 80), aci: 1, olcekX: 2),
      );
      expect(b.gercek, isTrue);
      expect(b.kalinlik, closeTo(20, .001));
      expect(b.katlar, isNotEmpty);
    },
  );

  senaryo(
    'KL10',
    'Her kalemle nokta, virgül ve çok kısa çizgi konur',
    'Hiçbiri kaybolmaz: "i"nin noktası ve "ç"nin çengeli görünür',
    () async {
      for (final t in [...gercekKalemler, CizgiTuru.kaligrafi]) {
        for (final l in [
          [const Offset(100, 100)],
          [const Offset(100, 100), const Offset(101, 101)],
          [
            const Offset(100, 98),
            const Offset(101, 100),
            const Offset(100, 103),
          ],
        ]) {
          final c = ciz(t, l, kalinlik: 4);
          final r = await boya([c]);
          var koyu = 0;
          for (var y = 280; y < 320; y++) {
            for (var x = 280; x < 320; x++) {
              if (parlak(r, x.toDouble(), y.toDouble()) < .8) koyu++;
            }
          }
          expect(koyu, greaterThan(20), reason: '$t ${l.length}');
        }
      }
    },
  );

  senaryo(
    'KL11',
    '"Çizgileri düzleştir" açıkken fırça ve dolma kalemle çizilir',
    'Çizgi dümdüz olur ama incelip kalınlaşması kaybolmaz',
    () async {
      final n = <double>[
        for (var i = 0; i <= 30; i++) ...[
          i * 8.0,
          20 * math.sin(i / 3),
          .2 + .5 * math.sin(math.pi * i / 30),
        ],
      ];
      final y = dumduz(n);
      expect(y.take(2), n.take(2));
      expect(y[y.length - 3], n[n.length - 3]);
      expect(y[y.length ~/ 3 ~/ 2 * 3 + 2], closeTo(.7, .05));
      for (var i = 0; i < y.length; i += 3) {
        final t = y[i] / 240;
        expect(y[i + 1], closeTo(n[n.length - 2] * t, .01));
      }
      // Basınç hiç değişmediyse iki nokta yeter.
      expect(dumduz([0, 0, .5, 5, 3, .5, 9, 0, .5]), hasLength(6));
    },
  );

  senaryo(
    'KL12',
    '3000 rastgele çizgi: her kalem, her hat, hızlı, yavaş, üst üste, geri dönen',
    'Hepsi çizilir; hiçbiri sınırından taşmaz, boş ya da bozuk çıkmaz',
    () async {
      final s = math.Random(5);
      for (var i = 0; i < 3000; i++) {
        final tur = gercekKalemler.elementAt(i % 5);
        final hat = HatTuru.values[i ~/ 5 % 4];
        final n = 1 + s.nextInt(40), kose = s.nextDouble() * 3;
        var p = Offset(s.nextDouble() * 400, s.nextDouble() * 500);
        var yon = s.nextDouble() * 6;
        final l = <double>[];
        for (var k = 0; k < n; k++) {
          l.addAll([p.dx, p.dy, s.nextInt(9) == 0 ? 0 : s.nextDouble()]);
          yon += (s.nextDouble() - .5) * kose;
          if (s.nextInt(12) == 0) yon += math.pi;
          if (s.nextInt(10) != 0) {
            p += Offset.fromDirection(yon, s.nextDouble() * 30);
          }
        }
        final c = Cizgi(
          tur: tur,
          hat: hat,
          renk: 7,
          kalinlik: .2 + s.nextDouble() * 20,
          noktalar: Float32List.fromList(l),
          gercek: true,
        );
        expect(c.katlar, isNotEmpty, reason: '$tur $hat $n');
        for (final k in c.katlar) {
          expect(k.ton, inInclusiveRange(0, 1));
          final b = k.yol.getBounds();
          expect(b.isFinite, isTrue);
          if (k.dolgu) {
            expect(
              c.sinir.inflate(1).expandToInclude(b),
              c.sinir.inflate(1),
              reason: '$tur $hat $n',
            );
          }
        }
        expect(c.katlar.length, lessThan(400));
      }
    },
  );

  senaryo(
    'KL13',
    'Kurşunla çizilmiş koyu kâğıt beyaza çevrilir, küçük resmi ve PDF resmi alınır',
    'Doku her renkte ve her boyda çıkar, çizgi kâğıtta görünür kalır',
    () async {
      final c = ciz(
        CizgiTuru.kursun,
        duz(const Offset(40, 100), const Offset(380, 100)),
        opaklik: .75,
      );
      for (final k in KagitRengi.values) {
        for (final g in [160.0, 1820.0]) {
          final r = await boya([c], renk: k, genislik: g);
          final o = g / 420, zemin = parlak(r, 5 * o, 5 * o);
          var fark = 0.0;
          for (var x = 60; x < 360; x++) {
            fark += (parlak(r, x * o, 100 * o) - zemin).abs();
          }
          expect(fark / 300, greaterThan(.2), reason: '${k.ad} $g');
        }
      }
    },
  );

  senaryo(
    'KL14',
    'Kâğıt dokusu hazır değilken kurşun çizgisi boyanır',
    'Çizgi yine görünür, düz renkle; doku gelince kendiliğinden yenilenir',
    () async {
      final c = ciz(
        CizgiTuru.kursun,
        duz(const Offset(10, 10), const Offset(90, 10)),
      );
      final k = ui.PictureRecorder();
      izCiz(Canvas(k), c, const Color(0xFF000000), null);
      final i = await k.endRecording().toImage(100, 20);
      final b = (await i.toByteData())!;
      expect(b.getUint8((10 * 100 + 50) * 4 + 3), greaterThan(200));
      i.dispose();
      final yeni = ResimBellegi(d.dosyalar);
      var haber = 0;
      yeni.addListener(() => haber++);
      const renk = Color(0xFF123456);
      expect(yeni.doku(renk), isNull);
      for (var q = 0; q < 100 && haber == 0; q++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(haber, 1);
      expect(yeni.doku(renk), isNotNull);
      yeni.dispose();
    },
  );

  senaryo(
    'KL15',
    'Tek kaldırışta çok uzun yazılır (6000 nokta)',
    'Kalemin ucu parmağın gerisinde kalmaz: iz bir karede hazırlanır',
    () async {
      final l = [
        for (var i = 0; i < 6000; i++)
          Offset(
            20 + (i % 600) * .6 + 5 * math.cos(i / 4),
            30 + (i ~/ 600) * 50 + 9 * math.sin(i / 4),
          ),
      ];
      for (final t in gercekKalemler) {
        ciz(t, l).katlar;
        final s = Stopwatch()..start();
        final c = ciz(t, l);
        expect(c.katlar, isNotEmpty);
        expect(s.elapsedMilliseconds, lessThan(400), reason: '$t');
      }
    },
  );

  group('ekranda', () {
    CizimDenetimi den(WidgetTester t) =>
        t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
    List<Cizgi> cizgiler(WidgetTester t) => [
      for (final s in den(t).belge.sayfalar) ...s.ogeler.cast<Cizgi>(),
    ];
    Future<void> ac(WidgetTester t) async {
      await t.uygulamayiAc(d);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çizim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya ekle'));
      await t.bekle();
      await t.bekle();
    }

    Future<void> bitir(WidgetTester t) async {
      await t.pump(const Duration(seconds: 3));
      await t.bekle();
      await t.pumpWidget(const Placeholder());
      await t.bekle();
    }

    Future<void> parmak(WidgetTester t, List<Offset> l, {int ms = 8}) async {
      final g = await t.startGesture(l.first);
      for (final (i, o) in l.skip(1).indexed) {
        await g.moveTo(o, timeStamp: Duration(milliseconds: (i + 1) * ms));
      }
      await g.up(timeStamp: Duration(milliseconds: l.length * ms));
      await t.pumpAndSettle();
    }

    ekranda(
      'KL16',
      'Altı kalem sırayla seçilir, her biriyle parmakla çizilir, çizim kapanıp açılır',
      'Her çizgi kendi kaleminin iziyle durur; kapanıp açılınca aynısı görünür',
      (t) async {
        await ac(t);
        const turler = [
          CizgiTuru.dolma,
          CizgiTuru.tukenmez,
          CizgiTuru.kursun,
          CizgiTuru.keceli,
          CizgiTuru.firca,
          CizgiTuru.kaligrafi,
        ];
        for (final (i, tur) in turler.indexed) {
          await t.tap(dugme('Kalem'));
          await t.pumpAndSettle();
          if (dugme(tur.ad).evaluate().isEmpty) {
            await t.tap(dugme('Kalem'));
            await t.pumpAndSettle();
          }
          await t.tap(dugme(tur.ad));
          await t.pumpAndSettle();
          await t.tap(dugme('Kalem'));
          await t.pumpAndSettle();
          await parmak(
            t,
            duz(Offset(90, 180 + i * 40), Offset(290, 200 + i * 40)),
          );
        }
        final l = cizgiler(t);
        expect(l.map((c) => c.tur), turler);
        for (final c in l) {
          expect(c.gercek, gercekKalemler.contains(c.tur));
          final o = ogeleriOku(ogeleriYaz([c])).single as Cizgi;
          expect(o.gercek, c.gercek);
          expect(
            o.cizim.yol.getBounds().center.dx,
            closeTo(c.cizim.yol.getBounds().center.dx, .2),
          );
        }
        await bitir(t);
      },
    );

    ekranda(
      'KL17',
      'Dolma kalemle parmakla aşağı, sonra yukarı çizilir',
      'İnen çizgi çıkandan belirgin kalın olur',
      (t) async {
        await ac(t);
        den(t).araclar.kalem = den(
          t,
        ).araclar.kalem.degistir(tur: CizgiTuru.dolma);
        await parmak(t, duz(const Offset(120, 200), const Offset(120, 400)));
        await parmak(t, duz(const Offset(220, 400), const Offset(220, 200)));
        final [a, b] = cizgiler(t);
        final orta = a.adet ~/ 2;
        expect(a.basinc(orta), greaterThan(b.basinc(b.adet ~/ 2) + .3));
        await bitir(t);
      },
    );

    ekranda(
      'KL18',
      'Ekran kalemiyle fırça: hafif değilir, bastırılır, kaldırılır',
      'Kalınlık gerçek basınçtan gelir; uçlara ayrıca dokunulmaz',
      (t) async {
        await ac(t);
        den(t).araclar.kalem = den(
          t,
        ).araclar.kalem.degistir(tur: CizgiTuru.firca);
        final g = await t.createGesture(kind: ui.PointerDeviceKind.stylus);
        PointerEvent olay(int i) => i == 0
            ? PointerDownEvent(
                pointer: 9,
                kind: ui.PointerDeviceKind.stylus,
                position: const Offset(100, 300),
                pressure: .1,
                pressureMin: 0,
                tilt: .6,
              )
            : PointerMoveEvent(
                pointer: 9,
                kind: ui.PointerDeviceKind.stylus,
                timeStamp: Duration(milliseconds: i * 8),
                position: Offset(100.0 + i * 5, 300),
                pressure: i < 20 ? .1 + i * .04 : .9 - (i - 20) * .04,
                pressureMin: 0,
                tilt: .6,
              );
        for (var i = 0; i < 40; i++) {
          await t.sendEventToBinding(olay(i));
        }
        await t.sendEventToBinding(
          const PointerUpEvent(
            pointer: 9,
            kind: ui.PointerDeviceKind.stylus,
            position: Offset(295, 300),
          ),
        );
        await g.removePointer();
        await t.pumpAndSettle();
        final c = cizgiler(t).single;
        expect(c.basinc(0), closeTo(.1, .01));
        final cok = [
          for (var i = 0; i < c.adet; i++) c.basinc(i),
        ].reduce(math.max);
        expect(cok, greaterThan(.75));
        expect(c.basinc(c.adet - 1), lessThan(.35));
        await bitir(t);
      },
    );

    ekranda(
      'KL19',
      'Kurşun ekran kalemiyle yatık değdirilip çizilir, sonra dik tutulur',
      'Yatık çizgi geniş ve açık; dik çizgi panelde seçilen kalınlıkta',
      (t) async {
        await ac(t);
        den(t).araclar.kalem = den(
          t,
        ).araclar.kalem.degistir(tur: CizgiTuru.kursun, opaklik: 80);
        Future<void> kalem(double y, double egim, int no) async {
          await t.sendEventToBinding(
            PointerDownEvent(
              pointer: no,
              kind: ui.PointerDeviceKind.stylus,
              position: Offset(100, y),
              pressure: .5,
              pressureMin: 0,
              tilt: egim,
            ),
          );
          for (var i = 1; i < 20; i++) {
            await t.sendEventToBinding(
              PointerMoveEvent(
                pointer: no,
                kind: ui.PointerDeviceKind.stylus,
                timeStamp: Duration(milliseconds: i * 8),
                position: Offset(100.0 + i * 6, y),
                pressure: .5,
                pressureMin: 0,
                tilt: egim,
              ),
            );
          }
          await t.sendEventToBinding(
            PointerUpEvent(
              pointer: no,
              kind: ui.PointerDeviceKind.stylus,
              position: Offset(214, y),
            ),
          );
          await t.pumpAndSettle();
        }

        await kalem(250, 1.3, 21);
        await kalem(350, .6, 22);
        final [yatik, dik] = cizgiler(t);
        expect(yatik.kalinlik, greaterThan(dik.kalinlik * 3));
        expect(yatik.opaklik, closeTo(.4, .02));
        expect(dik.opaklik, closeTo(.8, .001));
        await bitir(t);
      },
    );

    ekranda(
      'KL20',
      'Fırçayla çizilir, geri alınır, yinelenir, rengi "Stili değiştir" ile değişir',
      'Çizgi aynı izle geri gelir, yalnız rengi ve kalınlığı değişir',
      (t) async {
        await ac(t);
        final a = den(t).araclar;
        a.kalem = a.kalem.degistir(tur: CizgiTuru.firca, renk: 0);
        await parmak(t, duz(const Offset(100, 250), const Offset(280, 280)));
        final ilk = cizgiler(t).single;
        await t.tap(dugme('Geri al'));
        await t.pumpAndSettle();
        expect(cizgiler(t), isEmpty);
        await t.tap(dugme('Yinele'));
        await t.pumpAndSettle();
        expect(identical(cizgiler(t).single, ilk), isTrue);
        final y = ilk.kopya(renk: 4, kalinlik: 9);
        expect(y.gercek, isTrue);
        expect(y.noktalar, ilk.noktalar);
        await bitir(t);
      },
    );
  });
}
