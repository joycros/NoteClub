import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kitaplik/kitaplik_ayari.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/ortak/secilen_simgeler.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

Secim sayfaSec(Iterable<Sayfa> l) => Secim(sayfalar: {for (final s in l) s.id});
Secim klasorSec(Iterable<Klasor> l) =>
    Secim(klasorler: {for (final k in l) k.id});

Finder daire(String etiket) =>
    find.byWidgetPredicate((w) => w is RenkDairesi && w.etiket == etiket);

void main() {
  setUpAll(yaziTipleriniYukle);

  group('kayıt', () {
    late Depo d;
    late Klasor okul, fizik, elektrik;
    late Sayfa ders;

    setUp(() async {
      d = await depoAc();
      okul = await d.klasorEkle('Okul', renk: VurguRenk.sari);
      fizik = await d.klasorEkle('Fizik', renk: VurguRenk.mavi, ustId: okul.id);
      elektrik = await d.klasorEkle(
        'Elektrik',
        renk: VurguRenk.lila,
        ustId: fizik.id,
      );
      ders = await d.sayfaEkle(
        SayfaTuru.not,
        klasorId: elektrik.id,
        baslik: 'Ders',
      );
      addTearDown(d.kapat);
    });

    test('klasör içindekilerle taşınır, kendi içine taşınmaz', () async {
      await d.tasi(klasorSec([okul]), klasorId: elektrik.id);
      expect(d.klasorBul(okul.id)!.ustId, isNull);

      await d.tasi(klasorSec([fizik]));
      expect(d.klasorler().map((k) => k.ad), containsAll(['Okul', 'Fizik']));
      expect(d.klasorYolu(elektrik.id).map((k) => k.ad), ['Fizik', 'Elektrik']);
      expect(d.sayfa(ders.id)!.klasorId, elektrik.id);
    });

    test('üst düzey klasörlerin rengi alan içinde sırayla gelir', () async {
      final a = await d.klasorEkle('A'), b = await d.klasorEkle('B');
      expect([a.renk, b.renk], [VurguRenk.mavi, VurguRenk.lila]);
      expect(a.renkElle, isFalse);
      await d.klasorEkle('A altı', ustId: a.id);
      expect((await d.klasorEkle('C')).renk, VurguRenk.yesil);
      await d.alanEkle('İş');
      final is_ = [for (var i = 0; i < 9; i++) await d.klasorEkle('$i')];
      expect(is_.map((k) => k.renk), [...VurguRenk.values, VurguRenk.sari]);
    });

    test('alt klasör üstünün rengini izler, elle seçilen kalır', () async {
      final a = await d.klasorEkle('A', renk: VurguRenk.pembe);
      final b = await d.klasorEkle('B', ustId: a.id);
      final c = await d.klasorEkle('C', ustId: b.id);
      final e = await d.klasorEkle('E', ustId: a.id, renk: VurguRenk.limon);
      final f = await d.klasorEkle('F', ustId: e.id);
      VurguRenk renk(Klasor k) => d.klasorBul(k.id)!.renk;
      expect([b, c, e, f].map(renk), [
        VurguRenk.pembe,
        VurguRenk.pembe,
        VurguRenk.limon,
        VurguRenk.limon,
      ]);
      await d.klasorDuzenle(a.id, ad: 'A', renk: VurguRenk.mavi);
      expect([a, b, c].map(renk), everyElement(VurguRenk.mavi));
      expect([e, f].map(renk), everyElement(VurguRenk.limon));
      await d.klasorDuzenle(b.id, ad: 'B2');
      expect(d.klasorBul(b.id)!.renkElle, isFalse);

      await d.klasorDuzenle(e.id, ad: 'E', usttenAl: true);
      expect([e, f].map(renk), everyElement(VurguRenk.mavi));
      expect(d.klasorBul(e.id)!.renkElle, isFalse);
      await d.klasorDuzenle(a.id, ad: 'A', renk: VurguRenk.lila);
      expect(renk(f), VurguRenk.lila);
      await d.klasorDuzenle(a.id, ad: 'A', renk: VurguRenk.mavi);

      // Taşınınca elle seçilmemiş renk yeni üstünkine uyar.
      await d.tasi(klasorSec([b]), klasorId: okul.id);
      expect([b, c].map(renk), everyElement(VurguRenk.sari));
      await d.klasorDuzenle(okul.id, ad: 'Okul', renk: VurguRenk.yesil);
      expect([b, c].map(renk), everyElement(VurguRenk.yesil));
      // En üste çıkan rengini korur, elle seçilen hiç değişmez.
      await d.tasi(klasorSec([b]));
      expect([b, c].map(renk), everyElement(VurguRenk.yesil));
      await d.klasorDuzenle(b.id, ad: 'B', renk: VurguRenk.pembe);
      await d.tasi(klasorSec([b]), klasorId: okul.id);
      expect([b, c].map(renk), everyElement(VurguRenk.pembe));
    });

    test('kendi altına taşımak hiçbir şeyi değiştirmez', () async {
      for (final hedef in [okul, fizik, elektrik]) {
        await d.tasi(
          Secim(klasorler: {okul.id}, sayfalar: {}),
          klasorId: hedef.id,
        );
        expect(d.klasorBul(okul.id)!.ustId, isNull);
      }
      expect(d.klasorYolu(elektrik.id).length, 3);
    });

    test('aynı, çok uzun ve emojili adlar sorun çıkarmaz', () async {
      final uzun = 'çok uzun ad ' * 40;
      for (final ad in ['Fizik', 'Fizik', '👩‍🔬🧪', "a'b\"%_\\", uzun]) {
        await d.klasorEkle(ad);
        await d.sayfaEkle(SayfaTuru.not, baslik: ad);
      }
      expect(d.klasorler().length, 6);
      expect(d.ara('🧪').sayfalar.length, 1);
      expect(d.ara('%_').sayfalar.length, 1);
      final a = await d.alanEkle('Fizik'), b = await d.alanEkle('Fizik');
      await d.alanSil(a.id);
      await d.alanGeriGetir(a.id);
      expect(d.alanlar.where((x) => x.ad == 'Fizik').length, 2);
      expect(d.alan.id, b.id);
      await d.alanSil(b.id);
      expect(d.alan.id, isNot(b.id));
    });

    test('binlerce sayfa ve derin klasörler hızlı kalır', () async {
      await d.db.transaction((t) async {
        final b = t.batch();
        String? ust;
        for (var k = 0; k < 300; k++) {
          b.insert('klasorler', {
            'id': 'k$k',
            'alan_id': d.alan.id,
            'ust_id': k % 30 == 0 ? null : ust,
            'ad': 'Klasör $k',
            'renk': 'sari',
            'olusturma': k,
            'degisme': k,
          });
          ust = 'k$k';
        }
        for (var i = 0; i < 4000; i++) {
          b.insert('sayfalar', {
            'id': 's$i',
            'alan_id': d.alan.id,
            'klasor_id': 'k${i % 300}',
            'tur': 'not',
            'baslik': 'Sayfa $i',
            'ozet': 'ders notu satırı ' * 60,
            'olusturma': i,
            'degisme': i,
          });
        }
        await b.commit(noResult: true);
      });
      final s = Stopwatch()..start();
      await d.geriGetir(const Secim());
      final yukle = s.elapsedMilliseconds;
      s.reset();
      for (final k in d.klasorler()) {
        d.klasorSayfaSayisi(k.id);
      }
      expect(d.klasorSayfaSayisi('k0'), greaterThan(300));
      expect(d.klasorSayfalari('k5'), isNotEmpty);
      final liste = s.elapsedMilliseconds;
      s.reset();
      expect(d.ara('satırı 3999').sayfalar.single.id, 's3999');
      final ara = s.elapsedMilliseconds;
      // ignore: avoid_print
      print('yükleme $yukle ms, liste $liste ms, arama $ara ms');
      expect(liste, lessThan(500));
      expect(ara, lessThan(1500));
    });

    test('başka alana taşınan klasörün içi de o alana geçer', () async {
      final kisisel = d.alan.id;
      final cop = await d.sayfaEkle(
        SayfaTuru.not,
        klasorId: fizik.id,
        baslik: 'Silinmiş',
      );
      await d.sil(sayfaSec([cop]));
      final is_ = await d.alanEkle('İş');
      await d.alanSec(kisisel);
      await d.tasi(klasorSec([fizik]), alanId: is_.id);
      expect(d.sayfalar, isEmpty);
      expect(d.cop, isEmpty);
      await d.alanSec(is_.id);
      expect(d.klasorler().single.ad, 'Fizik');
      expect(d.sayfalar.single.id, ders.id);
      expect(d.cop.single.ad, 'Silinmiş');
      await d.tasi(sayfaSec([ders]), alanId: kisisel);
      expect(d.sayfa(ders.id)!.klasorId, isNull);
      expect(d.sayfa(ders.id)!.alanId, kisisel);
    });

    test('kopya aynı yere, içiyle birlikte konur; asıl değişmez', () async {
      await d.sayfaKaydet(ders.id, icerik: '{"a":"ğü"}', ozet: 'ğü');
      await d.sayfaSabitle(ders.id, true);
      final y = await d.kopyala(klasorSec([okul]));
      final kopya = d.klasorBul(y.klasorler.single)!;
      expect(kopya.ad, 'Okul (kopya)');
      expect(kopya.renk, VurguRenk.sari);
      final f2 = d.klasorler(ustId: kopya.id).single;
      final e2 = d.klasorler(ustId: f2.id).single;
      expect([f2.ad, e2.ad], ['Fizik', 'Elektrik']);
      final s2 = d.klasorSayfalari(e2.id).single;
      expect(s2.baslik, 'Ders');
      expect(s2.id, isNot(ders.id));
      expect(s2.sabit, isFalse);
      expect(await d.icerikOku(s2.id), '{"a":"ğü"}');
      await d.sayfaKaydet(s2.id, icerik: 'başka');
      expect(await d.icerikOku(ders.id), '{"a":"ğü"}');
    });

    test('silinen klasör çöpte tek satırdır ve bütün döner', () async {
      await d.sil(klasorSec([okul]));
      expect(d.cop.single.klasor!.id, okul.id);
      expect(d.sayfalar, isEmpty);
      expect(d.klasorler(), isEmpty);
      await d.geriGetir(d.cop.single.secim);
      expect(d.cop, isEmpty);
      expect(d.klasorYolu(elektrik.id).length, 3);
      expect(d.sayfalar.single.id, ders.id);
    });

    test('eski yeri çöpteyse kitaplığın en üstüne döner', () async {
      await d.sil(sayfaSec([ders]));
      await d.sil(klasorSec([fizik]));
      await d.geriGetir(sayfaSec([ders]));
      expect(d.sayfa(ders.id)!.klasorId, isNull);
      await d.sil(klasorSec([okul]));
      await d.geriGetir(klasorSec([fizik]));
      expect(d.klasorBul(fizik.id)!.ustId, isNull);
    });

    test('kalıcı silinen klasör ayrıca silinmiş sayfayı götürmez', () async {
      final eski = await d.sayfaEkle(
        SayfaTuru.not,
        klasorId: elektrik.id,
        baslik: 'Eski',
      );
      await d.sil(sayfaSec([eski]));
      await d.sil(klasorSec([okul]));
      await d.yokEt(klasorSec([okul]));
      expect(d.sayfa(ders.id), isNull);
      expect(d.klasorBul(elektrik.id), isNull);
      expect(d.cop.single.ad, 'Eski');
      await d.geriGetir(d.cop.single.secim);
      expect(d.sayfalar.single.baslik, 'Eski');
    });

    test('çöpü boşaltmak yalnız açık alanın çöpünü siler', () async {
      final kisisel = d.alan.id;
      await d.sil(klasorSec([okul]));
      await d.alanEkle('İş');
      final n = await d.sayfaEkle(SayfaTuru.not, baslik: 'Not');
      await d.sil(sayfaSec([n]));
      expect(d.cop.length, 1);
      await d.copuBosalt();
      expect(d.cop, isEmpty);
      await d.alanSec(kisisel);
      expect(d.cop.single.ad, 'Okul');
    });

    test('arama Türkçe harfe, büyük küçüğe ve sıraya bakmaz', () async {
      await d.sayfaKaydet(ders.id, baslik: 'IŞIK Ölçümü', ozet: 'dalga boyu');
      final b = await d.sayfaEkle(SayfaTuru.not, baslik: 'Alışveriş');
      await d.sayfaKaydet(b.id, ozet: 'ampul ve ışık anahtarı');
      expect(d.ara('ışık').sayfalar.map((s) => s.id), [ders.id, b.id]);
      expect(d.ara('isik olcum').sayfalar.single.id, ders.id);
      expect(d.ara('boyu IŞIK').sayfalar.single.id, ders.id);
      expect(d.ara('ELEKTRİK').klasorler.single.id, elektrik.id);
      expect(d.ara('   ').sayfalar, isEmpty);
      expect(d.ara('%').sayfalar, isEmpty);
      await d.sil(klasorSec([fizik]));
      expect(d.ara('ışık').sayfalar.single.id, b.id);
      expect(d.ara('elektrik').klasorler, isEmpty);
    });

    test('sıralama ve süzgeç', () async {
      final c = await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Çizim');
      final z = await d.sayfaEkle(SayfaTuru.not, baslik: 'Zeytin');
      final i = await d.sayfaEkle(SayfaTuru.not, baslik: 'cam');
      final l = d.klasorSayfalari(null);
      await d.siralamaYaz(Siralama.isim);
      expect(d.sirali(l).map((s) => s.id), [i.id, c.id, z.id]);
      await d.siralamaYaz(Siralama.tur);
      expect(d.sirali(l).last.id, c.id);
      expect(d.turunSayfalari(SayfaTuru.not, okul.id).single.id, ders.id);
      expect(d.turunSayfalari(SayfaTuru.not, null).length, 3);
    });
  });

  group('ekran', () {
    Future<Depo> hazirla(WidgetTester t, {Size boyut = telefon}) async {
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
        final e = await d.klasorEkle(
          'Elektrik',
          renk: VurguRenk.mavi,
          ustId: f.id,
        );
        await d.sayfaEkle(SayfaTuru.not, klasorId: e.id, baslik: 'Ohm');
        await d.sayfaEkle(SayfaTuru.not, baslik: 'Liste');
        await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Devre');
      });
      await t.uygulamayiAc(d, boyut: boyut);
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      return d;
    }

    testWidgets('klasöre girilir, yoldan ve geri tuşuyla dönülür', (t) async {
      await hazirla(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(find.text('Elektrik'));
      await t.pumpAndSettle();
      expect(find.text('Ohm'), findsOneWidget);
      await t.tap(dugme('Fizik klasörüne git'));
      await t.pumpAndSettle();
      expect(find.text('Ohm'), findsNothing);
      expect(find.text('Elektrik'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Liste'), findsOneWidget);
    });

    testWidgets('basılı tutup seçilir, silinir ve geri alınır', (t) async {
      final d = await hazirla(t);
      await t.longPress(find.text('Liste'));
      await t.pumpAndSettle();
      expect(dugme('Seçimi kapat, 1 seçili'), findsOneWidget);
      expect(dugme('Ekle'), findsNothing);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      expect(dugme('Seçimi kapat, 2 seçili'), findsOneWidget);
      await t.tap(dugme('Sil'));
      await t.silmeyiOnayla();
      await t.bekle();
      expect(find.text('Liste'), findsNothing);
      expect(d.cop.length, 2);
      expect(find.text('2 öğe çöpe atıldı'), findsOneWidget);
      await t.tap(find.text('Geri al'));
      await t.bekle();
      expect(d.cop, isEmpty);
      expect(find.text('Liste'), findsOneWidget);
    });

    testWidgets('geri tuşu önce seçimi kapatır', (t) async {
      await hazirla(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.longPress(find.text('Elektrik'));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(dugme('Ekle'), findsOneWidget);
      expect(find.text('Elektrik'), findsOneWidget);
    });

    testWidgets('tümünü seç, kopyala', (t) async {
      final d = await hazirla(t);
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Seç'));
      await t.pumpAndSettle();
      expect(dugme('Seçimi kapat, 0 seçili'), findsOneWidget);
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Tümünü seç'));
      await t.pumpAndSettle();
      expect(dugme('Seçimi kapat, 3 seçili'), findsOneWidget);
      await t.tap(dugme('Kopyala'));
      await t.bekle();
      await t.bekle();
      expect(d.klasorler().length, 2);
      expect(d.sayfalar.length, 6);
      expect(dugme('Ekle'), findsOneWidget);
    });

    testWidgets('seçilen sayfa klasöre taşınır', (t) async {
      final d = await hazirla(t);
      await t.longPress(find.text('Liste'));
      await t.pumpAndSettle();
      await t.tap(dugme('Taşı'));
      await t.pumpAndSettle();
      expect(find.text('Nereye taşınsın?'), findsOneWidget);
      await t.tap(dugme(RegExp('^Fizik, ')));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya taşı'));
      await t.bekle();
      final s = d.sayfalar.firstWhere((s) => s.baslik == 'Liste');
      expect(d.klasorBul(s.klasorId)!.ad, 'Fizik');
      expect(find.textContaining('taşındı'), findsOneWidget);
    });

    testWidgets('klasör rengi seçilir, sonra değişir, onunla gezer', (t) async {
      final d = await hazirla(t);
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Klasör ekle'));
      await t.pumpAndSettle();
      final daireler = t.widgetList<RenkDairesi>(find.byType(RenkDairesi));
      expect(daireler.length, 8);
      // En üstte bir klasör var; sıradaki ikinci renktir.
      expect(daireler.singleWhere((r) => r.secili).etiket, 'Renk: Mavi');
      await t.enterText(find.byType(TextField), 'Kimya');
      await t.tap(daire('Renk: Turkuaz'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ekle').last);
      await t.bekle();
      Klasor kimya() => d.klasorler().firstWhere((k) => k.ad == 'Kimya');
      expect(kimya().renk, VurguRenk.turkuaz);

      await t.longPress(find.text('Kimya'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Klasörü düzenle'));
      await t.pumpAndSettle();
      await t.tap(daire('Renk: Limon'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kaydet'));
      await t.bekle();
      expect(kimya().renk, VurguRenk.limon);

      await t.runAsync(() async {
        final id = kimya().id;
        final y = await d.kopyala(Secim(klasorler: {id}));
        expect(d.klasorBul(y.klasorler.single)!.renk, VurguRenk.limon);
        await d.tasi(
          Secim(klasorler: {id}),
          klasorId: d.klasorler().firstWhere((k) => k.ad == 'Fizik').id,
        );
        await d.sil(Secim(klasorler: {id}));
        await d.geriGetir(Secim(klasorler: {id}));
        expect(d.klasorBul(id)!.renk, VurguRenk.limon);
      });
      await t.pumpAndSettle();
    });

    testWidgets('çift dokunuş iki klasör ya da iki kopya eklemez', (t) async {
      final d = await hazirla(t);
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Klasör ekle'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Kimya');
      await t.pumpAndSettle();
      await t.tap(find.text('Ekle').last);
      await t.tap(find.text('Ekle').last, warnIfMissed: false);
      await t.bekle();
      expect(d.klasorler().length, 2);
      expect(find.text('Kitaplık'), findsOneWidget);

      await t.longPress(find.text('Liste'));
      await t.pumpAndSettle();
      final yer = t.getCenter(dugme('Kopyala'));
      await t.tapAt(yer);
      await t.tapAt(yer);
      await t.bekle();
      expect(d.sayfalar.length, 4);

      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Not'));
      await t.pumpAndSettle();
      final not = t.getCenter(dugme('Buraya ekle'));
      await t.tapAt(not);
      await t.tapAt(not);
      await t.bekle();
      await t.bekle();
      expect(d.sayfalar.length, 5);
    });

    testWidgets('elle seçilen renkten üst klasörünkine dönülür', (t) async {
      final d = await hazirla(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.longPress(find.text('Elektrik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Üst klasörün rengini kullan'));
      await t.bekle();
      final f = d.klasorler().single;
      expect(d.klasorler(ustId: f.id).single.renk, VurguRenk.sari);
      await t.longPress(find.text('Elektrik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      expect(find.text('Üst klasörün rengini kullan'), findsNothing);
    });

    testWidgets('yeniden adlandırılır', (t) async {
      final d = await hazirla(t);
      await t.longPress(find.text('Liste'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Yeniden adlandır'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Market');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.bekle();
      expect(d.sayfalar.any((s) => s.baslik == 'Market'), isTrue);
      expect(find.text('Market'), findsOneWidget);
    });

    testWidgets('süzgeç, sıra ve kutu görünümü', (t) async {
      final d = await hazirla(t);
      await t.tap(find.text('Notlar'));
      await t.pumpAndSettle();
      expect(find.text('Ohm'), findsOneWidget);
      expect(find.text('Devre'), findsNothing);
      await t.tap(find.text('Sesler'));
      await t.pumpAndSettle();
      expect(find.text('Sesler burada yok'), findsOneWidget);
      await t.tap(find.text('Tümü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ad'));
      await t.bekle();
      expect(find.text('Sırala'), findsNothing);
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kutular'));
      await t.bekle();
      expect(d.siralama, Siralama.isim);
      expect(d.gorunum, Gorunum.kutular);
      await t.pumpAndSettle();
      expect(find.byType(SayfaSatiri), findsNothing);
      expect(
        t.getTopLeft(find.text('Devre')).dx,
        lessThan(t.getTopLeft(find.text('Liste')).dx),
      );
      await t.longPress(find.text('Devre'));
      await t.pumpAndSettle();
      expect(dugme('Seçimi kapat, 1 seçili'), findsOneWidget);
    });

    testWidgets('arama sayfa ve klasör bulur, klasörü açar', (t) async {
      await hazirla(t);
      await t.tap(dugme('Ara'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'olmayan');
      await t.pumpAndSettle();
      expect(find.text('“olmayan” bulunamadı'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'elek');
      await t.pumpAndSettle();
      await t.tap(find.text('Elektrik'));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Ohm'), findsOneWidget);
    });

    testWidgets('yüzlerce sonuçta yalnız ekrana sığanlar çizilir', (t) async {
      final d = await hazirla(t);
      await t.runAsync(() async {
        for (var i = 0; i < 300; i++) {
          await d.sayfaEkle(SayfaTuru.not, baslik: 'Kimya $i');
        }
      });
      await t.pumpAndSettle();
      await t.tap(dugme('Ara'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'kimya');
      await t.pumpAndSettle();
      expect(d.ara('kimya').sayfalar, hasLength(300));
      final ekranda = find.byType(SayfaSatiri).evaluate().length;
      expect(ekranda, inInclusiveRange(5, 40));
      await t.enterText(find.byType(TextField), 'kimya 17');
      await t.pumpAndSettle();
      await t.drag(find.byType(SayfaSatiri).first, const Offset(0, -3000));
      await t.pumpAndSettle();
      expect(find.text('Kimya 17'), findsOneWidget);
    });

    testWidgets('çöp kutusu: geri getir, kalıcı sil, boşalt', (t) async {
      final d = await hazirla(t);
      await t.runAsync(() => d.sil(sayfaSec(d.klasorSayfalari(null))));
      await t.tap(dugme('Ana sayfa'));
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(find.text('Çöp kutusu'));
      await t.pumpAndSettle();
      await t.tap(dugme('Liste geri getir'));
      await t.bekle();
      expect(d.cop.single.ad, 'Devre');
      await t.tap(find.text('Devre'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kalıcı sil'));
      await t.pumpAndSettle();
      expect(find.textContaining('geri alınamaz'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.bekle();
      expect(d.cop.length, 1);
      await t.tap(dugme('Çöp kutusunu boşalt'));
      await t.pumpAndSettle();
      await t.tap(find.text('Boşalt').last);
      await t.bekle();
      expect(d.cop, isEmpty);
      expect(find.text('Çöp kutusu boş'), findsOneWidget);
    });

    testWidgets('açık klasör silinince kitaplığa dönülür', (t) async {
      final d = await hazirla(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.runAsync(() => d.sil(klasorSec([d.klasorler().first])));
      await t.pumpAndSettle();
      expect(find.text('Liste'), findsOneWidget);
    });

    testWidgets('küçük ekran ve büyük yazıda taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = await hazirla(t, boyut: const Size(320, 568));
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.runAsync(() => d.gorunumYaz(Gorunum.kutular));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(4, 560));
      await t.pumpAndSettle();
      await t.longPress(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(dugme('Taşı'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
