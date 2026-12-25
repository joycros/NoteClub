import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/notlar/surum_gecmisi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

/// Sürüm geçmişi: en çok 20 eski hal, çıkınca saklama, temizleme.
void main() {
  setUpAll(yaziTipleriniYukle);
  late Depo d;

  Future<void> yaz(String id, String s) =>
      d.sayfaKaydet(id, icerik: s, ozet: s);

  /// Not açılıp değiştirilip çıkılmış gibi.
  Future<void> yazCik(String id, String s) async {
    await yaz(id, s);
    await d.cikistaSakla(id);
  }

  Future<void> saatIlerle([int dk = 11]) => d.db.execute(
    'UPDATE surumler SET alinma = alinma - ${dk * 60000}, '
    'zaman = zaman - ${dk * 60000}',
  );

  Future<List<String>> ozetler(String id) async => [
    for (final s in await d.surumler(id)) s.ozet,
  ];

  Future<int> kayit([String? id]) async =>
      (await d.db.rawQuery(
            'SELECT count(*) AS n FROM surumler'
            '${id == null ? '' : " WHERE sayfa_id = '$id'"}',
          )).single['n']!
          as int;

  /// v1.0.0'dan kalmış gibi [n] eski hal ekler.
  Future<void> eskiHaller(String id, int n) async {
    final z = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < n; i++) {
      await d.db.insert('surumler', {
        'id': '$id-${'$i'.padLeft(3, '0')}',
        'sayfa_id': id,
        'baslik': 'E',
        'icerik': 'eski $i',
        'ozet': 'eski $i',
        'zaman': z - (n - i) * 3600000,
        'alinma': z - (n - i) * 3600000,
      });
    }
  }

  group('saklama', () {
    setUp(() async => d = await depoAc());
    tearDown(() => d.kapat());

    senaryo(
      'S01',
      'v1.0.0’dan kalma 50 eski hali olan nota güncellemeden sonra bakılır',
      'En yeni 20’si görünür',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, icerik: 'şimdi');
        await eskiHaller(n.id, 50);
        final l = await ozetler(n.id);
        expect(l, [for (var i = 49; i >= 30; i--) 'eski $i']);
      },
    );

    senaryo(
      'S02',
      '50 eski hali olan notun yazısı güncellemeden sonra değiştirilir',
      'Fazla eskiler silinir, en yeniler ve yazmadan önceki hal durur',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, icerik: 'şimdi');
        await d.sayfaKaydet(n.id, ozet: 'şimdi');
        await eskiHaller(n.id, 50);
        await yaz(n.id, 'yeni');
        final l = await ozetler(n.id);
        expect(l, hasLength(20));
        expect(l.take(2), ['şimdi', 'eski 49']);
        expect(await kayit(n.id), 20);
        expect(await d.icerikOku(n.id), 'yeni');
      },
    );

    senaryo(
      'S03',
      'Üç notun 50, 35 ve 5 eski hali varken uygulama açılışta temizlik yapar',
      '20, 20 ve 5 kalır; hiç açılmayan notlar da yer kaplamaz',
      () async {
        final l = <String, int>{};
        for (final n in [50, 35, 5]) {
          final s = await d.sayfaEkle(SayfaTuru.not, icerik: 'x$n');
          await eskiHaller(s.id, n);
          l[s.id] = n;
        }
        await d.dosyalariTemizle();
        for (final MapEntry(:key, :value) in l.entries) {
          expect(await kayit(key), value > 20 ? 20 : value);
          expect((await ozetler(key)).first, 'eski ${value - 1}');
        }
      },
    );

    senaryo(
      'S04',
      'Not 30 kez açılıp değiştirilip kapatılır',
      'En çok 20 hal saklanır, hepsi farklı ve en yeniden eskiye sıralıdır',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        for (var i = 0; i < 30; i++) {
          await yazCik(n.id, 'yazı $i');
        }
        expect(await kayit(n.id), 20);
        // En yeni kayıt notun şimdiki halidir, eski diye gösterilmez.
        expect(await ozetler(n.id), [for (var i = 28; i >= 10; i--) 'yazı $i']);
      },
    );

    senaryo(
      'S05',
      'On dakika dolmadan üç kez girilip değiştirilip çıkılır',
      'Her çıkıştaki hal ayrı ayrı durur',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        for (final x in ['bir', 'iki', 'üç']) {
          await yazCik(n.id, x);
        }
        expect(await ozetler(n.id), ['iki', 'bir']);
      },
    );

    senaryo(
      'S06',
      'On dakikalık kayıt alındıktan hemen sonra bir harf daha yazılıp çıkılır',
      'Kayıttaki hal ile çıkıştaki hal ayrı durur, kaybolan olmaz',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, icerik: 'a');
        await d.sayfaKaydet(n.id, ozet: 'a');
        await yaz(n.id, 'ab');
        await yazCik(n.id, 'abc');
        expect(await ozetler(n.id), ['a']);
        await saatIlerle();
        await yaz(n.id, 'abcd');
        expect(await ozetler(n.id), ['abc', 'a']);
      },
    );

    senaryo(
      'S07',
      'Çıkışta saklanan nota bir saat sonra girilip harf harf yazılır',
      'Yarım yazılar araya girmez, yalnız bir saat önceki hal görünür',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        await yazCik(n.id, 'dün');
        await saatIlerle(60);
        for (var i = 1; i <= 8; i++) {
          await yaz(n.id, 'dün${'x' * i}');
        }
        expect(await ozetler(n.id), ['dün']);
      },
    );

    senaryo(
      'S08',
      'Değişiklik geri alınıp eski haliyle çıkılır, bu beş kez yapılır',
      'Aynı hal üst üste saklanmaz',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        await yazCik(n.id, 'aynı');
        for (var i = 0; i < 5; i++) {
          await yaz(n.id, 'başka');
          await yazCik(n.id, 'aynı');
        }
        expect(await kayit(n.id), 1);
        expect(await ozetler(n.id), isEmpty);
      },
    );

    senaryo(
      'S09',
      'Yalnız notun adı değiştirilip çıkılır',
      'Eski adıyla olan hal geçmişte durur, dönünce adı da döner',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, baslik: 'Taslak');
        await yazCik(n.id, 'metin');
        await d.sayfaKaydet(n.id, baslik: 'Rapor');
        await d.cikistaSakla(n.id);
        final l = await d.surumler(n.id);
        expect(l.single.baslik, 'Taslak');
        await d.surumeDon(n.id, l.single.id);
        expect(d.sayfa(n.id)!.baslik, 'Taslak');
        expect(await d.icerikOku(n.id), 'metin');
      },
    );

    senaryo(
      'S10',
      'Eski hale dönülür, sonra yeni haline, sonra yine eskiye dönülür',
      'Hiçbiri kaybolmaz',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        await yazCik(n.id, 'eski');
        await yazCik(n.id, 'yeni');
        for (var i = 0; i < 6; i++) {
          final hedef = i.isEven ? 'eski' : 'yeni';
          final l = await d.surumler(n.id);
          final s = l.firstWhere((x) => x.ozet == hedef);
          expect(await d.surumeDon(n.id, s.id), isTrue);
          expect(await d.icerikOku(n.id), hedef);
        }
      },
    );

    senaryo(
      'S11',
      'Bir notun geçmişi temizlenir, yanında iki not daha vardır',
      'Not aynen durur, diğerlerinin geçmişine dokunulmaz',
      () async {
        final l = [
          for (var i = 0; i < 3; i++)
            await d.sayfaEkle(SayfaTuru.not, baslik: 'N$i'),
        ];
        for (final n in l) {
          await yazCik(n.id, 'bir');
          await yazCik(n.id, 'iki');
        }
        await d.gecmisiTemizle(l[1].id);
        expect(await ozetler(l[1].id), isEmpty);
        expect(await kayit(l[1].id), 0);
        expect(await d.icerikOku(l[1].id), 'iki');
        expect(d.sayfa(l[1].id)!.baslik, 'N1');
        expect(await ozetler(l[0].id), ['bir']);
        expect(await ozetler(l[2].id), ['bir']);
      },
    );

    senaryo(
      'S12',
      'Geçmiş temizlendikten sonra nota yazmaya devam edilir',
      'Geçmiş yeniden birikmeye başlar',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        await yazCik(n.id, 'bir');
        await yazCik(n.id, 'iki');
        await d.gecmisiTemizle(n.id);
        await yazCik(n.id, 'üç');
        expect(await ozetler(n.id), ['iki']);
      },
    );

    senaryo(
      'S13',
      'Boş geçmiş temizlenir, olmayan bir eski hal silinir, ona dönülmek '
          'istenir',
      'Hata çıkmaz, not değişmez, boşuna yeni kayıt oluşmaz',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, icerik: 'dur');
        await d.gecmisiTemizle(n.id);
        await d.surumSil('yok');
        expect(await d.surumeDon(n.id, 'yok'), isFalse);
        expect(await d.surumIcerigi('yok'), isNull);
        expect(await d.icerikOku(n.id), 'dur');
        expect(await kayit(), 0);
      },
    );

    senaryo(
      'S14',
      'Kaydı 1 MB olan not beş kez değiştirilip çıkılır',
      'Bütün halleri eksiksiz geri gelir',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        final uzun = 'ş' * 500000;
        for (var i = 0; i < 5; i++) {
          await yazCik(n.id, '$uzun$i');
        }
        final l = await d.surumler(n.id);
        expect(l, hasLength(4));
        expect(await d.surumIcerigi(l.last.id), '${uzun}0');
      },
    );

    senaryo(
      'S17',
      '20 eski hal doluyken listenin en altındaki en eski hale dönülür',
      'Yer açmak için o hal silinmez, not gerçekten ona döner',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not, icerik: 'şimdi');
        await d.sayfaKaydet(n.id, ozet: 'şimdi');
        await eskiHaller(n.id, 20);
        final l = await d.surumler(n.id);
        expect(l.last.ozet, 'eski 0');
        expect(await d.surumeDon(n.id, l.last.id), isTrue);
        expect(await d.icerikOku(n.id), 'eski 0');
        expect(d.sayfa(n.id)!.ozet, 'eski 0');
        expect((await ozetler(n.id)).first, 'şimdi');
      },
    );

    senaryo(
      'S15',
      'Çizim ve resim sayfaları için çıkışta saklama istenir',
      'Geçmiş yalnız notlarda tutulur',
      () async {
        final c = await d.sayfaEkle(SayfaTuru.cizim, icerik: 'x');
        await d.cikistaSakla(c.id);
        expect(await kayit(), 0);
      },
    );

    senaryo(
      'S16',
      'Not kalıcı silinir',
      'Çıkışta saklanan halleri de silinir',
      () async {
        final n = await d.sayfaEkle(SayfaTuru.not);
        await yazCik(n.id, 'bir');
        await yazCik(n.id, 'iki');
        await d.sil(Secim(sayfalar: {n.id}));
        expect(await kayit(), 2);
        await d.copuBosalt();
        expect(await kayit(), 0);
      },
    );
  });

  group('ekranda', () {
    setUp(() => Bildirimler.ornek = SahteBildirimler()..izin = true);

    Future<String> ac(WidgetTester t, [List<String> haller = const []]) async {
      d = (await t.runAsync(depoAc))!;
      final n = (await t.runAsync(
        () => d.sayfaEkle(SayfaTuru.not, baslik: 'Liste'),
      ))!;
      await t.runAsync(() async {
        for (final h in haller) {
          await yazCik(n.id, h);
        }
      });
      await t.uygulamayiAc(d);
      return n.id;
    }

    Future<void> gir(WidgetTester t, String id) async {
      sayfaAc(Kabuk.anahtar.currentContext!, id).ignore();
      await t.bekle();
      await t.bekle();
    }

    Future<void> geri(WidgetTester t) async {
      await t.binding.handlePopRoute();
      await t.bekle();
      await t.bekle();
    }

    Future<void> gecmiseGir(WidgetTester t) async {
      await t.tap(dugme('Menü').last);
      await t.pumpAndSettle();
      await t.tap(dugme('Sürüm geçmişi'));
      await t.bekle();
      await t.bekle();
    }

    Finder satir(String s) => find.descendant(
      of: find.byType(SurumGecmisi),
      matching: find.textContaining(s),
    );

    Future<void> bitir(WidgetTester t) async {
      await t.pump(const Duration(seconds: 8));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    }

    ekranda(
      'S20',
      'Nota girilip hiç dokunmadan çıkılır, bu üç kez yapılır',
      'Geçmişe hiçbir şey eklenmez',
      (t) async {
        final id = await ac(t);
        for (var i = 0; i < 3; i++) {
          await gir(t, id);
          await geri(t);
        }
        expect(await t.runAsync(kayit), 0);
        await bitir(t);
      },
    );

    ekranda(
      'S21',
      'Nota yazılıp hemen çıkılır, yeniden girilip biraz daha yazılır',
      'İlk çıkıştaki hal geçmişte görünür, dokununca açılır ve ona dönülür',
      (t) async {
        final id = await ac(t);
        await gir(t, id);
        await t.imlec([0]);
        await t.editor.insertTextAtCurrentSelection('süt');
        t.klavye(0);
        await geri(t);
        await gir(t, id);
        await t.imlec([0], 3);
        await t.editor.insertTextAtCurrentSelection(' ekmek');
        await t.pump(const Duration(milliseconds: 600));
        await t.bekle();
        t.klavye(0);
        await t.pumpAndSettle();
        await gecmiseGir(t);
        await t.tap(satir('süt'));
        await t.bekle();
        await t.bekle();
        await t.tap(dugme('Bu hale dön'));
        await t.bekle();
        await t.bekle();
        expect(find.byType(SurumGecmisi), findsNothing);
        expect(d.sayfa(id)!.ozet, 'süt');
        // Dönüldükten sonra dokunmadan çıkmak yeni kayıt eklemez.
        final n = await t.runAsync(kayit);
        await geri(t);
        expect(await t.runAsync(kayit), n);
        await bitir(t);
      },
    );

    ekranda(
      'S22',
      'Yeni not açılıp boş bırakılır, sonra yalnız adı yazılıp çıkılır',
      'Boş not iz bırakmaz; adı olan not durur, geçmişi boş görünür',
      (t) async {
        d = (await t.runAsync(depoAc))!;
        await t.uygulamayiAc(d);
        await t.yeniNot();
        await geri(t);
        expect(d.sayfalar, isEmpty);
        expect(await t.runAsync(kayit), 0);
        await t.yeniNot();
        await t.basligaYaz('Adı var');
        await geri(t);
        final id = d.sayfalar.single.id;
        await gir(t, id);
        await gecmiseGir(t);
        expect(find.text('Henüz eski hali yok'), findsOneWidget);
        expect(dugme('Geçmişi temizle'), findsNothing);
        await bitir(t);
      },
    );

    ekranda(
      'S23',
      'Geçmişi temizle denir, önce Vazgeç, sonra Temizle seçilir',
      'Vazgeçince hepsi durur; temizleyince liste boşalır, not aynen kalır',
      (t) async {
        final id = await ac(t, ['bir', 'iki', 'üç']);
        await gir(t, id);
        await gecmiseGir(t);
        await t.tap(dugme('Geçmişi temizle'));
        await t.pumpAndSettle();
        await t.tap(dugme('Vazgeç'));
        await t.bekle();
        expect(satir('bir'), findsOneWidget);
        await t.tap(dugme('Geçmişi temizle'));
        await t.pumpAndSettle();
        await t.tap(dugme('Temizle'));
        await t.bekle();
        await t.bekle();
        expect(find.text('Henüz eski hali yok'), findsOneWidget);
        expect(dugme('Geçmişi temizle'), findsNothing);
        expect(d.sayfa(id)!.ozet, 'üç');
        await bitir(t);
      },
    );

    ekranda(
      'S24',
      'Bir eski hale basılı tutulur, Sil denir',
      'Yalnız o hal gider, diğerleri ve not durur',
      (t) async {
        final id = await ac(t, ['bir', 'iki', 'üç', 'dört']);
        await gir(t, id);
        await gecmiseGir(t);
        await t.longPress(satir('iki'));
        await t.pumpAndSettle();
        expect(find.text('Bu eski hal silinsin mi?'), findsOneWidget);
        await t.tap(dugme('Sil').last);
        await t.bekle();
        await t.bekle();
        expect(satir('iki'), findsNothing);
        expect(satir('bir'), findsOneWidget);
        expect(satir('üç'), findsOneWidget);
        expect(d.sayfa(id)!.ozet, 'dört');
        await bitir(t);
      },
    );

    ekranda(
      'S25',
      'Bir eski hal açıkken geçmiş başka yerden temizlenir, Bu hale dön denir',
      'Not bozulmaz; “artık yok” denip boş listeye dönülür',
      (t) async {
        final id = await ac(t, ['bir', 'iki']);
        await gir(t, id);
        await gecmiseGir(t);
        await t.tap(satir('bir'));
        await t.bekle();
        await t.bekle();
        await t.runAsync(() => d.gecmisiTemizle(id));
        await t.tap(dugme('Bu hale dön'));
        await t.bekle();
        await t.bekle();
        expect(find.text('Bu eski hal artık yok'), findsOneWidget);
        expect(find.text('Henüz eski hali yok'), findsOneWidget);
        expect(d.sayfa(id)!.ozet, 'iki');
        await bitir(t);
      },
    );

    ekranda(
      'S26',
      'Bu hale dön düğmesine iki kez hızla basılır',
      'Bir kez döner, nota gelinir, not açık kalır',
      (t) async {
        final id = await ac(t, ['bir', 'iki']);
        await gir(t, id);
        await gecmiseGir(t);
        await t.tap(satir('bir'));
        await t.bekle();
        await t.bekle();
        final yer = t.getCenter(dugme('Bu hale dön'));
        await t.tapAt(yer);
        await t.tapAt(yer);
        await t.bekle();
        await t.bekle();
        expect(d.sayfa(id)!.ozet, 'bir');
        expect(find.byType(AppFlowyEditor), findsOneWidget);
        expect(find.byType(SurumGecmisi), findsNothing);
        await bitir(t);
      },
    );

    ekranda(
      'S27',
      '20 eski hal varken %200 yazıyla küçük telefonda listeye bakılır',
      'Taşma olmaz, en alttaki hale kadar inilir',
      (t) async {
        final id = await ac(t, [for (var i = 0; i < 25; i++) 'hal $i']);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        t.view.physicalSize = const Size(320, 568) * t.view.devicePixelRatio;
        await t.pumpAndSettle();
        final baglam = Kabuk.anahtar.currentContext!;
        Navigator.of(baglam).push(SurumGecmisi.yol(id)).ignore();
        await t.bekle();
        await t.bekle();
        await t.scrollUntilVisible(
          satir('hal 5'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(t.takeException(), isNull);
        expect(satir('hal 4'), findsNothing);
        await bitir(t);
      },
    );
  });
}
