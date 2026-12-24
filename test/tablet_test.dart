import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/alt_menu.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_sayfasi.dart';
import 'package:noteclub/cizim/cizim_seridi.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/kitaplik/yan_yana.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/notlar/not_seridi.dart';
import 'package:noteclub/ortak/duzen.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

const yatay = Size(1280, 800), dikey = Size(800, 1280);

Future<Depo> hazirla(WidgetTester t, {Size boyut = yatay}) async {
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

extension on WidgetTester {
  Future<void> dondur(Size b) async {
    view.physicalSize = b * view.devicePixelRatio;
    await bekle();
  }

  Future<void> sayfa(String ad) async {
    await tap(find.widgetWithText(SayfaSatiri, ad).last);
    await bekle();
    await bekle();
  }

  Future<void> geriTusu() async {
    await binding.handlePopRoute();
    await bekle();
  }

  Future<void> basligaYaz(String metin) async {
    await enterText(
      find
          .descendant(
            of: find.byType(NotSayfasi).last,
            matching: find.byType(EditableText),
          )
          .first,
      metin,
    );
    await pump();
  }

  Rect yer(Finder f) => getRect(f);
}

String adi(Depo d, String eski) =>
    d.sayfalar.map((s) => s.baslik).firstWhere((b) => b.startsWith(eski));

void main() {
  setUpAll(yaziTipleriniYukle);

  test('düzen boyuta göre seçilir', () {
    expect(Duzen.bul(const Size(390, 844)), Duzen.telefon);
    expect(Duzen.bul(const Size(844, 390)), Duzen.telefon);
    expect(Duzen.bul(yatay), Duzen.yatay);
    expect(Duzen.bul(dikey), Duzen.dikey);
    // Bölünmüş ekranda dar kalan pencere telefon gibi davranır.
    expect(Duzen.bul(const Size(480, 800)), Duzen.telefon);
    expect(Duzen.bul(const Size(800, 640)), Duzen.dikey);
  });

  testWidgets('yatayda liste ve sayfa yan yana durur', (t) async {
    await hazirla(t);
    expect(find.text('Açık sayfa yok'), findsOneWidget);
    await t.sayfa('Birinci');
    expect(find.text('Açık sayfa yok'), findsNothing);
    final not = t.yer(find.byType(NotSayfasi));
    expect(not.left, KabukState.listeSonu);
    expect(not.right, 1280);
    expect(find.widgetWithText(SayfaSatiri, 'İkinci'), findsOneWidget);
    // Başka sayfaya geçince öncekinin yerini alır.
    await t.sayfa('İkinci');
    expect(find.byType(NotSayfasi), findsOneWidget);
    await t.geriTusu();
    expect(find.byType(NotSayfasi), findsNothing);
    expect(find.text('Açık sayfa yok'), findsOneWidget);
  });

  testWidgets('ekran okuyucu listeyi de yandaki sayfayı da okur', (t) async {
    final s = t.ensureSemantics();
    await hazirla(t);
    expect(find.bySemanticsLabel(RegExp('^Tümü')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Açık sayfa yok')), findsOneWidget);
    await t.sayfa('Birinci');
    expect(find.bySemanticsLabel(RegExp('^Tümü')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^İkinci')), findsOneWidget);
    s.dispose();
  });

  testWidgets('başka sayfaya geçerken yazılanlar kaydedilir', (t) async {
    final d = await hazirla(t);
    await t.sayfa('Birinci');
    await t.basligaYaz('Birinci değişti');
    await t.sayfa('İkinci');
    expect(adi(d, 'Birinci'), 'Birinci değişti');
    expect(find.byType(NotSayfasi), findsOneWidget);
  });

  testWidgets('döndürünce sayfa ve yazılan kaybolmaz', (t) async {
    final d = await hazirla(t);
    await t.sayfa('Birinci');
    await t.basligaYaz('Birinci yarım');
    await t.dondur(dikey);
    expect(t.yer(find.byType(NotSayfasi)), Offset.zero & dikey);
    expect(find.text('Birinci yarım'), findsWidgets);
    await t.dondur(yatay);
    expect(t.yer(find.byType(NotSayfasi)).left, KabukState.listeSonu);
    await t.dondur(dikey);
    await t.geriTusu();
    expect(find.byType(NotSayfasi), findsNothing);
    expect(find.byType(AltMenu).hitTestable(), findsOneWidget);
    expect(adi(d, 'Birinci'), 'Birinci yarım');
    expect(t.takeException(), isNull);
  });

  testWidgets('dikeyde açılan sayfa yatayda listenin yanına geçer', (t) async {
    await hazirla(t);
    await t.dondur(dikey);
    await t.sayfa('Birinci');
    expect(t.yer(find.byType(NotSayfasi)), Offset.zero & dikey);
    expect(find.byType(AltMenu).hitTestable(), findsNothing);
    expect(find.semantics.byLabel('Tümü'), findsNothing);
    await t.dondur(yatay);
    expect(t.yer(find.byType(NotSayfasi)).left, KabukState.listeSonu);
    expect(find.text('Tümü').hitTestable(), findsOneWidget);
    await t.dondur(dikey);
    await t.geriTusu();
    expect(find.byType(NotSayfasi), findsNothing);
    expect(find.byType(AltMenu).hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('bölünmüş ekranda telefon düzenine geçer ve geri gelir', (
    t,
  ) async {
    await hazirla(t);
    await t.sayfa('Birinci');
    await t.dondur(const Size(420, 800));
    expect(find.byType(NotSayfasi), findsOneWidget);
    expect(t.yer(find.byType(NotSayfasi)).width, 420);
    await t.dondur(yatay);
    expect(t.yer(find.byType(NotSayfasi)).left, KabukState.listeSonu);
    await t.dondur(const Size(420, 800));
    await t.geriTusu();
    expect(find.text('Birinci').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('sekme değişip dönünce açık sayfa durur', (t) async {
    await hazirla(t);
    await t.sayfa('Birinci');
    await t.tap(dugme('Takvim'));
    await t.pumpAndSettle();
    expect(find.byType(NotSayfasi).hitTestable(), findsNothing);
    await t.tap(dugme('Kitaplık'));
    await t.pumpAndSettle();
    expect(find.byType(NotSayfasi).hitTestable(), findsOneWidget);
    // Ana sayfadan aynı sayfaya dokununca ikincisi açılmaz.
    await t.tap(dugme('Ana sayfa'));
    await t.pumpAndSettle();
    await t.tap(find.text('Birinci').first);
    await t.bekle();
    expect(find.byType(NotSayfasi), findsOneWidget);
    expect(find.byType(NotSayfasi).hitTestable(), findsOneWidget);
  });

  testWidgets('açık sayfa silinince bölme boşalır', (t) async {
    final d = await hazirla(t);
    await t.sayfa('Birinci');
    await t.tap(dugme('Menü').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Sil'));
    await t.bekle();
    expect(find.byType(NotSayfasi), findsNothing);
    expect(d.sayfalar.any((s) => s.baslik == 'Birinci'), isFalse);
    expect(find.text('Açık sayfa yok'), findsOneWidget);
  });

  testWidgets('not araçları klavyesiz de çalışır, imleç yoksa sona ekler', (
    t,
  ) async {
    final d = await hazirla(t);
    await t.sayfa('Birinci');
    final serit = t.yer(find.byType(NotSeridi));
    expect(serit.bottom, lessThan(800));
    expect(serit.left, greaterThan(KabukState.listeSonu));
    await t.tap(
      find.descendant(
        of: find.byType(NotSeridi),
        matching: dugme(RegExp('Yapılacak')),
      ),
    );
    await t.bekle();
    expect(
      t.editor.document.root.children.any(
        (n) => n.type == TodoListBlockKeys.type,
      ),
      isTrue,
    );
    expect(t.takeException(), isNull);
    expect(d.sayfalar, isNotEmpty);
  });

  group('yan yana', () {
    Future<Depo> ac(WidgetTester t, {String ilk = 'Birinci'}) async {
      final d = await hazirla(t);
      await t.sayfa(ilk);
      await t.tap(dugme('Menü').first);
      await t.pumpAndSettle();
      await t.tap(dugme('Yan yana aç'));
      await t.pumpAndSettle();
      return d;
    }

    testWidgets('çizim solda, not sağda; geri biriyle kapanır', (t) async {
      await ac(t);
      await t.tap(find.text('Devre').last);
      await t.bekle();
      await t.bekle();
      final c = t.yer(find.byType(CizimSayfasi)),
          n = t.yer(find.byType(NotSayfasi));
      expect(c.left, 0);
      expect(n.right, 1280);
      expect(c.width, closeTo(n.width, 2));
      expect(find.byType(CizimSeridi), findsOneWidget);
      expect(t.yer(find.byType(CizimSeridi)).top, greaterThan(600));
      await t.geriTusu();
      expect(find.byType(NotSayfasi), findsNothing);
      expect(t.yer(find.byType(CizimSayfasi)).width, 1280);
      expect(t.yer(find.byType(CizimSeridi)).top, lessThan(100));
      await t.geriTusu();
      expect(find.byType(YanYana), findsNothing);
      expect(find.text('Açık sayfa yok'), findsOneWidget);
    });

    testWidgets('iki notta da yazılanlar ayrı ayrı kaydedilir', (t) async {
      final d = await ac(t);
      await t.tap(find.text('İkinci').last);
      await t.bekle();
      await t.bekle();
      expect(find.byType(NotSayfasi), findsNWidgets(2));
      for (final (i, ad) in ['Birinci sol', 'İkinci sağ'].indexed) {
        await t.enterText(
          find
              .descendant(
                of: find.byType(NotSayfasi).at(i),
                matching: find.byType(EditableText),
              )
              .first,
          ad,
        );
        await t.pump();
      }
      await t.geriTusu();
      await t.geriTusu();
      expect(find.byType(NotSayfasi), findsNothing);
      expect(adi(d, 'Birinci'), 'Birinci sol');
      expect(adi(d, 'İkinci'), 'İkinci sağ');
    });

    testWidgets('ayraç sürüklenir, sınırı aşmaz; döndürünce alt alta', (
      t,
    ) async {
      await ac(t);
      await t.tap(find.text('Devre').last);
      await t.bekle();
      await t.bekle();
      await t.dragFrom(const Offset(640, 400), const Offset(200, 0));
      await t.pumpAndSettle();
      expect(t.yer(find.byType(CizimSayfasi)).width, closeTo(820, 40));
      final k = t.yer(find.byType(CizimSayfasi)).right + 2;
      await t.dragFrom(Offset(k, 400), const Offset(-900, 0));
      await t.pumpAndSettle();
      expect(t.yer(find.byType(CizimSayfasi)).width, closeTo(383, 5));
      await t.dondur(dikey);
      expect(t.yer(find.byType(CizimSayfasi)).width, 800);
      expect(t.yer(find.byType(NotSayfasi)).bottom, 1280);
      expect(t.takeException(), isNull);
    });

    testWidgets('yanda açık sayfaya giden bağlantı ikincisini açmaz', (
      t,
    ) async {
      final d = await ac(t);
      await t.tap(find.text('İkinci').last);
      await t.bekle();
      await t.bekle();
      expect(d.sayfalar.length, 4);
      // Yan yanayken menüde pencere işleri görünmez.
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      expect(dugme('Yan yana aç'), findsNothing);
      expect(dugme('Tam ekran'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('birini silince öteki kalır', (t) async {
      await ac(t);
      await t.tap(find.text('İkinci').last);
      await t.bekle();
      await t.bekle();
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Sil'));
      await t.bekle();
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(t.yer(find.byType(NotSayfasi)).width, 1280);
    });
  });

  testWidgets('tam ekran açılır, kapanınca Kitaplık boş bölmeyle gelir', (
    t,
  ) async {
    await hazirla(t);
    await t.sayfa('Birinci');
    await t.tap(dugme('Menü').first);
    await t.pumpAndSettle();
    await t.tap(dugme('Tam ekran'));
    await t.bekle();
    await t.bekle();
    expect(t.yer(find.byType(NotSayfasi)), Offset.zero & yatay);
    await t.geriTusu();
    expect(find.byType(NotSayfasi), findsNothing);
  });

  testWidgets('telefonda ve dikeyde yan yana seçeneği yok', (t) async {
    await hazirla(t, boyut: dikey);
    await t.sayfa('Birinci');
    await t.tap(dugme('Menü').last);
    await t.pumpAndSettle();
    expect(dugme('Yan yana aç'), findsNothing);
    expect(find.text('Sabitle'), findsOneWidget);
  });

  for (final b in [yatay, dikey, const Size(962, 601), const Size(601, 962)]) {
    testWidgets('$b büyük yazıda taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await hazirla(t, boyut: b);
      await t.sayfa('Devre');
      expect(t.takeException(), isNull);
      await t.tap(dugme('Kalem'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(dugme('Kapat').first);
      await t.pumpAndSettle();
      await t.geriTusu();
      await t.sayfa('Birinci');
      await t.tap(dugme('Ekle').last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.geriTusu();
      await t.geriTusu();
      for (final s in ['Görevler', 'Takvim', 'Ana sayfa']) {
        await t.tap(dugme(s));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: s);
      }
      await t.tap(dugme('Ara').first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
