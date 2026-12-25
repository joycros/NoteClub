import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/kitaplik/kitaplik_ayari.dart';
import 'package:noteclub/kitaplik/kitaplik_islemleri.dart';
import 'package:noteclub/kitaplik/klasor_sec.dart';
import 'package:noteclub/kitaplik/klasor_simgesi.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/ortak/simgeler.dart';
import 'package:noteclub/ses/ses_ekle.dart';
import 'package:noteclub/veri/modeller.dart';

import '../genel/gezgin.dart' show sahteler;
import '../yardimci.dart';
import 'senaryo.dart';

/// Adım adım klasör seçme (ekleme ve taşıma) ile Kitaplık menüsü.
void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(sahteler);
  late Depo d;

  Future<void> ac(
    WidgetTester t, {
    Future<void> Function()? once,
    Size boyut = const Size(411, 914),
  }) async {
    d = (await t.runAsync(depoAc))!;
    if (once != null) await t.runAsync(once);
    await t.uygulamayiAc(d, boyut: boyut, alt: 16);
  }

  Future<void> bas(WidgetTester t, Pattern ad) async {
    await t.tap(dugme(ad).hitTestable().last);
    await t.bekle();
  }

  Future<void> geri(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.bekle();
  }

  Future<void> tasiAc(WidgetTester t, String ad) async {
    await t.longPress(find.text(ad).hitTestable().first);
    await t.pumpAndSettle();
    await bas(t, 'Taşı');
  }

  Future<void> bitir(WidgetTester t) async {
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
    await t.bekle();
    await t.runAsync(d.kapat);
  }

  Finder acikYer(String ad) => dugme('Açık yer: $ad');
  Klasor kl(String ad) {
    Klasor? bul(String? ust) {
      for (final k in d.klasorler(ustId: ust)) {
        if (k.ad == ad) return k;
        if (bul(k.id) case final a?) return a;
      }
      return null;
    }

    return bul(null)!;
  }

  bool calisir(WidgetTester t, String ad) =>
      t.widget<Dokun>(dugme(ad).last).onTap != null;

  Future<void> okul() async {
    final f = await d.klasorEkle('Fizik');
    await d.klasorEkle('Kimya');
    final e = await d.klasorEkle('Elektrik', ustId: f.id);
    await d.klasorEkle('Devreler', ustId: e.id);
    await d.sayfaEkle(SayfaTuru.not, klasorId: e.id, baslik: 'Ohm');
    await d.sayfaEkle(SayfaTuru.not, baslik: 'Liste');
  }

  group('nereye eklensin', () {
    ekranda(
      'B01',
      'Ana sayfada + ve Not a basılır, hiç klasöre girmeden Buraya ekle denir',
      'Not en üste, hiçbir klasöre girmeden eklenir',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        expect(acikYer('Kişisel'), findsOneWidget);
        await bas(t, 'Buraya ekle');
        await t.basligaYaz('Üstte');
        await geri(t);
        final s = d.sayfalar.singleWhere((s) => s.baslik == 'Üstte');
        expect(s.klasorId, isNull);
        await bitir(t);
      },
    );

    ekranda(
      'B02',
      'Kitaplık’ta Fizik › Elektrik açıkken + ve Not a basılır',
      'Seçim Elektrik’te başlar, tek dokunuşla oraya eklenir',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await t.tap(find.text('Fizik'));
        await t.pumpAndSettle();
        await t.tap(find.text('Elektrik'));
        await t.pumpAndSettle();
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        expect(acikYer('Elektrik'), findsOneWidget);
        await bas(t, 'Buraya ekle');
        await t.basligaYaz('Direnç');
        await geri(t);
        final s = d.sayfalar.singleWhere((s) => s.baslik == 'Direnç');
        expect(s.klasorId, kl('Elektrik').id);
        await bitir(t);
      },
    );

    ekranda(
      'B03',
      'Kitaplık’ta Fizik açık bırakılıp ana sayfadan + ile not eklenir',
      'Ana sayfadan hep en üstte başlar',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await t.tap(find.text('Fizik'));
        await t.pumpAndSettle();
        await bas(t, 'Ana sayfa');
        await bas(t, 'Ekle');
        await bas(t, 'Çizim');
        expect(acikYer('Kişisel'), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'B04',
      'Üç kat inilir, geri tuşuna dört kez basılır',
      'Her basış bir kat çıkar, sonra Ekle menüsüne döner, sonra kapanır',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        for (final ad in ['Fizik', 'Elektrik', 'Devreler']) {
          await bas(t, RegExp('^$ad, '));
          expect(acikYer(ad), findsOneWidget);
        }
        for (final ad in ['Elektrik', 'Fizik', 'Kişisel']) {
          await geri(t);
          expect(acikYer(ad), findsOneWidget);
        }
        await geri(t);
        expect(find.byType(KlasorSecici), findsNothing);
        expect(dugme('Etkinlik'), findsOneWidget);
        await geri(t);
        expect(dugme('Etkinlik'), findsNothing);
        expect(find.text('Bugün'), findsWidgets);
        await bitir(t);
      },
    );

    ekranda(
      'B05',
      'Üç kat inilip yoldaki Fizik adına, sonra Kişisel’e dokunulur',
      'Ara katlar atlanıp doğrudan oraya dönülür',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        for (final ad in ['Fizik', 'Elektrik', 'Devreler']) {
          await bas(t, RegExp('^$ad, '));
        }
        await bas(t, 'Fizik yerine dön');
        expect(acikYer('Fizik'), findsOneWidget);
        expect(dugme(RegExp('^Elektrik, ')), findsOneWidget);
        await bas(t, 'Kişisel yerine dön');
        expect(acikYer('Kişisel'), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'B06',
      'Boş klasöre girilir, orada Yeni klasör açılır, içine not eklenir',
      'Yeni klasörün içine girilir, not oraya gider',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        await bas(t, RegExp('^Kimya, '));
        expect(find.text('Burada başka klasör yok'), findsOneWidget);
        await bas(t, 'Yeni klasör');
        expect(find.text('Kişisel › Kimya'), findsOneWidget);
        await t.enterText(find.byType(TextField), 'Organik');
        await t.pumpAndSettle();
        await t.tap(find.text('Ekle').last);
        await t.bekle();
        await t.bekle();
        expect(acikYer('Organik'), findsOneWidget);
        await bas(t, 'Buraya ekle');
        await t.basligaYaz('Karbon');
        await geri(t);
        final o = kl('Organik');
        expect(o.ustId, kl('Kimya').id);
        expect(d.klasorSayfalari(o.id).single.baslik, 'Karbon');
        await bitir(t);
      },
    );

    ekranda(
      'B07',
      'Yeni klasör penceresi açılıp vazgeçilir',
      'Aynı klasörde kalınır, klasör eklenmez',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        await bas(t, RegExp('^Fizik, '));
        await bas(t, 'Yeni klasör');
        await geri(t);
        expect(acikYer('Fizik'), findsOneWidget);
        expect(d.klasorler(ustId: kl('Fizik').id), hasLength(1));
        await bitir(t);
      },
    );

    ekranda(
      'B08',
      'Pencere Elektrik’teyken Elektrik, sonra Fizik silinir',
      'Hâlâ duran en yakın üst klasöre çıkılır, not kaybolmaz',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        await bas(t, RegExp('^Fizik, '));
        await bas(t, RegExp('^Elektrik, '));
        final f = kl('Fizik').id;
        await t.runAsync(() => d.sil(Secim(klasorler: {kl('Elektrik').id})));
        await t.pumpAndSettle();
        expect(acikYer('Fizik'), findsOneWidget);
        await t.runAsync(() => d.sil(Secim(klasorler: {f})));
        await t.pumpAndSettle();
        expect(acikYer('Kişisel'), findsOneWidget);
        await bas(t, 'Buraya ekle');
        await t.basligaYaz('Kurtuldu');
        await geri(t);
        expect(d.sayfalar.map((s) => s.baslik), contains('Kurtuldu'));
        await bitir(t);
      },
    );

    ekranda(
      'B09',
      'Ses için klasöre girilip seçilir, ses penceresinden geri dönülür',
      'Aynı klasöre dönülür, baştan seçmek gerekmez',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Ekle');
        await bas(t, 'Ses');
        await bas(t, RegExp('^Fizik, '));
        await bas(t, 'Buraya ekle');
        expect(find.byType(SesEkle), findsOneWidget);
        expect(find.textContaining('Kişisel › Fizik'), findsOneWidget);
        await geri(t);
        expect(find.byType(SesEkle), findsNothing);
        expect(acikYer('Fizik'), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'B10',
      '12 kat iç içe, uzun adlı klasörlerin en altına inilir',
      'Yolun sonu görünür, hiçbir yazı taşmaz, not en alta eklenir',
      (t) async {
        String? ust;
        await ac(
          t,
          boyut: const Size(320, 568),
          once: () async {
            for (var i = 0; i < 12; i++) {
              ust = (await d.klasorEkle(
                'Çok uzun adlı ders klasörü kat $i',
                ustId: ust,
              )).id;
            }
          },
        );
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        for (var i = 0; i < 12; i++) {
          await bas(t, RegExp('kat $i, '));
        }
        final son = acikYer('Çok uzun adlı ders klasörü kat 11');
        final yer = t.getRect(son);
        expect(yer.left, greaterThanOrEqualTo(0));
        expect(yer.right, lessThanOrEqualTo(320));
        await bas(t, 'Buraya ekle');
        await t.basligaYaz('Dipte');
        await geri(t);
        expect(d.sayfalar.single.klasorId, ust);
        await bitir(t);
      },
    );

    ekranda(
      'B11',
      '%200 yazı ve 320 birim genişlikte 30 klasör arasından sonuncusu seçilir',
      'Liste kayar, düğme hep görünür, taşma olmaz',
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await ac(
          t,
          boyut: const Size(320, 640),
          once: () async {
            for (var i = 0; i < 30; i++) {
              await d.klasorEkle('Klasör $i');
            }
          },
        );
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        expect(dugme('Buraya ekle').hitTestable(), findsOneWidget);
        await t.dragUntilVisible(
          dugme('Klasör 29, Boş'),
          find.descendant(
            of: find.byType(KlasorSecici),
            matching: find.byType(ListView),
          ),
          const Offset(0, -80),
        );
        await t.pumpAndSettle();
        await bas(t, 'Klasör 29, Boş');
        expect(acikYer('Klasör 29'), findsOneWidget);
        expect(dugme('Buraya ekle').hitTestable(), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'B12',
      'Kilitli klasöre girilir',
      'İçindekiler görünmez, Yeni klasör çalışmaz, ama içine eklenebilir',
      (t) async {
        await ac(
          t,
          once: () async {
            await d.ayarYaz(
              'kilit_sifre',
              await KilitKapisi.ornek.ozet('1234'),
            );
            await d.ayarYaz('kilit_hane', '4');
            await okul();
            await d.kilitle(Secim(klasorler: {kl('Fizik').id}), true);
          },
        );
        await bas(t, 'Ekle');
        await bas(t, 'Çizim');
        expect(find.text('Elektrik'), findsNothing);
        await bas(t, 'Fizik, Kilitli');
        expect(find.textContaining('Elektrik'), findsNothing);
        expect(find.textContaining('klasör kilitli'), findsOneWidget);
        expect(calisir(t, 'Yeni klasör'), isFalse);
        expect(calisir(t, 'Buraya ekle'), isTrue);
        await bas(t, 'Buraya ekle');
        final c = d.klasorSayfalari(kl('Fizik').id).single;
        expect(c.tur, SayfaTuru.cizim);
        expect(d.sayfaKilitli(c), isTrue);
        await bitir(t);
      },
    );

    ekranda(
      'B13',
      'Buraya ekle düğmesine iki kez hızla basılır',
      'Tek not açılır',
      (t) async {
        await ac(t);
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        final yer = t.getCenter(dugme('Buraya ekle'));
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
      'B14',
      'Yeni klasör simgesi ile renkli klasör simgelerinin boyuna bakılır',
      'Ekleme ve taşıma penceresinde hepsi aynı boydadır',
      (t) async {
        await ac(t, once: okul);
        Future<void> bak() async {
          final yeni = t.getSize(find.byType(YeniKlasorSimgesi));
          final renkli = find.descendant(
            of: find.byType(KlasorSecici),
            matching: find.byType(KlasorSimgesi),
          );
          expect(renkli, findsNWidgets(2));
          expect(t.getSize(renkli.first), yeni);
        }

        await bas(t, 'Ekle');
        await bas(t, 'Not');
        await bak();
        await geri(t);
        await geri(t);
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        await bak();
        await bitir(t);
      },
    );

    ekranda(
      'B15',
      'Kitaplık ada göre sıralıyken yer seçilir',
      'Klasörler burada da ada göre gelir',
      (t) async {
        await ac(
          t,
          once: () async {
            for (final ad in ['Zeytin', 'Çay', 'Armut']) {
              await d.klasorEkle(ad);
            }
            await d.siralamaYaz(Siralama.isim);
          },
        );
        await bas(t, 'Ekle');
        await bas(t, 'Not');
        double y(String s) => t.getCenter(dugme('$s, Boş')).dy;
        expect(y('Armut'), lessThan(y('Çay')));
        expect(y('Çay'), lessThan(y('Zeytin')));
        await bitir(t);
      },
    );
  });

  group('taşıma', () {
    ekranda(
      'B20',
      'Fizik’teki not Kimya’ya taşınır',
      'Pencere Fizik’te açılır, orada düğme çalışmaz; Kimya’ya taşınır',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await t.tap(find.text('Fizik'));
        await t.pumpAndSettle();
        await t.tap(find.text('Elektrik'));
        await t.pumpAndSettle();
        await tasiAc(t, 'Ohm');
        expect(acikYer('Elektrik'), findsOneWidget);
        expect(calisir(t, 'Buraya taşı'), isFalse);
        await bas(t, 'Kişisel yerine dön');
        await bas(t, RegExp('^Kimya, '));
        await bas(t, 'Buraya taşı');
        final s = d.sayfalar.singleWhere((s) => s.baslik == 'Ohm');
        expect(s.klasorId, kl('Kimya').id);
        await bitir(t);
      },
    );

    ekranda(
      'B21',
      'Fizik klasörü taşınırken kendi satırına dokunulur',
      'Satır soluktur, içine girilmez; Kimya’nın içine taşınır',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Fizik');
        final satir = find.descendant(
          of: find.byType(KlasorSecici),
          matching: find.text('Fizik'),
        );
        await t.tap(satir);
        await t.bekle();
        expect(acikYer('Kişisel'), findsOneWidget);
        expect(find.text('Taşınacak klasör'), findsOneWidget);
        await bas(t, RegExp('^Kimya, '));
        await bas(t, 'Buraya taşı');
        expect(kl('Fizik').ustId, kl('Kimya').id);
        expect(kl('Elektrik').ustId, kl('Fizik').id);
        await bitir(t);
      },
    );

    ekranda(
      'B22',
      'Taşıma penceresinde iki kat inilip geri tuşuna basılır, sonra dışarı '
          'dokunulur',
      'Geri bir kat çıkar; dışarı dokununca pencere kapanır, bir şey taşınmaz',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        await bas(t, RegExp('^Fizik, '));
        await bas(t, RegExp('^Elektrik, '));
        await geri(t);
        expect(acikYer('Fizik'), findsOneWidget);
        await t.tapAt(const Offset(200, 60));
        await t.pumpAndSettle();
        expect(find.byType(KlasorSecici), findsNothing);
        expect(find.text('Kitaplık'), findsOneWidget);
        expect(
          d.sayfalar.singleWhere((s) => s.baslik == 'Liste').klasorId,
          isNull,
        );
        await bitir(t);
      },
    );

    ekranda(
      'B23',
      'İki çalışma alanı varken not diğer alanın klasörüne taşınır',
      'Yol Alanlar’dan başlar, orada düğme çalışmaz; not diğer alana geçer',
      (t) async {
        late Alan is_;
        late Klasor p;
        await ac(
          t,
          once: () async {
            await okul();
            final ilk = d.alan.id;
            is_ = await d.alanEkle('İş');
            p = await d.klasorEkle('Projeler', alanId: is_.id);
            await d.alanSec(ilk);
          },
        );
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        await bas(t, 'Alanlar yerine dön');
        expect(calisir(t, 'Buraya taşı'), isFalse);
        expect(calisir(t, 'Yeni klasör'), isFalse);
        await bas(t, RegExp('^İş, 1 klasör'));
        await bas(t, 'Projeler, Boş');
        await bas(t, 'Buraya taşı');
        expect(d.klasorSayfalari(p.id).map((s) => s.baslik), isEmpty);
        await t.runAsync(() => d.alanSec(is_.id));
        expect(d.klasorSayfalari(p.id).single.baslik, 'Liste');
        await bitir(t);
      },
    );

    ekranda(
      'B24',
      'Not taşınırken diğer alanda Yeni klasör açılır',
      'Klasör o alanda oluşur, not oraya gider, açık alan değişmez',
      (t) async {
        late Alan is_;
        await ac(
          t,
          once: () async {
            await okul();
            final ilk = d.alan.id;
            is_ = await d.alanEkle('İş');
            await d.alanSec(ilk);
          },
        );
        final ilk = d.alan.id;
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        await bas(t, 'Alanlar yerine dön');
        await bas(t, RegExp('^İş, '));
        await bas(t, 'Yeni klasör');
        await t.enterText(find.byType(TextField), 'Toplantı');
        await t.pumpAndSettle();
        await t.tap(find.text('Ekle').last);
        await t.bekle();
        await t.bekle();
        await bas(t, 'Buraya taşı');
        expect(d.alan.id, ilk);
        final k = d.klasorler(alanId: is_.id).single;
        expect(k.ad, 'Toplantı');
        expect(d.klasorSayfaSayisi(k.id), 1);
        await bitir(t);
      },
    );

    ekranda(
      'B25',
      'Tek çalışma alanı varken taşıma penceresi açılır',
      'Yolda Alanlar görünmez, geri tuşu en üstte pencereyi kapatır',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        expect(dugme(RegExp('Alanlar')), findsNothing);
        await geri(t);
        expect(find.byType(KlasorSecici), findsNothing);
        await bitir(t);
      },
    );

    ekranda(
      'B26',
      'Pencere açıkken hedef klasör silinir, sonra Buraya taşı denir',
      'Bir üst klasöre taşınır, çöpteki klasöre gitmez',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await tasiAc(t, 'Liste');
        await bas(t, RegExp('^Fizik, '));
        await bas(t, RegExp('^Elektrik, '));
        await t.runAsync(() => d.sil(Secim(klasorler: {kl('Elektrik').id})));
        await t.pumpAndSettle();
        expect(acikYer('Fizik'), findsOneWidget);
        await bas(t, 'Buraya taşı');
        final s = d.sayfalar.singleWhere((s) => s.baslik == 'Liste');
        expect(s.klasorId, kl('Fizik').id);
        await bitir(t);
      },
    );

    senaryo(
      'B27',
      'Farklı klasörlerdeki notlar birlikte seçilip taşınmak istenir',
      'Pencere hepsinin ortak üst klasöründe açılır',
      () async {
        d = await depoAc();
        final a = await d.klasorEkle('A');
        final b = await d.klasorEkle('B', ustId: a.id);
        final c = await d.klasorEkle('C', ustId: a.id);
        final e = await d.klasorEkle('E');
        Future<String> n(Klasor? k) async =>
            (await d.sayfaEkle(SayfaTuru.not, klasorId: k?.id)).id;
        final nb = await n(b), nc = await n(c), ne = await n(e);
        final na = await n(a), nb2 = await n(b);
        ({KlasorYeri yer, bool tam}) y(Set<String> s) =>
            secimYeri(d, Secim(sayfalar: s));
        expect(y({nb, nb2}).yer.klasor, b.id);
        expect(y({nb, nb2}).tam, isTrue);
        expect(y({nb, nc}).yer.klasor, a.id);
        expect(y({nb, nc}).tam, isFalse);
        expect(y({nb, na}).yer.klasor, a.id);
        expect(y({nb, ne}).yer.klasor, isNull);
        await d.kapat();
      },
    );
  });

  group('Kitaplık menüsü', () {
    Future<void> menu(WidgetTester t) => bas(t, 'Kitaplık menüsü');

    ekranda(
      'B30',
      'Menü açılır, sırayla her sıralama ve görünüm seçilir',
      'Her dokunuş işini yapıp menüyü kapatır, tik seçilende durur',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        for (final s in [Siralama.isim, Siralama.tur, Siralama.degisme]) {
          await menu(t);
          await bas(t, s.ad);
          expect(d.siralama, s);
          expect(find.text('Sırala'), findsNothing);
          await menu(t);
          expect(t.widget<Dokun>(dugme(s.ad)).secili, isTrue);
          expect(
            find.byWidgetPredicate((w) => w is Simge && w.veri == S.tik),
            findsNWidgets(2),
          );
          await geri(t);
        }
        for (final g in [Gorunum.kutular, Gorunum.liste]) {
          await menu(t);
          await bas(t, g.ad);
          expect(d.gorunum, g);
        }
        await bitir(t);
      },
    );

    ekranda(
      'B31',
      'Menü telefonda, dikey ve yatay tablette açılır',
      'Küçük kalır, düğmenin hemen altında sağa yaslıdır, ekrandan taşmaz',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        for (final b in const [
          Size(411, 914),
          Size(320, 568),
          Size(800, 1280),
          Size(1280, 800),
        ]) {
          t.view.physicalSize = b * t.view.devicePixelRatio;
          await t.bekle();
          final dugmeYeri = t.getRect(dugme('Kitaplık menüsü'));
          await menu(t);
          final kutu = t.getRect(
            find
                .ancestor(of: find.text('Sırala'), matching: find.byType(Cam))
                .first,
          );
          expect(kutu.width, closeTo(230, 1), reason: '$b');
          expect(kutu.right, closeTo(dugmeYeri.right, 1), reason: '$b');
          expect(kutu.top, closeTo(dugmeYeri.bottom + 8, 1), reason: '$b');
          expect(kutu.bottom, lessThanOrEqualTo(b.height), reason: '$b');
          await geri(t);
        }
        await bitir(t);
      },
    );

    ekranda(
      'B32',
      '%200 yazıyla küçük telefonda menünün en altındaki Kutular seçilir',
      'Menü kayar, hiçbir yazı kesilmez',
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await ac(t, once: okul, boyut: const Size(320, 568));
        await bas(t, 'Kitaplık');
        await menu(t);
        await t.ensureVisible(dugme('Kutular'));
        await t.pumpAndSettle();
        await bas(t, 'Kutular');
        expect(d.gorunum, Gorunum.kutular);
        await bitir(t);
      },
    );

    ekranda(
      'B33',
      'Menüden Seç, sonra yeniden menüden Klasör ekle denir',
      'Seçim başlar; klasör açık klasörün içine eklenir',
      (t) async {
        await ac(t, once: okul);
        await bas(t, 'Kitaplık');
        await t.tap(find.text('Fizik'));
        await t.pumpAndSettle();
        await menu(t);
        await bas(t, 'Seç');
        expect(dugme('Seçimi kapat, 0 seçili'), findsOneWidget);
        await geri(t);
        await menu(t);
        await bas(t, 'Klasör ekle');
        await t.enterText(find.byType(TextField), 'Optik');
        await t.pumpAndSettle();
        await t.tap(find.text('Ekle').last);
        await t.bekle();
        await t.bekle();
        expect(kl('Optik').ustId, kl('Fizik').id);
        await bitir(t);
      },
    );
  });
}
