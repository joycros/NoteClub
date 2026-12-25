import 'package:appflowy_editor/appflowy_editor.dart' show AppFlowyEditor;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kimlik.dart';
import 'package:noteclub/ana/ana_bolumler.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/ayarlar/ayarlar_sayfasi.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/yedek/yedek.dart';

import '../genel/gezgin.dart';
import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(sahteler);
  late Depo d;

  Future<void> ac(
    WidgetTester t, {
    Map<String, String> ayar = const {},
    Size boyut = const Size(411, 914),
  }) async {
    d = (await t.runAsync(depoAc))!;
    await t.runAsync(() async {
      for (final MapEntry(:key, :value) in ayar.entries) {
        await d.ayarYaz(key, value);
      }
      await d.sayfaEkle(SayfaTuru.not, baslik: 'Liste', ozet: 'süt');
    });
    await t.uygulamayiAc(d, boyut: boyut);
  }

  Future<void> bas_(WidgetTester t, Pattern ad) async {
    await bas(t, ad);
    await t.pumpAndSettle();
  }

  Future<void> ayarlar(WidgetTester t) async {
    await bas_(t, 'Menü');
    await bas_(t, 'Ayarlar');
  }

  Finder anahtar(String ad) =>
      find.byWidgetPredicate((w) => w is Anahtar && w.etiket == ad);

  ekranda(
    'A01',
    'Ayar kaydı bütünüyle bozulur: tema "mor", yazı "dev", görünüm "x", '
        'süre "sonsuz"',
    'Uygulama baştaki ayarlarla açılır',
    (t) async {
      await ac(
        t,
        ayar: {
          for (final k in [
            'tema',
            'yazi_boyutu',
            'gorunum',
            'siralama',
            'takvim',
            'klasor_rengi',
            'klasor_rengi_secilen',
            'alt_klasor_rengi',
            'kilit_sure',
            'kilit_hane',
            'alan',
            'ana_bolumler',
            'cizim_araclari',
          ])
            k: 'bozuk{',
        },
      );
      for (final s in Sekme.values) {
        Kabuk.anahtar.currentState!.sekmeSec(s);
        await t.pumpAndSettle();
      }
      await t.runAsync(() => d.klasorEkle('Yeni'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Yeni'), findsNothing);
    },
  );

  ekranda(
    'A02',
    'Ana sayfadaki bütün bölümler kapatılır',
    'Ana sayfa boş ama çalışır, Özelleştir ile geri açılır',
    (t) async {
      await ac(t);
      await bas_(t, 'Menü');
      await bas_(t, 'Ana sayfayı özelleştir');
      final n = find.byType(Anahtar).evaluate().length;
      for (var i = 0; i < n; i++) {
        await t.tap(find.byType(Anahtar).at(i));
        await t.pumpAndSettle();
      }
      expect(d.anaBolumler.any((b) => b.acik), isFalse);
      await bas_(t, 'Sıfırla');
      expect(d.anaBolumler.every((b) => b.acik), isTrue);
    },
  );

  ekranda(
    'A03',
    'Otomatik yedek satırının yazısına, sonra düğmesine basılır',
    'İkisi de aynı işi yapar: kapanır, açılır',
    (t) async {
      await ac(t);
      await ayarlar(t);
      await t.tap(find.text('Her gece telefona kaydeder'));
      await t.pumpAndSettle();
      expect(d.ayar('yedek_otomatik'), '0');
      await t.tap(anahtar('Otomatik yedek'));
      await t.pumpAndSettle();
      expect(d.ayar('yedek_otomatik'), isNot('0'));
    },
  );

  ekranda(
    'A04',
    'Aç kapa düğmesine 9 kez hızlı hızlı basılır',
    'Son hali doğrudur, kayıtla ekran aynıdır',
    (t) async {
      await ac(t);
      await ayarlar(t);
      for (var i = 0; i < 9; i++) {
        await t.tap(anahtar('Otomatik yedek'));
        await t.pump(const Duration(milliseconds: 20));
        await t.ilerle(1);
      }
      await t.pumpAndSettle();
      final acik = t.widget<Anahtar>(anahtar('Otomatik yedek')).acik;
      expect(d.ayar('yedek_otomatik') != '0', acik);
      expect((YedekKapisi.ornek as SahteYedek).otomatikAcik, acik);
      expect(acik, isFalse);
    },
  );

  ekranda(
    'A05',
    'Ayarların en içine girilip geri tuşuyla tek tek çıkılır',
    'Her basışta bir önceki sayfa gelir, sonunda ana sayfa',
    (t) async {
      await ac(t);
      await ayarlar(t);
      await bas_(t, RegExp('^Klasör renkleri'));
      expect(find.text('Yeni klasör'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(AyarlarSayfasi), findsOneWidget);
      expect(find.text('Yeni klasör'), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(AyarlarSayfasi), findsNothing);
      expect(dugme('Ekle').hitTestable(), findsWidgets);
    },
  );

  ekranda(
    'A06',
    'Not açıkken yazı boyutu Büyük, Küçük ve Orta yapılmış olarak girilir',
    'Notun yazısı her birinde farklı boydadır, not değişmez',
    (t) async {
      await ac(t);
      final boylar = <double>{};
      for (final b in ['kucuk', 'orta', 'buyuk']) {
        await t.runAsync(() => d.ayarYaz('yazi_boyutu', b));
        await t.pumpAndSettle();
        await t.tap(find.text('Liste').first);
        await t.bekle();
        await t.bekle();
        boylar.add(
          t
              .widget<AppFlowyEditor>(find.byType(AppFlowyEditor))
              .editorStyle
              .textStyleConfiguration
              .text
              .fontSize!,
        );
        await t.binding.handlePopRoute();
        await t.bekle();
      }
      expect(boylar, hasLength(3));
      expect(d.sayfalar.single.baslik, 'Liste');
    },
  );

  ekranda(
    'A07',
    'Not açıkken tema değişir',
    'Not açık kalır, yazılan kaybolmaz',
    (t) async {
      await ac(t);
      await t.tap(find.text('Liste').first);
      await t.bekle();
      await t.bekle();
      await t.basligaYaz('Liste 2');
      await t.runAsync(() => d.ayarYaz('tema', 'acik'));
      await t.pumpAndSettle();
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(find.text('Liste 2'), findsWidgets);
      await t.binding.handlePopRoute();
      await t.bekle();
      expect(d.sayfalar.single.baslik, 'Liste 2');
    },
  );

  ekranda(
    'A08',
    'Şimdi yedekle ye çift basılır',
    'Uygulama donmaz, sonuç bir kez söylenir',
    (t) async {
      await ac(t);
      await ayarlar(t);
      final f = dugme(RegExp('^Şimdi yedekle'));
      await t.tap(f);
      await t.tap(f, warnIfMissed: false);
      await t.bekle();
      expect(find.textContaining('Belgeler › $uygulamaAdi'), findsOneWidget);
    },
  );

  for (final (i, (yazi, boyut)) in const [
    (.85, Size(411, 914)),
    (1.15, Size(360, 640)),
    (1.5, Size(360, 740)),
    (2.0, Size(411, 914)),
    (2.0, Size(280, 653)),
  ].indexed) {
    ekranda(
      'A${'${i + 9}'.padLeft(2, '0')}',
      'Telefonun yazı boyu %${(yazi * 100).round()}, ekranı '
          '${boyut.width.toInt()}x${boyut.height.toInt()} iken dört sekme, '
          '+ menüsü, Ayarlar ve bir not gezilir',
      'Taşma olmaz, düğmelere basılabilir',
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = yazi;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await ac(t, boyut: boyut);
        for (final s in Sekme.values) {
          Kabuk.anahtar.currentState!.sekmeSec(s);
          await t.pumpAndSettle();
        }
        Kabuk.anahtar.currentState!.sekmeSec(Sekme.ana);
        await t.pumpAndSettle();
        await bas_(t, 'Ekle');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await ayarlar(t);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await t.yeniNot();
        expect(find.byType(NotSayfasi), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
