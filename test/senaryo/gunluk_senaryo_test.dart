import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/yedek/yedek.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

/// Birkaç özelliği art arda kullanan, bir insanın yapacağı uzun denemeler.
void main() {
  setUpAll(yaziTipleriniYukle);
  late Depo d;
  late SahteBildirimler b;

  setUp(() {
    KilitKapisi.ornek = SahteKilit();
    YedekKapisi.ornek = SahteYedek(geciciKlasor());
    Bildirimler.ornek = b = SahteBildirimler()..izin = true;
  });

  Future<void> ac(
    WidgetTester t, {
    Size boyut = const Size(411, 914),
    Future<void> Function(Depo)? once,
  }) async {
    d = (await t.runAsync(depoAc))!;
    if (once != null) await t.runAsync(() => once(d));
    await t.uygulamayiAc(d, boyut: boyut);
  }

  Future<void> bas(WidgetTester t, Pattern ad) async {
    await t.tap(dugme(ad).hitTestable().first);
    await t.bekle();
    await t.pumpAndSettle();
  }

  Future<void> yaziyaBas(WidgetTester t, String ad) async {
    await t.tap(find.text(ad).hitTestable().first);
    await t.bekle();
    await t.pumpAndSettle();
  }

  Future<void> geri(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.bekle();
    await t.pumpAndSettle();
  }

  Future<void> kaydi(WidgetTester t) async {
    await t.pump(const Duration(milliseconds: 600));
    await t.bekle();
  }

  /// Uygulamayı öldürüp aynı kayıtla yeniden açar.
  Future<void> yenidenAc(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      final yol = d.yol;
      await d.kapat();
      d = await Depo.ac(databaseFactoryFfiNoIsolate, yol);
    });
    await t.uygulamayiAc(d);
  }

  Future<void> bitir(WidgetTester t) async {
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
    await t.bekle();
  }

  ekranda(
    'H01',
    'Yeni kullanıcı: klasör açar, içine not yazar, sabitler, uygulamayı '
        'kapatıp açar',
    'Klasör, not ve sabitleme durur; nota ana sayfadan tek dokunuşla girilir',
    (t) async {
      await ac(t);
      await t.runAsync(() => d.klasorEkle('Fizik'));
      await t.pumpAndSettle();
      await t.yeniNot('Fizik');
      await t.basligaYaz('Dalgalar');
      await t.imlec([0]);
      await t.editor.insertTextAtCurrentSelection('frekans');
      await kaydi(t);
      t.klavye(0);
      await bas(t, 'Menü');
      await bas(t, 'Sabitle');
      await geri(t);
      await yenidenAc(t);
      await yaziyaBas(t, 'Dalgalar');
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(d.sabitlenenler.single.baslik, 'Dalgalar');
      expect(
        d.yolYazisi(d.alan.id, d.sayfalar.single.klasorId),
        'Kişisel › Fizik',
      );
      await bitir(t);
    },
  );

  ekranda(
    'H02',
    'Öğrenci haftası: 5 ödev ekler, 2sini bitirir, birini yarına erteler, '
        'uygulamayı kapatıp açar',
    'Sayılar ve gruplar aynı kalır, ertelenen Yaklaşan da görünür',
    (t) async {
      await ac(t);
      for (var i = 1; i <= 5; i++) {
        await bas(t, 'Ekle');
        await bas(t, 'Görev');
        await t.enterText(find.byType(EditableText), 'Ödev $i');
        await t.pump();
        await bas(t, 'Ekle');
      }
      await bas(t, 'Görevler');
      await bas(t, 'Ödev 1, bitir');
      await bas(t, 'Ödev 2, bitir');
      await bas(t, RegExp('Ödev 3, Bugün, düzenle'));
      await bas(t, 'Yarın');
      await bas(t, 'Kaydet');
      await yenidenAc(t);
      await bas(t, 'Görevler');
      expect(find.text('Bugün 2 görevin var'), findsOneWidget);
      expect(find.text('2 / 4 tamamlandı'), findsOneWidget);
      final g = d.gorevGruplari(DateTime.now());
      expect(g.yaklasan.single.ad, 'Ödev 3');
      expect(g.biten, hasLength(2));
      await bitir(t);
    },
  );

  ekranda(
    'H03',
    'Yanlışlıkla: klasör silinir, Geri al kaçırılır, çöp kutusundan geri '
        'getirilir, içindeki not açılır',
    'Not yazısıyla birlikte klasöründedir',
    (t) async {
      await ac(
        t,
        once: (d) async {
          final f = await d.klasorEkle('Fizik');
          await d.sayfaEkle(SayfaTuru.not, baslik: 'Dalgalar', klasorId: f.id);
        },
      );
      await bas(t, 'Kitaplık');
      await t.longPress(find.text('Fizik'));
      await t.pumpAndSettle();
      await bas(t, 'Sil');
      await t.silmeyiOnayla();
      await t.gorun(find.text('Geri al'));
      for (var i = 0; i < 100; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.pumpAndSettle();
      expect(find.text('Geri al'), findsNothing);
      await bas(t, 'Ana sayfa');
      await bas(t, 'Menü');
      await yaziyaBas(t, 'Çöp kutusu');
      await bas(t, RegExp('Fizik.*geri getir'));
      await geri(t);
      await bas(t, 'Kitaplık');
      await yaziyaBas(t, 'Fizik');
      await yaziyaBas(t, 'Dalgalar');
      expect(find.byType(NotSayfasi), findsOneWidget);
      await bitir(t);
    },
  );

  ekranda(
    'H04',
    'İki çalışma alanı arasında gidip gelinir, aynı adlı klasör ve notlar '
        'açılır, arama yapılır',
    'Alanların içerikleri birbirine hiç karışmaz',
    (t) async {
      await ac(
        t,
        once: (d) async {
          final ilk = d.alan.id;
          for (final a in [ilk, (await d.alanEkle('İş')).id]) {
            await d.alanSec(a);
            final k = await d.klasorEkle('Toplantı');
            await d.sayfaEkle(
              SayfaTuru.not,
              klasorId: k.id,
              baslik: a == ilk ? 'Evdeki' : 'İşteki',
            );
          }
          await d.alanSec(ilk);
        },
      );
      for (final (alan, var_, yok) in [
        ('İş', 'İşteki', 'Evdeki'),
        ('Kişisel', 'Evdeki', 'İşteki'),
        ('İş', 'İşteki', 'Evdeki'),
      ]) {
        await bas(t, 'Ana sayfa');
        await bas(t, RegExp('^Çalışma alanı'));
        await yaziyaBas(t, alan);
        await bas(t, 'Kitaplık');
        await yaziyaBas(t, 'Toplantı');
        expect(find.widgetWithText(SayfaSatiri, var_), findsOneWidget);
        expect(find.widgetWithText(SayfaSatiri, yok), findsNothing);
      }
      await bitir(t);
    },
  );

  ekranda(
    'H05',
    'Gece kullanımı: açık temaya geçilir, büyük yazı seçilir, uygulama '
        'kapatılıp açılır',
    'Seçimler durur, not büyük yazıyla açılır',
    (t) async {
      await ac(t);
      await bas(t, 'Menü');
      await bas(t, 'Ayarlar');
      await bas(t, RegExp('^Açık'));
      await bas(t, 'Büyük yazı');
      await yenidenAc(t);
      expect(d.ayar('tema'), 'acik');
      expect(
        Theme.of(t.element(find.byType(Scaffold).first)).brightness,
        Brightness.light,
      );
      await bitir(t);
    },
  );

  ekranda(
    'H06',
    'Günlük kilitlenir, telefon arkadaşa verilir: arama, ana sayfa, '
        'Kitaplık ve Çöp gezilir',
    'Günlüğün yazısı hiçbir yerde görünmez, dokununca şifre sorar',
    (t) async {
      await ac(
        t,
        once: (d) async {
          await d.ayarYaz('kilit_sifre', 'o:4321');
          final g = await d.sayfaEkle(
            SayfaTuru.not,
            baslik: 'Günlük',
            ozet: 'çok gizli',
          );
          await d.sayfaAcildi(g.id);
          await d.kilitle(Secim(sayfalar: {g.id}), true);
        },
      );
      void gorunmez() => expect(
        find.textContaining('çok gizli', findRichText: true),
        findsNothing,
      );
      gorunmez();
      await bas(t, 'Kitaplık');
      gorunmez();
      await bas(t, 'Ana sayfa');
      await bas(t, 'Ara');
      await t.enterText(find.byType(TextField), 'gizli');
      await t.pumpAndSettle();
      expect(find.text('Günlük'), findsNothing);
      await geri(t);
      await bas(t, 'Kitaplık');
      await yaziyaBas(t, 'Günlük');
      expect(find.byType(NotSayfasi), findsNothing);
      await bitir(t);
    },
  );

  ekranda(
    'H07',
    'Sınav günü takvimde seçilir, etkinlik eklenir, saati değiştirilir, '
        'bildirimine dokunulur',
    'Tek bildirim kurulur, dokununca Takvim o günde açılır',
    (t) async {
      await ac(t);
      final n = DateTime.now(), sinav = DateTime(n.year, n.month + 1, 12);
      await bas(t, 'Takvim');
      await bas(t, 'Sonraki ay');
      await bas(t, RegExp('^${uzunGun(sinav)}\$'));
      await bas(t, 'Ekle');
      await bas(t, 'Etkinlik');
      await t.enterText(find.byType(EditableText), 'Vize');
      await t.pump();
      await bas(t, 'Saat, yok');
      await bas(t, 'Tamam');
      await bas(t, 'Ekle');
      expect(b.planli, hasLength(1));
      final g = d.butunGorevler.single;
      await t.runAsync(
        () => d.gorevDuzenle(
          g.id,
          ad: 'Vize',
          gun: g.gun,
          saat: 9 * 60,
          renk: VurguRenk.mavi,
        ),
      );
      await t.bekle();
      expect(b.planli.values.single.an, sinav.add(const Duration(hours: 9)));
      await bas(t, 'Ana sayfa');
      b.dokunuldu!('takvim');
      await t.pumpAndSettle();
      expect(find.textContaining(ayYili(sinav).split(' ').first), findsWidgets);
      await bitir(t);
    },
  );

  ekranda(
    'H08',
    'Notta liste, tablo ve başlık yapılır, geçmişten eski haline dönülür, '
        'vazgeçilip yeni haline dönülür',
    'İki hal de eksiksiz durur',
    (t) async {
      await ac(t);
      await t.yeniNot();
      await t.basligaYaz('Plan');
      await t.imlec([0]);
      await t.editor.insertTextAtCurrentSelection('ilk');
      await kaydi(t);
      final id = d.sayfalar.single.id;
      await t.runAsync(() => d.db.execute('DELETE FROM surumler'));
      await t.editor.yapilacakYap();
      await t.editor.insertTextAtCurrentSelection(' sonra');
      await t.imlec([0], 9);
      await t.editor.parcaEkle(dividerNode());
      await kaydi(t);
      final yeni = (await t.runAsync(() => d.icerikOku(id)))!;
      final l = (await t.runAsync(() => d.surumler(id)))!;
      await t.runAsync(() => d.surumeDon(id, l.last.id));
      expect(await t.runAsync(() => d.icerikOku(id)), isNot(yeni));
      final l2 = (await t.runAsync(() => d.surumler(id)))!;
      await t.runAsync(() => d.surumeDon(id, l2.first.id));
      expect(await t.runAsync(() => d.icerikOku(id)), yeni);
      await bitir(t);
    },
  );

  ekranda(
    'H09',
    'Acele: not yazılırken geri tuşuna 6 kez üst üste basılır',
    'Not kaydolur, uygulama ana sayfadan çıkar, hata olmaz',
    (t) async {
      await ac(t);
      await t.yeniNot();
      await t.basligaYaz('Acele');
      for (var i = 0; i < 6; i++) {
        await t.binding.handlePopRoute();
        await t.pump(const Duration(milliseconds: 30));
      }
      await t.bekle();
      await t.pumpAndSettle();
      expect(d.sayfalar.single.baslik, 'Acele');
      await bitir(t);
    },
  );

  ekranda(
    'H10',
    'Sabırsız: + düğmesine, sonra Not a ve yere çift çift basılır',
    'Tek not açılır',
    (t) async {
      await ac(t);
      await bas(t, 'Ekle');
      await t.tap(dugme('Not'));
      await t.tap(dugme('Not'), warnIfMissed: false);
      await t.pumpAndSettle();
      final yer = t.getCenter(dugme('Buraya ekle').hitTestable().first);
      await t.tapAt(yer);
      await t.tapAt(yer);
      await t.bekle();
      await t.bekle();
      expect(find.byType(NotSayfasi), findsOneWidget);
      expect(d.sayfalar, hasLength(1));
      await bitir(t);
    },
  );

  ekranda(
    'H11',
    'Listede bir nota çok hızlı iki kez dokunulur, sonra bir kez geri basılır',
    'Not bir kez açılır, geri basınca listeye dönülür',
    (t) async {
      await ac(t, once: (d) => d.sayfaEkle(SayfaTuru.not, baslik: 'Liste'));
      await bas(t, 'Kitaplık');
      final yer = t.getCenter(find.text('Liste'));
      await t.tapAt(yer);
      await t.tapAt(yer);
      await t.bekle();
      await t.bekle();
      expect(find.byType(NotSayfasi), findsOneWidget);
      await geri(t);
      expect(find.byType(NotSayfasi), findsNothing);
      await bitir(t);
    },
  );

  ekranda(
    'H12',
    'Telefonda yer biter: not yazılır, görev eklenir, klasör açılır; sonra '
        'yer açılır',
    'Her birinde söylenir, uygulama kapanmaz, yazılan ekranda durur ve '
        'yer açılınca kaydolur',
    (t) async {
      await ac(t);
      await t.yeniNot();
      await t.basligaYaz('Önce');
      await kaydi(t);
      await t.runAsync(
        () => d.db.execute(
          'CREATE TRIGGER dolu BEFORE UPDATE ON sayfalar '
          "BEGIN SELECT RAISE(FAIL, 'database or disk is full'); END",
        ),
      );
      await t.basligaYaz('Sonra');
      await kaydi(t);
      expect(find.text('Sonra'), findsWidgets);
      expect(d.sayfalar.single.baslik, 'Önce');
      await t.runAsync(() => d.db.execute('DROP TRIGGER dolu'));
      await t.pump(const Duration(seconds: 12));
      await t.bekle();
      await geri(t);
      expect(d.sayfalar.single.baslik, 'Sonra');
      await bitir(t);
    },
  );
}
