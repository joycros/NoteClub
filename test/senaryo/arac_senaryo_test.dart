import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_araclari.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_denetimi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/cizgi_yolu.dart';
import 'package:noteclub/cizim/damlalik.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/metin_bandi.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/ogeler.dart';
import 'package:noteclub/cizim/palet.dart';
import 'package:noteclub/cizim/serit_duzeni.dart';
import 'package:noteclub/ortak/parcalar.dart';

import '../cizim_test.dart' show cizgi, duz;
import '../yardimci.dart';
import 'senaryo.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  late Depo d;

  Future<void> ac(WidgetTester t) async {
    d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await t.tap(dugme('Ekle'));
    await t.pumpAndSettle();
    await t.tap(dugme('Çizim'));
    await t.pumpAndSettle();
    await t.tap(dugme('Buraya ekle'));
    await t.bekle();
    await t.bekle();
  }

  CizimDenetimi den(WidgetTester t) =>
      t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
  List<Oge> ogeler(WidgetTester t) => [
    for (final s in den(t).belge.sayfalar) ...s.ogeler,
  ];

  Future<void> surukle(WidgetTester t, List<Offset> l) async {
    final g = await t.startGesture(l.first);
    for (final o in l.skip(1)) {
      await g.moveTo(o);
      await t.pump(const Duration(milliseconds: 8));
    }
    await g.up();
    await t.pumpAndSettle();
  }

  Future<void> bas(WidgetTester t, Pattern ad) async {
    await t.ensureVisible(dugme(ad).first);
    await t.pumpAndSettle();
    await t.tap(dugme(ad).first);
    await t.pumpAndSettle();
  }

  Future<void> bitir(WidgetTester t) async {
    await t.pump(const Duration(seconds: 3));
    await t.bekle();
    await t.pumpWidget(const Placeholder());
    await t.bekle();
    await t.runAsync(d.kapat);
  }

  senaryo(
    'AR01',
    'Kaligrafi kalemiyle yatay ve dikey çizgi çizilir',
    'Ucu eğik kalem gibi: iki yönde kalınlık farklıdır, çizgi kopmaz',
    () async {
      double alan(Cizgi c) {
        final y = cizgiYolu(c);
        expect(y.dolgu, isTrue);
        final b = y.yol.getBounds();
        return b.width < b.height ? b.width : b.height;
      }

      final yatay = alan(
        cizgi(
          duz(const Offset(0, 50), const Offset(200, 50)),
          tur: CizgiTuru.kaligrafi,
          kalinlik: 12,
        ),
      );
      final capraz = cizgiYolu(
        cizgi(
          duz(Offset.zero, const Offset(150, -150)),
          tur: CizgiTuru.kaligrafi,
          kalinlik: 12,
        ),
      ).yol;
      expect(yatay, greaterThan(2));
      expect(capraz.contains(const Offset(75, -75)), isTrue);
      // Tek nokta da görünür.
      final nokta = cizgiYolu(
        cizgi([const Offset(5, 5)], tur: CizgiTuru.kaligrafi, kalinlik: 12),
      ).yol.getBounds();
      expect(nokta.longestSide, greaterThan(3));
    },
  );

  senaryo(
    'AR02',
    'Kaligrafi çizgisi bütün hat türleriyle kaydedilip okunur',
    'Aynı kalem, aynı hat, aynı yer döner',
    () async {
      for (final h in HatTuru.values) {
        final c = cizgi(
          duz(const Offset(10, 10), const Offset(90, 40)),
          tur: CizgiTuru.kaligrafi,
          hat: h,
        );
        final o = ogeleriOku(ogeleriYaz([c])).single as Cizgi;
        expect(o.tur, CizgiTuru.kaligrafi);
        expect(o.hat, h);
        expect(o.sinir.center.dx, closeTo(c.sinir.center.dx, .5));
      }
    },
  );

  ekranda(
    'AR03',
    'Kurşun kalemin koyuluğu %30 yapılır, çizilir, sonra tükenmeze dönülür',
    'Kurşun kalem açık renk yazar, tükenmez tam koyu kalır',
    (t) async {
      await ac(t);
      final a = den(t).araclar;
      a.kalem = a.kalem.degistir(tur: CizgiTuru.kursun, opaklik: 30);
      await surukle(t, duz(const Offset(100, 200), const Offset(250, 260)));
      a.kalem = a.kalem.degistir(tur: CizgiTuru.tukenmez);
      await surukle(t, duz(const Offset(100, 300), const Offset(250, 360)));
      final l = ogeler(t).cast<Cizgi>();
      expect(l.first.opaklik, closeTo(.3, .001));
      expect(l.last.opaklik, 1);
      await bitir(t);
    },
  );

  senaryo(
    'AR04',
    'v1.0.1 de kaydedilmiş kalem ayarıyla (koyuluğu olmayan) açılır',
    'Kalem aynı kalır; koyuluk ilk haline gelir, 100 e takılmaz',
    () async {
      final eski = {'t': 'kursun', 'w': 33, 'r': 2, 'o': 100, 'h': 'duz'};
      final k = KalemAyari.oku(eski, AracAyarlari().kalem);
      expect(k.tur, CizgiTuru.kursun);
      expect(k.kalinlik, 33);
      expect(k.opaklik, 75);
      expect(KalemAyari.oku({...eski, 'o': 100, 'y': 1}, k).opaklik, 100);
    },
  );

  ekranda(
    'AR05',
    'Altı ayrı renkle çizilir, çizim kapatılıp başka çizim açılır',
    'Son renkler ilk sayfada en yeniden eskiye durur, en çok yedi tanedir',
    (t) async {
      await ac(t);
      final a = den(t).araclar;
      for (var i = 0; i < 9; i++) {
        renkKullanildi(a, 0xFF000000 + i);
      }
      renkKullanildi(a, 0xFF000005);
      expect(a.sonRenkler, hasLength(7));
      expect(a.sonRenkler.first, 0xFF000005);
      expect(a.sonRenkler.toSet(), hasLength(7));
      await t.runAsync(() => a.yaz(d));
      expect(AracAyarlari.oku(d).sonRenkler, a.sonRenkler);
      await bitir(t);
    },
  );

  ekranda(
    'AR06',
    'Kalem kutusunda renkler yana kaydırılır, son sayfadan renk seçilir, '
        'çizilir',
    'Çizgi seçilen renkte olur; renk "son kullanılanlar" sayfasına geçer',
    (t) async {
      await ac(t);
      await bas(t, 'Kalem');
      for (var i = 0; i < 3; i++) {
        await t.fling(find.byType(RenkSirasi), const Offset(-200, 0), 900);
        await t.pumpAndSettle();
      }
      final f = find.descendant(
        of: find.byType(RenkSirasi),
        matching: dugme(RegExp('^Renk: ')),
      );
      final ad = t.widget<Dokun>(f.hitTestable().at(2)).etiket;
      await t.tap(f.hitTestable().at(2));
      await t.pumpAndSettle();
      final c = den(t).araclar.kalem.renk;
      expect('Renk: ${renkAdi(c)}', ad);
      expect(den(t).araclar.sonRenkler.first, c);
      await surukle(t, duz(const Offset(100, 200), const Offset(250, 260)));
      await surukle(t, duz(const Offset(100, 220), const Offset(250, 280)));
      expect((ogeler(t).last as Cizgi).renk, c);
      await bitir(t);
    },
  );

  ekranda(
    'AR07',
    'Damlalıkla kâğıttaki mavi çizginin üstüne basılıp parmak kaldırılır',
    'Kalemin rengi o mavi olur, kâğıda çizgi eklenmez',
    (t) async {
      await ac(t);
      final den_ = den(t), a = den_.araclar;
      a.kalem = a.kalem.degistir(renk: 0xFF2D6CDF, kalinlik: 100);
      await surukle(t, duz(const Offset(80, 300), const Offset(300, 300)));
      a.kalem = a.kalem.degistir(renk: 0);
      await bas(t, 'Kalem');
      await t.fling(find.byType(RenkSirasi), const Offset(200, 0), 900);
      await t.pumpAndSettle();
      await t.tap(dugme('Kâğıttan renk al'));
      await t.pumpAndSettle();
      await t.bekle(150);
      final n = ogeler(t).length;
      final g = await t.startGesture(const Offset(120, 420));
      await t.pump();
      await g.moveTo(const Offset(190, 300));
      await t.pump();
      await g.up();
      await t.bekle();
      expect(den_.araclar.kalem.renk, 0xFF2D6CDF);
      expect(ogeler(t), hasLength(n));
      await bitir(t);
    },
  );

  senaryo(
    'AR08',
    'Damlalıkla uygulamanın kendi rengi alınır (her kâğıt renginde)',
    'Sıradan bir renk değil, o mürekkep seçilir; kâğıt rengi değişince '
        'okunur kalır',
    () async {
      for (final k in KagitRengi.values) {
        for (var i = 0; i < Murekkep.adlar.length; i++) {
          final r = taninanRenk(Murekkep.kagitta(i, k), k);
          expect(
            Murekkep.kagitta(r, k).toARGB32(),
            Murekkep.kagitta(i, k).toARGB32(),
          );
          expect(Murekkep.ozel(r), isFalse);
        }
        expect(taninanRenk(const Color(0xFF123456), k), 0xFF123456);
      }
    },
  );

  senaryo(
    'AR09',
    'Metne uyan fosforlu, üç satırlık yazı kutusunun ikinci satırından geçer',
    'Boyu tam o satırın boyu olur; kutunun dışında boyu değişmez',
    () async {
      final y = YaziOge(
        metin: 'bir\niki\nüç',
        renk: 0,
        boyut: 24,
        merkez: const Offset(200, 200),
      );
      final satir = 24 * 1.3, ust = 200 - y.boy / 2;
      for (var i = 0; i < 3; i++) {
        final b = yaziBandi([y], Offset(200, ust + satir * (i + .5)))!;
        expect(b.ust, closeTo(ust + satir * i, .01));
        expect(b.boy, closeTo(satir, .01));
      }
      expect(yaziBandi([y], const Offset(200, 600)), isNull);
    },
  );

  senaryo(
    'AR10',
    'Metne uyan fosforlu PDF sayfasında satırın üstüne, satır arasına ve '
        'resmin üstüne konur',
    'Satırın boyunu bulur; boş yerde ve resimde bulmaz, normal kalır',
    () async {
      const en = 600, boy = 800;
      final b = ByteData(en * boy * 4);
      for (var i = 0; i < en * boy; i++) {
        b.setUint32(i * 4, 0xFFFFFFFF);
      }
      void kutu(int x0, int y0, int x1, int y1, {int adim = 1}) {
        for (var y = y0; y < y1; y++) {
          for (var x = x0; x < x1; x += adim) {
            b.setUint32((y * en + x) * 4, 0x000000FF);
          }
        }
      }

      kutu(50, 100, 550, 116, adim: 3);
      kutu(50, 140, 550, 156, adim: 3);
      kutu(50, 300, 550, 500);
      const s = Size(600, 800);
      final m = bantBul(b, en, boy, s, const Offset(300, 108))!;
      expect(m.ust, closeTo(98.5, .1));
      expect(m.alt, closeTo(117.5, .1));
      expect(
        bantBul(b, en, boy, s, const Offset(300, 148))!.orta,
        closeTo(148, .1),
      );
      expect(bantBul(b, en, boy, s, const Offset(300, 240)), isNull);
      expect(bantBul(b, en, boy, s, const Offset(300, 400)), isNull);
    },
  );

  ekranda(
    'AR11',
    'Araç şeridi düzenlenir: lazer ve cetvel gizlenir, uygulama kapanıp '
        'açılır',
    'Gizlenenler şeritte yoktur, kalem gizlenemez, seçim kalır',
    (t) async {
      await ac(t);
      final a = den(t).araclar;
      a.seritGizli = {'lazer', 'cetvel', 'kalem'};
      await t.runAsync(() => a.yaz(d));
      final y = AracAyarlari.oku(d);
      expect(seritteki(y), isNot(contains(SeritAraci.lazer)));
      expect(seritteki(y), isNot(contains(SeritAraci.cetvel)));
      expect(seritteki(y), contains(SeritAraci.kalem));
      await bitir(t);
    },
  );

  senaryo(
    'AR12',
    'Şerit sırası karışık, eksik, tekrarlı ve bilinmeyen adlarla okunur',
    'Her araç bir kez çıkar, bilinmeyen atlanır, eksik kendi yerine girer',
    () async {
      for (final l in <List<String>>[
        [],
        ['silgi', 'kalem'],
        ['silgi', 'silgi', 'bant', 'kalem'],
        [for (final x in SeritAraci.values.reversed) x.name],
      ]) {
        final s = seritSirasi(l);
        expect(s.toSet(), SeritAraci.values.toSet(), reason: '$l');
        expect(s, hasLength(SeritAraci.values.length), reason: '$l');
      }
      final s = seritSirasi(['silgi', 'kalem']);
      expect(s.first, SeritAraci.silgi);
      expect(s.indexOf(SeritAraci.kalem), greaterThan(0));
    },
  );

  ekranda(
    'AR13',
    'Şerit düzenleme penceresinde silgi en üste sürüklenir, lazer kapatılır',
    'Şerit hemen o sıraya geçer, lazer kalkar',
    (t) async {
      await ac(t);
      await bas(t, 'Araç şeridini düzenle');
      final tut = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Silgi, sürükleyip taşı',
      );
      final g = await t.startGesture(t.getCenter(tut));
      await t.pump(const Duration(milliseconds: 200));
      for (var i = 0; i < 20; i++) {
        await g.moveBy(const Offset(0, -10));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is Anahtar && w.etiket == 'Lazer işaretçi',
        ),
      );
      await t.pumpAndSettle();
      final a = den(t).araclar;
      expect(seritSirasi(a.seritSirasi).first, SeritAraci.silgi);
      expect(a.seritGizli, {'lazer'});
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(
        t.getCenter(dugme('Silgi')).dx,
        lessThan(t.getCenter(dugme('Kalem')).dx),
      );
      await bitir(t);
    },
  );

  senaryo(
    'AR14',
    'Her kalem, her hat ve her renkle dolu bir sayfa resme çevrilir',
    'Çizim boş çıkmaz, hiçbiri hata vermez',
    () async {
      final d = await depoAc();
      final l = <Oge>[];
      var y = 20.0;
      for (final tur in CizgiTuru.values) {
        for (final h in HatTuru.values) {
          l.add(
            cizgi(
              duz(Offset(20, y), Offset(380, y + 6)),
              tur: tur,
              hat: h,
              renk: l.length % 8,
              kalinlik: 1 + l.length % 14,
            ),
          );
          y += 14;
        }
      }
      final r = ResimBellegi(d.dosyalar);
      for (final k in KagitRengi.values) {
        final i = await kagitResmi(
          CizimSayfa(
            id: 'a',
            kagit: Kagit(renk: k),
            ogeler: l,
          ),
          r,
          en: 300,
        );
        final b = (await i.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final renkler = <int>{};
        for (var i = 0; i < b.lengthInBytes; i += 4) {
          renkler.add(b.getUint32(i));
        }
        expect(renkler.length, greaterThan(20));
        i.dispose();
      }
      r.dispose();
      await d.kapat();
    },
  );
}
