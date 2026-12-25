import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../genel/gezgin.dart' as gezgin;
import '../yardimci.dart';
import 'senaryo.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  final soru = find.textContaining('silinsin mi?');
  late Depo d;

  Future<void> kitaplik(WidgetTester t, Future<void> Function() hazirla) async {
    d = (await t.runAsync(depoAc))!;
    await t.runAsync(hazirla);
    await t.uygulamayiAc(d);
    await t.tap(dugme('Kitaplık'));
    await t.pumpAndSettle();
  }

  Future<void> bitir(WidgetTester t) async {
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await t.bekle();
    await t.runAsync(d.kapat);
  }

  for (final (i, tur, aciklama) in [
    (1, SayfaTuru.not, 'Not çöpe atılacak.'),
    (2, SayfaTuru.cizim, 'Çizim çöpe atılacak.'),
    (3, SayfaTuru.pdf, 'PDF çöpe atılacak.'),
    (4, SayfaTuru.resim, 'Resim sayfası çöpe atılacak.'),
    (5, SayfaTuru.ses, 'Ses kaydı çöpe atılacak.'),
  ]) {
    ekranda(
      'SO0$i',
      'Listede bir ${tur.ad.toLowerCase()} seçilip Sil e basılır; önce '
          'Vazgeç, sonra geri tuşu, sonra Sil denir',
      'Türü ve adıyla sorar; vazgeçince sayfa ve seçim durur, Sil deyince '
          'çöpe gider ve geri alınır',
      (t) async {
        await kitaplik(t, () => d.sayfaEkle(tur, baslik: 'Örnek sayfa'));
        await t.longPress(find.text('Örnek sayfa'));
        await t.pumpAndSettle();
        for (final kapat in [
          () => t.tap(dugme('Vazgeç').last),
          () => t.binding.handlePopRoute(),
          () => t.tapAt(const Offset(200, 60)),
        ]) {
          await t.tap(dugme('Sil'));
          await t.pumpAndSettle();
          expect(find.text('“Örnek sayfa” silinsin mi?'), findsOneWidget);
          expect(find.textContaining(aciklama), findsOneWidget);
          expect(find.textContaining('çöpten geri'), findsOneWidget);
          await kapat();
          await t.bekle();
          expect(soru, findsNothing);
          expect(d.sayfalar, hasLength(1));
          // Seçim çubuğu hâlâ açık.
          expect(dugme('Sil'), findsOneWidget);
        }
        await t.tap(dugme('Sil'));
        await t.silmeyiOnayla();
        await t.bekle();
        expect(d.sayfalar, isEmpty);
        await t.tap(find.text('Geri al'));
        await t.bekle();
        expect(d.sayfalar, hasLength(1));
        await bitir(t);
      },
    );
  }

  ekranda(
    'SO06',
    'İçinde alt klasörüyle 3 sayfa olan klasör silinmek istenir, sonra boş '
        'klasör',
    'Kaç sayfanın birlikte gideceği yazar; boş klasörde sayı yazmaz',
    (t) async {
      await kitaplik(t, () async {
        final f = await d.klasorEkle('Fizik');
        final a = await d.klasorEkle('Alt', ustId: f.id);
        await d.klasorEkle('Boş klasör');
        for (final k in [f.id, a.id, a.id]) {
          await d.sayfaEkle(SayfaTuru.not, klasorId: k, baslik: 'x');
        }
      });
      await t.longPress(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.pumpAndSettle();
      expect(find.textContaining('içindeki 3 sayfayla'), findsOneWidget);
      await t.tap(dugme('Vazgeç').last);
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.longPress(find.text('Boş klasör'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.pumpAndSettle();
      expect(find.textContaining('Klasör çöpe atılacak.'), findsOneWidget);
      expect(find.textContaining('sayfayla'), findsNothing);
      await t.tap(dugme('Vazgeç').last);
      await bitir(t);
    },
  );

  ekranda(
    'SO07',
    'Bir klasör, iki sayfa birlikte seçilip silinir',
    'Öğe sayısı ve içindekilerle toplam sayfa doğru yazar; hepsi gider, '
        'Geri al hepsini getirir',
    (t) async {
      await kitaplik(t, () async {
        final f = await d.klasorEkle('Fizik');
        await d.sayfaEkle(SayfaTuru.not, klasorId: f.id, baslik: 'iç 1');
        await d.sayfaEkle(SayfaTuru.not, klasorId: f.id, baslik: 'iç 2');
        await d.sayfaEkle(SayfaTuru.not, baslik: 'Bir');
        await d.sayfaEkle(SayfaTuru.not, baslik: 'İki');
      });
      await t.longPress(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bir'));
      await t.tap(find.text('İki'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.pumpAndSettle();
      expect(find.text('3 öğe silinsin mi?'), findsOneWidget);
      expect(find.textContaining('birlikte 4 sayfa'), findsOneWidget);
      await t.tap(dugme('Sil').last);
      await t.bekle();
      expect(d.sayfalar, isEmpty);
      await t.tap(find.text('Geri al'));
      await t.bekle();
      expect(d.sayfalar, hasLength(4));
      await bitir(t);
    },
  );

  ekranda(
    'SO08',
    'Adı çok uzun ve emojili bir not silinmek istenir (dar ekran, büyük yazı)',
    'Ad kısalır, düğmeler görünür kalır, taşma olmaz',
    (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      d = (await t.runAsync(depoAc))!;
      await t.runAsync(
        () => d.sayfaEkle(SayfaTuru.not, baslik: '👩‍🔬 Uzun ad ' * 30),
      );
      await t.uygulamayiAc(d, boyut: const Size(320, 640));
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.longPress(find.textContaining('👩‍🔬').hitTestable().first);
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final s = t.widget<Text>(soru).data!;
      expect(s.characters.length, lessThan(90));
      expect(dugme('Vazgeç').last.hitTestable(), findsOneWidget);
      expect(dugme('Sil').last.hitTestable(), findsOneWidget);
      await t.tap(dugme('Vazgeç').last);
      await bitir(t);
    },
  );

  for (final (i, etkinlik) in [(9, false), (10, true)]) {
    ekranda(
      'SO${'$i'.padLeft(2, '0')}',
      '${etkinlik ? 'Etkinlik' : 'Görev'} açılıp Sil e basılır, vazgeçilir, '
          'sonra silinir',
      'Çöpe gitmediği açıkça yazar; vazgeçince durur, silince Geri al getirir',
      (t) async {
        d = (await t.runAsync(depoAc))!;
        final g = DateTime.now();
        await t.runAsync(
          () => d.gorevEkle(
            ad: 'Dişçi',
            gun: DateTime(g.year, g.month, g.day),
            saat: null,
            renk: VurguRenk.mavi,
            etkinlik: etkinlik,
          ),
        );
        await t.uygulamayiAc(d);
        await t.tap(dugme(etkinlik ? 'Takvim' : 'Görevler'));
        await t.pumpAndSettle();
        Future<void> ac() async {
          await t.tap(dugme(RegExp(r'^Dişçi.*düzenle$')).hitTestable().first);
          await t.pumpAndSettle();
          await t.tap(dugme('Sil').last);
          await t.pumpAndSettle();
        }

        await ac();
        expect(find.textContaining('çöpe gitmez'), findsOneWidget);
        await t.tap(dugme('Vazgeç').last);
        await t.pumpAndSettle();
        expect(d.butunGorevler, hasLength(1));
        await t.tap(dugme('Sil').last);
        await t.silmeyiOnayla();
        await t.bekle();
        expect(d.butunGorevler, isEmpty);
        await t.tap(find.text('Geri al'));
        await t.bekle();
        expect(d.butunGorevler.single.ad, 'Dişçi');
        await bitir(t);
      },
    );
  }

  ekranda(
    'SO11',
    'Açık notun menüsünden Sil e basılır, vazgeçilir, yazmaya devam edilir, '
        'sonra silinir',
    'Vazgeçince not açık kalır, yazılan kaybolmaz; silince not kapanır',
    (t) async {
      d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
      await t.basligaYaz('Yeni başlık');
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      await t.tap(dugme('Sil').last);
      await t.pumpAndSettle();
      // Daha kaydedilmemiş ad da soruda doğru yazar.
      expect(find.text('“Yeni başlık” silinsin mi?'), findsOneWidget);
      await t.tap(dugme('Vazgeç').last);
      await t.pumpAndSettle();
      expect(find.text('Yeni başlık'), findsWidgets);
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      await t.tap(dugme('Sil').last);
      await t.silmeyiOnayla();
      await t.bekle(200);
      expect(d.sayfalar, isEmpty);
      await bitir(t);
    },
  );

  ekranda(
    'SO12',
    'Sil düğmesine art arda dört kez çok hızlı basılır',
    'Soru bir kez açılır, bir öğe silinir',
    (t) async {
      await kitaplik(t, () async {
        await d.sayfaEkle(SayfaTuru.not, baslik: 'Bir');
        await d.sayfaEkle(SayfaTuru.not, baslik: 'İki');
      });
      await t.longPress(find.text('Bir'));
      await t.pumpAndSettle();
      final y = t.getCenter(dugme('Sil'));
      for (var i = 0; i < 2; i++) {
        await t.tapAt(y);
      }
      await t.pumpAndSettle();
      expect(soru, findsOneWidget);
      await t.tap(dugme('Sil').last);
      await t.tap(dugme('Sil').last, warnIfMissed: false);
      await t.bekle();
      expect(d.sayfalar.single.baslik, 'İki');
      await bitir(t);
    },
  );

  // Başlık kaydırılınca saatin altına girmesin.
  var no = 0;
  for (final tema in ['koyu', 'acik']) {
    for (final (ad, yol) in [
      ('Ana sayfa', <Object>[]),
      ('Kitaplık', <Object>['Kitaplık']),
      ('Görevler', <Object>['Görevler']),
      ('Ayarlar', <Object>['Menü', 'Ayarlar']),
      ('Dil', <Object>['Menü', 'Ayarlar', gezgin.k('Dil')]),
      (
        'Hakkında',
        <Object>['Menü', 'Ayarlar', gezgin.k('{uygulama} hakkında')],
      ),
      (
        'Lisanslar',
        <Object>[
          'Menü',
          'Ayarlar',
          gezgin.k('{uygulama} hakkında'),
          gezgin.k('Lisanslar'),
        ],
      ),
      ('Resim sayfası', <Object>['Kitaplık', 'Tahta']),
      ('Ses sayfası', <Object>['Kitaplık', 'Ders kaydı']),
    ]) {
      no++;
      ekranda(
        'SA${'$no'.padLeft(2, '0')}',
        '$ad ($tema tema) açılıp yavaş yavaş aşağı kaydırılır',
        'Saatin ve pilin olduğu yer hep boş kalır, hiçbir yazı altına girmez',
        (t) async {
          gezgin.sahteler();
          d = (await t.runAsync(() => gezgin.doluDepo(tema)))!;
          await t.uygulamayiAc(d, boyut: const Size(360, 560), oran: 1);
          for (final a in yol) {
            await gezgin.bas(t, a is Pattern Function() ? a() : a as Pattern);
          }
          for (var i = 0; i < 7; i++) {
            final b = (await t.runAsync(() async {
              final v = RendererBinding.instance.renderViews.first;
              final l = v.debugLayer! as OffsetLayer;
              final r = await l.toImage(const Rect.fromLTWH(0, 0, 360, 34));
              return r.toByteData(format: ui.ImageByteFormat.rawRgba);
            }))!;
            // Aynı satırdaki noktalar hep aynı renkte olmalı.
            for (var y = 2; y < 34; y += 2) {
              final ilk = b.getUint32((y * 360 + 2) * 4);
              for (var x = 2; x < 358; x += 2) {
                final n = b.getUint32((y * 360 + x) * 4);
                expect(_fark(ilk, n), lessThan(14), reason: 'adım $i, $x $y');
              }
            }
            await t.dragFrom(const Offset(180, 380), const Offset(0, -33));
            await t.pumpAndSettle();
          }
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 12));
          await t.ilerle(4);
          await t.runAsync(d.kapat);
        },
      );
    }
  }

  ekranda(
    'SO13',
    'Silme sorusu 16 dilin hepsinde açılır (dar ekran, büyük yazı)',
    'Soru, açıklama ve iki düğme sığar',
    (t) async {
      addTearDown(() => Dil.simdi = Dil.tr);
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => d.sayfaEkle(SayfaTuru.not, baslik: 'Ad'));
      await t.uygulamayiAc(d, boyut: const Size(320, 640));
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.longPress(find.text('Ad').hitTestable());
      await t.pumpAndSettle();
      for (final x in Dil.values) {
        await t.runAsync(() => d.ayarYaz('dil', x.kod));
        await t.pumpAndSettle();
        await t.tap(dugme('Sil'.tr));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: x.name);
        expect(find.text('“{0}” silinsin mi?'.trp(['Ad'])), findsOneWidget);
        await t.tap(dugme('Vazgeç'.tr).last);
        await t.pumpAndSettle();
      }
      await bitir(t);
    },
  );
}

int _fark(int a, int b) {
  var e = 0;
  for (final k in [24, 16, 8]) {
    final f = (((a >> k) & 255) - ((b >> k) & 255)).abs();
    if (f > e) e = f;
  }
  return e;
}
