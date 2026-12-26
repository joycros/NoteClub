import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_araclari.dart';
import 'package:noteclub/cizim/cizim_denetimi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/cizim_sayfasi.dart';
import 'package:noteclub/cizim/cizim_seridi.dart';
import 'package:noteclub/cizim/cizim_simgeleri.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/serit_duzeni.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/veri/modeller.dart';

import '../cizim_test.dart' show cizgi, duz;
import '../yardimci.dart';
import 'senaryo.dart';

/// Çizimin seçimsiz açılışı, Gezinme düğmesi ve not şeridine benzeyen şerit.
void main() {
  setUpAll(yaziTipleriniYukle);
  late Depo d;
  late String id;

  CizimDenetimi den(WidgetTester t) =>
      t.widget<CizimAlani>(find.byType(CizimAlani)).denetim;
  int adet(WidgetTester t) =>
      den(t).belge.sayfalar.fold(0, (n, s) => n + s.ogeler.length);
  double kayma(WidgetTester t) => den(t).gorunum.kayma.dy;
  bool secili(WidgetTester t, String x) =>
      t.widget<Dokun>(dugme(x)).secili ?? false;
  const araclar = [
    'Kalem',
    'Fosforlu',
    'Silgi',
    'Seç',
    'Lazer işaretçi',
    'Stili değiştir',
    'Şekil',
  ];
  void hicbiri(WidgetTester t) {
    for (final x in ['Gezinme', ...araclar]) {
      expect(secili(t, x), isFalse, reason: x);
    }
  }

  Future<void> sayfayiAc(WidgetTester t) async {
    sayfaAc(Kabuk.anahtar.currentContext!, id).ignore();
    await t.bekle();
    await t.gorun(find.byType(CizimAlani));
    await t.bekle();
  }

  /// [dolu]: üstünde bir çizgi olan üç kâğıtlık çizim.
  Future<void> ac(
    WidgetTester t, {
    bool dolu = true,
    Size boyut = telefon,
    KagitRengi renk = KagitRengi.koyu,
    String tema = 'koyu',
    Arac? arac,
  }) async {
    d = (await t.runAsync(() async {
      final d = await depoAc();
      await d.ayarYaz('tema', tema);
      if (arac != null) await (AracAyarlari()..arac = arac).yaz(d);
      id = (await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Karalama')).id;
      final k = Kagit(renk: renk);
      final b = CizimBelgesi([for (var i = 0; i < 3; i++) CizimSayfa.yeni(k)]);
      await d.cizimKaydet(
        id,
        sayfaId: id,
        yapi: b.yapi(),
        degisen: {
          for (final (i, s) in b.sayfalar.indexed)
            s.id: ogeleriYaz([
              if (dolu && i == 0)
                cizgi(duz(const Offset(300, 40), const Offset(380, 60))),
            ]),
        },
        kalan: [for (final s in b.sayfalar) s.id],
        ozet: b.ozet,
      );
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

  Future<void> surukle(
    WidgetTester t, {
    double boy = -200,
    ui.PointerDeviceKind tur = ui.PointerDeviceKind.touch,
  }) async {
    final o = t.getCenter(find.byType(CizimAlani)) - Offset(60, boy / 2);
    final g = await t.createGesture(kind: tur, pointer: 31);
    await g.down(o);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(
        o + Offset(i * 3, boy * i / 10),
        timeStamp: Duration(milliseconds: i * 30),
      );
      await t.pump(const Duration(milliseconds: 30));
    }
    await g.up(timeStamp: const Duration(milliseconds: 600));
    await t.pumpAndSettle();
  }

  ekranda(
    'GZ01',
    'Üstünde çizgi olan çizim açılır ve parmakla kaydırılır',
    'Hiçbir araç seçili değildir; sayfa kayar, çizgi çıkmaz',
    (t) async {
      await ac(t);
      hicbiri(t);
      final once = kayma(t);
      await surukle(t);
      expect(kayma(t), lessThan(once));
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    'GZ02',
    'Hiç çizilmemiş çizim açılır',
    'Kalem elde gelir, parmak hemen çizer',
    (t) async {
      await ac(t, dolu: false);
      expect(secili(t, 'Kalem'), isTrue);
      await surukle(t);
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  for (final x in araclar.take(3)) {
    ekranda(
      'GZ0${3 + araclar.indexOf(x)}',
      'Seçimsiz açılan çizimde $x düğmesine dokunulur',
      'Yalnız o yanar, kutusu açılmaz; ikinci dokunuşta kutusu açılır',
      (t) async {
        await ac(t);
        await t.aracSec(x);
        for (final y in ['Gezinme', ...araclar]) {
          expect(secili(t, y), y == x, reason: y);
        }
        expect(find.bySemanticsLabel('Kapat'), findsNothing);
        final once = kayma(t);
        await surukle(t, boy: 80);
        expect(kayma(t), once);
        await bitir(t);
      },
    );
  }

  ekranda(
    'GZ06',
    'Kalemle çizilir, Gezinme açılır; parmak ve ekran kalemi sürüklenir',
    'Hiçbiri çizmez, ikisi de sayfayı kaydırır; düğme yanar, durum yazar',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await surukle(t, boy: 80);
      expect(adet(t), 2);
      await t.tap(dugme('Gezinme'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Gezinme açık, hiçbir şey çizilmez'), findsOneWidget);
      await t.pumpAndSettle();
      expect(secili(t, 'Gezinme'), isTrue);
      expect(secili(t, 'Kalem'), isFalse);
      for (final tur in [
        ui.PointerDeviceKind.touch,
        ui.PointerDeviceKind.stylus,
        ui.PointerDeviceKind.invertedStylus,
      ]) {
        final once = kayma(t);
        await surukle(t, tur: tur);
        expect(kayma(t), lessThan(once), reason: '$tur');
        expect(adet(t), 2, reason: '$tur');
      }
      await bitir(t);
    },
  );

  ekranda(
    'GZ07',
    'Gezinme açıkken iki parmakla büyütülür, sonra Kalem seçilir',
    'Sayfa büyür; Kalem seçilince Gezinme söner ve parmak çizer',
    (t) async {
      await ac(t);
      await t.aracSec('Gezinme');
      final o = t.getCenter(find.byType(CizimAlani));
      final once = den(t).gorunum.olcek;
      final a = await t.startGesture(o - const Offset(40, 0), pointer: 41);
      final b = await t.startGesture(o + const Offset(40, 0), pointer: 42);
      for (var i = 1; i <= 8; i++) {
        await a.moveTo(o - Offset(40.0 + i * 10, 0));
        await b.moveTo(o + Offset(40.0 + i * 10, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pumpAndSettle();
      expect(den(t).gorunum.olcek, greaterThan(once * 1.5));
      await t.aracSec('Kalem');
      expect(secili(t, 'Gezinme'), isFalse);
      await surukle(t, boy: 80);
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    'GZ08',
    'Gezinme bir daha dokunularak kapatılır',
    'Hiçbir araç seçili kalmaz; parmak kaydırır, ekran kalemi yine yazar',
    (t) async {
      await ac(t);
      await t.aracSec('Gezinme');
      await t.aracSec('Gezinme');
      hicbiri(t);
      final once = kayma(t);
      await surukle(t);
      expect(kayma(t), lessThan(once));
      expect(adet(t), 1);
      await surukle(t, boy: 60, tur: ui.PointerDeviceKind.stylus);
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    'GZ09',
    'En son Silgi kullanılıp çıkılmış; çizim açılır, ekran kalemi değer',
    'Silgi seçili görünmediği için silmez: kalem yazar',
    (t) async {
      await ac(t, arac: Arac.silgi);
      hicbiri(t);
      await surukle(t, boy: 60, tur: ui.PointerDeviceKind.stylus);
      expect(adet(t), 2);
      expect(den(t).belge.sayfalar.first.ogeler, hasLength(2));
      await bitir(t);
    },
  );

  ekranda(
    'GZ10',
    'Gezinme açıkken sayfa kilitlenir, çizilir, kilit açılır',
    'Kilit Gezinme’yi kapatır, sabit sayfaya çizilir; açılınca seçimsiz kalınır',
    (t) async {
      await ac(t);
      await t.aracSec('Gezinme');
      await t.aracSec('Sayfayı kilitle');
      await t.ensureVisible(dugme('Gezinme'));
      expect(secili(t, 'Gezinme'), isFalse);
      final once = kayma(t);
      await surukle(t);
      expect(kayma(t), once);
      expect(adet(t), 2);
      await t.aracSec('Sayfanın kilidini aç');
      hicbiri(t);
      await surukle(t);
      expect(kayma(t), lessThan(once));
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    'GZ11',
    'Kilitli sayfada Gezinme’ye dokunulur',
    'Kilit kalkar, sayfa kayar, hiçbir şey çizilmez',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await t.aracSec('Sayfayı kilitle');
      await t.aracSec('Gezinme');
      expect(dugme('Sayfayı kilitle'), findsOneWidget);
      final once = kayma(t);
      await surukle(t);
      expect(kayma(t), lessThan(once));
      expect(adet(t), 1);
      await bitir(t);
    },
  );

  ekranda(
    'GZ12',
    'Kalem seçiliyken kilitlenip açılır',
    'Kalem elde kalır, parmak çizmeyi sürdürür',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await t.aracSec('Sayfayı kilitle');
      await t.aracSec('Sayfanın kilidini aç');
      expect(secili(t, 'Kalem'), isTrue);
      await surukle(t, boy: 60);
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    'GZ13',
    'Bir şey seçiliyken Gezinme açılır, sonra "Geri al" denir',
    'Seçim bırakılır; geri al çalışır ve Gezinme açık kalır',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await surukle(t, boy: 60);
      final s = den(t);
      s.aracSec(Arac.sec);
      s.sec(s.belge.sayfalar.first.id, [s.belge.sayfalar.first.ogeler.last]);
      await t.pumpAndSettle();
      await t.aracSec('Gezinme');
      expect(den(t).secili, isEmpty);
      await t.tap(dugme('Geri al'));
      await t.pumpAndSettle();
      expect(adet(t), 1);
      expect(secili(t, 'Gezinme'), isTrue);
      await bitir(t);
    },
  );

  ekranda(
    'GZ14',
    'Gezinme açık bırakılıp çıkılır, çizim yeniden açılır',
    'Yine seçimsiz açılır, son çizgi yerindedir',
    (t) async {
      await ac(t);
      await t.aracSec('Kalem');
      await surukle(t, boy: 60);
      await t.aracSec('Gezinme');
      await t.tap(dugme('Geri'));
      await t.bekle(120);
      await sayfayiAc(t);
      hicbiri(t);
      expect(adet(t), 2);
      await bitir(t);
    },
  );

  ekranda(
    'GZ15',
    'Şerit baştan sona kaydırılır',
    'Sıra: Ekle, Gezinme, araçlar, en sonda düzenleme; ilk açılışta Gezinme ve '
        'Kalem görünür',
    (t) async {
      await ac(t);
      final ekran = telefon.width;
      final sira = [
        'Ekle',
        'Gezinme',
        ...araclar,
        'Cetvel',
        'Sayfayı kilitle',
        'Araç şeridini düzenle',
      ].map((x) => t.getCenter(dugme(x)).dx).toList();
      expect(sira, [...sira]..sort());
      expect(sira[2], lessThan(ekran));
      expect(sira.last, greaterThan(ekran));
      await t.ensureVisible(dugme('Araç şeridini düzenle'));
      await t.pumpAndSettle();
      expect(
        t.getCenter(dugme('Araç şeridini düzenle')).dx,
        lessThan(ekran - 15),
      );
      await t.tap(dugme('Araç şeridini düzenle'));
      await t.pumpAndSettle();
      expect(find.text('Cetvel'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await bitir(t);
    },
  );

  ekranda(
    'GZ16',
    'Koyu temada beyaz kâğıda, açık temada koyu kâğıda çizilir; siyah beyaz '
        'mürekkep seçilir',
    'Simgenin altındaki renk çizgisi şeridin renginden hep ayırt edilir',
    (t) async {
      for (final (tema, kagit) in [
        ('koyu', KagitRengi.beyaz),
        ('acik', KagitRengi.koyu),
        ('acik', KagitRengi.krem),
      ]) {
        await ac(t, tema: tema, renk: kagit);
        final a = den(t).araclar;
        a.kalem = a.kalem.degistir(renk: Murekkep.ana);
        den(t).ayarDegisti();
        await t.pumpAndSettle();
        final s = t
            .widgetList<CizimSimge>(find.byType(CizimSimge))
            .firstWhere((s) => s.simge == CizimSimgesi.kalem);
        expect(s.renk, Murekkep.ornek(Murekkep.ana, koyu: kagit.koyuMu));
        final k = ui.PictureRecorder();
        final c = Canvas(k)..drawColor(s.zemin!, BlendMode.src);
        (find
                    .descendant(
                      of: find.byWidget(s),
                      matching: find.byType(CustomPaint),
                    )
                    .evaluate()
                    .first
                    .widget
                as CustomPaint)
            .painter!
            .paint(c, const Size(96, 96));
        final resim = await t.runAsync(() => k.endRecording().toImage(96, 96));
        final b = (await t.runAsync(resim!.toByteData))!;
        double en = 0;
        for (var y = 78; y < 94; y++) {
          final f = (b.getUint8((y * 96 + 48) * 4) / 255 - s.zemin!.r).abs();
          if (f > en) en = f;
        }
        expect(en, greaterThan(.3), reason: '$tema $kagit');
        await bitir(t);
      }
    },
  );

  for (final (no, ad, boyut) in [
    ('GZ17', 'yatay tablet', const Size(1280, 800)),
    ('GZ18', 'dikey tablet', const Size(800, 1280)),
  ]) {
    ekranda(
      no,
      'Çizim $ad ekranında açılır, araçların kutusu açılır',
      'Bütün araçlar kaydırmadan görünür; kutu düğmesinin yanında açılır',
      (t) async {
        await ac(t, boyut: boyut);
        hicbiri(t);
        final hap = t.getRect(find.byType(CizimSeridi));
        for (final x in [
          'Ekle',
          'Gezinme',
          ...araclar,
          'Cetvel',
          'Sayfayı kilitle',
          'Araç şeridini düzenle',
        ]) {
          expect(hap.contains(t.getCenter(dugme(x))), isTrue, reason: x);
        }
        expect(hap.top, lessThan(140));
        for (final x in ['Kalem', 'Silgi', 'Şekil']) {
          await t.aracSec(x);
          await t.aracSec(x);
          final m = t.getCenter(dugme(x)).dx;
          expect(
            hap.left + CizimSeridi.aracYeri(den(t).araclar, ekle: false),
            closeTo(m, 1),
            reason: x,
          );
          await t.aracSec(x);
        }
        expect(seritteki(den(t).araclar).length, 9);
        await bitir(t);
      },
    );
  }

  ekranda(
    'GZ19',
    'Kalem ayarı yazılmış eski sürümden gelinir, şeritte bazı araçlar gizlidir',
    'Gizli araçlar gizli kalır, Gezinme hep görünür',
    (t) async {
      await ac(t);
      final a = den(t).araclar;
      a.seritGizli = {'lazer', 'cetvel', 'kilit'};
      den(t).ayarDegisti();
      await t.pumpAndSettle();
      expect(dugme('Lazer işaretçi'), findsNothing);
      expect(dugme('Gezinme'), findsOneWidget);
      expect(find.byType(CizimSayfasi), findsOneWidget);
      await bitir(t);
    },
  );
}
