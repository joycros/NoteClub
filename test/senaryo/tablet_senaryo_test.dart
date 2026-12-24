import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/cizim/cizim_sayfasi.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../genel/gezgin.dart';
import '../yardimci.dart';
import 'senaryo.dart';

const yatay = Size(1280, 800), dikey = Size(800, 1280), dar = Size(420, 800);

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(sahteler);

  Future<Depo> ac(WidgetTester t, {Size boyut = yatay}) async {
    final d = (await t.runAsync(depoAc))!;
    await t.runAsync(() async {
      final f = await d.klasorEkle('Fizik');
      await d.sayfaEkle(SayfaTuru.not, baslik: 'Birinci');
      await d.sayfaEkle(SayfaTuru.not, baslik: 'İkinci');
      await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Devre');
      await d.sayfaEkle(SayfaTuru.not, klasorId: f.id, baslik: 'İçerideki');
    });
    await t.uygulamayiAc(d, boyut: boyut, ust: 28);
    await t.tap(dugme('Kitaplık'));
    await t.pumpAndSettle();
    return d;
  }

  Future<void> sayfa(WidgetTester t, String ad) async {
    await t.tap(find.widgetWithText(SayfaSatiri, ad).last);
    await t.bekle();
    await t.bekle();
  }

  Future<void> dondur(WidgetTester t, Size b) async {
    t.view.physicalSize = b * t.view.devicePixelRatio;
    await t.bekle();
  }

  Future<void> geri(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.bekle();
  }

  ekranda(
    'T01',
    'Not yazılırken tablet 10 kez döndürülür, her seferinde bir harf eklenir',
    'Hiçbir harf kaybolmaz, tek not açık kalır',
    (t) async {
      final d = await ac(t);
      await sayfa(t, 'Birinci');
      var ad = 'Birinci';
      for (var i = 0; i < 10; i++) {
        ad += '$i';
        await t.basligaYaz(ad);
        await dondur(t, i.isEven ? dikey : yatay);
        expect(find.byType(NotSayfasi), findsOneWidget);
      }
      await geri(t);
      expect(d.sayfalar.map((s) => s.baslik), contains('Birinci0123456789'));
    },
  );

  ekranda(
    'T02',
    'Çizim yaparken tablet döndürülür, çizmeye devam edilir',
    'Önceki çizgi durur, yeni çizgi doğru yere düşer',
    (t) async {
      final d = await ac(t);
      await sayfa(t, 'Devre');
      Future<void> ciz() async {
        final m = t.getCenter(find.byType(CizimAlani));
        final g = await t.startGesture(m);
        await g.moveBy(const Offset(40, 20));
        await t.pump();
        await g.moveBy(const Offset(40, 20));
        await t.pump();
        await g.up();
        await t.pump();
      }

      await ciz();
      await dondur(t, dikey);
      await ciz();
      final b = t
          .widget<CizimAlani>(find.byType(CizimAlani))
          .denetim
          .belge
          .sayfalar;
      expect(b.expand((s) => s.ogeler), hasLength(2));
      for (final s in b) {
        for (final o in s.ogeler) {
          expect((Offset.zero & s.boyut).contains(o.sinir.center), isTrue);
        }
      }
      await t.pump(const Duration(seconds: 1));
      await t.bekle();
      await geri(t);
      expect(d.sayfalar, hasLength(4));
    },
  );

  ekranda(
    'T03',
    'Sayfa açıkken listede bulunduğu klasör silinir',
    'Sayfa kapanır ya da söylenir, silinmiş sayfaya yazılmaz, hata çıkmaz',
    (t) async {
      final d = await ac(t);
      await t.tap(find.text('Fizik').first);
      await t.pumpAndSettle();
      await sayfa(t, 'İçerideki');
      final f = d.klasorler().single;
      await t.runAsync(() => d.sil(Secim(klasorler: {f.id})));
      await t.bekle();
      await geri(t);
      await geri(t);
      await t.runAsync(() => d.geriGetir(Secim(klasorler: {f.id})));
      expect(d.klasorSayfalari(f.id).single.baslik, 'İçerideki');
    },
  );

  ekranda(
    'T04',
    'Yan yana iki sayfa açıkken ekran telefon genişliğine daraltılır, sonra '
        'genişletilir',
    'İki sayfa da açık kalır, yazılanlar durur',
    (t) async {
      final d = await ac(t);
      await sayfa(t, 'Birinci');
      await t.tap(dugme('Menü').first);
      await t.pumpAndSettle();
      await t.tap(dugme('Yan yana aç'));
      await t.pumpAndSettle();
      await t.tap(find.text('Devre').last);
      await t.bekle();
      await t.bekle();
      await t.basligaYaz('Birinci yan');
      await dondur(t, dar);
      await dondur(t, yatay);
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(find.byType(CizimSayfasi), findsOneWidget);
      await geri(t);
      await geri(t);
      expect(d.sayfalar.map((s) => s.baslik), contains('Birinci yan'));
    },
  );

  ekranda(
    'T05',
    'Listeden 4 sayfa art arda, beklemeden dokunulur',
    'Yalnız son dokunulan açık kalır',
    (t) async {
      await ac(t);
      for (final ad in ['Birinci', 'Devre', 'İkinci', 'Birinci']) {
        await t.tap(find.widgetWithText(SayfaSatiri, ad).last);
        await t.pump(const Duration(milliseconds: 40));
      }
      for (var i = 0; i < 4; i++) {
        await t.bekle();
      }
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(find.byType(CizimSayfasi), findsNothing);
      expect(
        find.descendant(
          of: find.byType(NotSayfasi),
          matching: find.text('Birinci'),
        ),
        findsWidgets,
      );
    },
  );

  ekranda(
    'T06',
    'Sayfa açıkken çalışma alanı değiştirilir',
    'Yeni alanın listesi gelir, eski alanın sayfasına yazılan kaybolmaz',
    (t) async {
      final d = await ac(t);
      await sayfa(t, 'Birinci');
      await t.basligaYaz('Birinci son');
      final ilk = d.alan.id;
      await t.runAsync(() async {
        final y = await d.alanEkle('İş');
        await d.alanSec(y.id);
      });
      await t.bekle();
      await t.bekle();
      expect(find.widgetWithText(SayfaSatiri, 'İkinci'), findsNothing);
      await t.runAsync(() => d.alanSec(ilk));
      await t.bekle();
      expect(d.sayfalar.map((s) => s.baslik), contains('Birinci son'));
    },
  );

  for (final (i, b) in const [
    Size(960, 600),
    Size(1180, 820),
    Size(1366, 1024),
    Size(2000, 1200),
    Size(673, 841),
    Size(884, 1104),
  ].indexed) {
    ekranda(
      'T${'${i + 7}'.padLeft(2, '0')}',
      '${b.width.toInt()}x${b.height.toInt()} ekranda (küçük, büyük tablet, '
          'katlanan telefon) her sekme gezilir, not ve çizim açılır',
      'Taşma olmaz, + düğmesi ve menü görünür',
      (t) async {
        await ac(t, boyut: b);
        for (final s in Sekme.values) {
          Kabuk.anahtar.currentState!.sekmeSec(s);
          await t.pumpAndSettle();
          expect(dugme('Ekle').hitTestable(), findsWidgets);
        }
        await t.tap(dugme('Kitaplık').hitTestable().first);
        await t.pumpAndSettle();
        await sayfa(t, 'Birinci');
        expect(find.byType(NotSayfasi), findsOneWidget);
        await geri(t);
        await sayfa(t, 'Devre');
        await t.tap(dugme('Kalem'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
    );
  }
}
