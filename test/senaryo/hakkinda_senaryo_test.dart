import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ayarlar/hakkinda.dart';
import 'package:noteclub/ayarlar/lisanslar.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/kimlik.dart';

import '../yardimci.dart';
import 'senaryo.dart';

Future<void> hakkindaAc(WidgetTester t) async {
  await t.tap(dugme('Menü'.tr));
  await t.pumpAndSettle();
  await t.tap(dugme('Ayarlar'.tr));
  await t.pumpAndSettle();
  final satir = dugme(RegExp(RegExp.escape('{uygulama} hakkında'.tr)));
  await t.scrollUntilVisible(
    satir,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await t.pumpAndSettle();
  await t.tap(satir);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(yaziTipleriniYukle);
  tearDown(() => Dil.simdi = Dil.tr);

  ekranda(
    'HK01',
    'Ayarlar’dan NoteClub hakkında açılır, Gizlilik ve Lisanslar’a girilip '
        'geri dönülür',
    'Ad, geliştirici, site ve sürüm doğrudur; site düz yazıdır, dokununca '
        'bir şey açılmaz',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await hakkindaAc(t);
      for (final s in [
        gelistirici,
        // Çatalda site boş bırakılabilir; satırı o zaman hiç görünmez.
        if (webSitesi.isNotEmpty) webSitesi,
        '© $telifYili $gelistirici',
      ]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(find.text(uygulamaAdi), findsNWidgets(2));
      expect(find.text('Sürüm $uygulamaSurumu'), findsOneWidget);
      if (webSitesi.isEmpty) {
        expect(find.text('Web sitesi'), findsNothing);
      } else {
        expect(dugme(RegExp(RegExp.escape(webSitesi))), findsNothing);
      }
      await t.tap(dugme(RegExp('^Gizlilik, ')));
      await t.pumpAndSettle();
      expect(find.byType(GizlilikSayfasi), findsOneWidget);
      expect(
        find.text('Hesap açman gerekmez, uygulama internete bağlanmaz.'),
        findsOneWidget,
      );
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.ensureVisible(dugme('Lisanslar'));
      await t.pumpAndSettle();
      await t.tap(dugme('Lisanslar'));
      await t.bekle(200);
      expect(find.byType(LisanslarSayfasi), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(dugme('Geri'));
      await t.pumpAndSettle();
      expect(find.byType(HakkindaSayfasi), findsNothing);
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'HK02',
    'Hakkında sayfası %200 yazıyla 320 genişlikte telefonda, tablette ve açık '
        'temada açılır',
    'Taşma olmaz; sığmayan site adın altına iner, kesilmez',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.uygulamayiAc(d, boyut: const Size(320, 640));
      await hakkindaAc(t);
      final (etiket, deger) = webSitesi.isEmpty
          ? ('Geliştirici', gelistirici)
          : ('Web sitesi', webSitesi);
      final ad = t.getRect(find.text(etiket));
      final site = t.getRect(find.text(deger));
      // Kısa değer adın yanına sığar, sığmayan altına iner.
      if (site.top < ad.bottom - 1) {
        expect(site.left, greaterThanOrEqualTo(ad.right));
      }
      expect(site.right, lessThanOrEqualTo(320));
      await t.runAsync(() => d.ayarYaz('tema', 'acik'));
      t.platformDispatcher.textScaleFactorTestValue = 1;
      t.view.physicalSize = const Size(1280, 800) * 2;
      await t.pumpAndSettle();
      expect(
        t.getRect(find.text(deger)).top,
        closeTo(t.getRect(find.text(etiket)).top, 6),
      );
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'HK03',
    'Hakkında ve Gizlilik 26 dilde, küçük telefonda tek tek açılır',
    'Hiçbirinde taşma ya da Türkçe kalan yazı yok',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: const Size(340, 640));
      for (final dil in Dil.values) {
        await t.runAsync(() => d.ayarYaz('dil', dil.name));
        await t.pumpAndSettle();
        await hakkindaAc(t);
        expect(find.text(gelistirici), findsOneWidget, reason: dil.name);
        if (dil != Dil.tr) {
          expect(find.text('Web sitesi'), findsNothing, reason: dil.name);
          expect(find.text('Uygulama adı'), findsNothing, reason: dil.name);
        }
        final g = dugme(RegExp('^${RegExp.escape('Gizlilik'.tr)}, '));
        await t.ensureVisible(g);
        await t.pumpAndSettle();
        await t.tap(g);
        await t.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
        }
      }
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    'HK04',
    'Gizlilik sayfasındaki sözler Android izin listesiyle karşılaştırılır',
    'İnternet, konum ve kişiler izni gerçekten istenmiyor; reklam ya da '
        'takip paketi yok',
    () async {
      final m = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      for (final i in [
        'permission.INTERNET',
        'LOCATION',
        'CONTACTS',
        'AD_ID',
        'ACCOUNTS',
      ]) {
        expect(m, isNot(contains(i)));
      }
      final p = File('pubspec.lock').readAsStringSync().toLowerCase();
      for (final i in ['firebase', 'analytics', 'admob', 'crashlytics']) {
        expect(p, isNot(contains(i)));
      }
    },
  );
}
