import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kitaplik/kitaplik_ayari.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'senaryo.dart';

Set<String> adlar(Iterable<Sayfa> l) => {for (final s in l) s.baslik};

void main() {
  late Depo d;
  Future<Sayfa> not(String ad, {String? k, String ozet = ''}) =>
      d.sayfaEkle(SayfaTuru.not, baslik: ad, klasorId: k, ozet: ozet);
  Secim s(Iterable<Sayfa> l) => Secim(sayfalar: {for (final x in l) x.id});
  Secim k(Iterable<Klasor> l) => Secim(klasorler: {for (final x in l) x.id});

  /// Veriyi kapatıp dosyadan yeniden açar.
  Future<void> yeniden() async {
    final yol = d.yol;
    await d.kapat();
    d = await Depo.ac(databaseFactoryFfiNoIsolate, yol);
  }

  group('klasör düzeni', () {
    setUp(() async => d = await depoAc());
    tearDown(() => d.kapat());

    senaryo(
      'K01',
      '5 ders klasörü, her birine 4 sayfa eklenip uygulama kapatılıp açılır',
      'Klasörler eklenme sırasıyla, sayıları 4 olarak döner',
      () async {
        for (final ad in ['Fizik', 'Kimya', 'Türkçe', 'Tarih', 'İngilizce']) {
          final f = await d.klasorEkle(ad);
          for (var i = 0; i < 4; i++) {
            await not('$ad $i', k: f.id);
          }
        }
        await yeniden();
        final l = d.klasorler();
        expect(l.map((x) => x.ad), [
          'Fizik',
          'Kimya',
          'Türkçe',
          'Tarih',
          'İngilizce',
        ]);
        expect(l.map((x) => d.klasorSayfaSayisi(x.id)), everyElement(4));
      },
    );

    senaryo(
      'K02',
      'Üç kat iç içe klasörün en altına sayfa eklenir',
      'Üstteki bütün klasörlerin sayısı artar, yol doğru yazılır',
      () async {
        final a = await d.klasorEkle('Okul');
        final b = await d.klasorEkle('Fizik', ustId: a.id);
        final c = await d.klasorEkle('Vize', ustId: b.id);
        final n = await not('Konular', k: c.id);
        for (final x in [a, b, c]) {
          expect(d.klasorSayfaSayisi(x.id), 1);
        }
        expect(
          d.yolYazisi(n.alanId, n.klasorId),
          'Kişisel › Okul › Fizik › Vize',
        );
      },
    );

    senaryo(
      'K03',
      'Orta klasör silinir, sonra çöpten geri alınır',
      'Alt klasör ve sayfa eski yerine, aynı yolla döner',
      () async {
        final a = await d.klasorEkle('Okul');
        final b = await d.klasorEkle('Fizik', ustId: a.id);
        final c = await d.klasorEkle('Vize', ustId: b.id);
        final n = await not('Konular', k: c.id);
        await d.sil(k([b]));
        expect(d.sayfalar, isEmpty);
        expect(d.klasorSayfaSayisi(a.id), 0);
        await d.geriGetir(k([b]));
        expect(d.klasorYolu(n.klasorId).map((x) => x.ad), [
          'Okul',
          'Fizik',
          'Vize',
        ]);
        expect(d.klasorSayfaSayisi(a.id), 1);
      },
    );

    senaryo(
      'K04',
      'Önce sayfa, sonra klasörü, sonra üst klasörü silinir; sayfa geri alınır',
      'Sayfa kitaplığın en üstünde görünür, klasörler çöpte kalır',
      () async {
        final a = await d.klasorEkle('Okul');
        final b = await d.klasorEkle('Fizik', ustId: a.id);
        final n = await not('Konular', k: b.id);
        await d.sil(s([n]));
        await d.sil(k([b]));
        await d.sil(k([a]));
        expect(d.cop, hasLength(3));
        await d.geriGetir(s([n]));
        expect(d.klasorSayfalari(null).single.baslik, 'Konular');
        expect(d.cop, hasLength(2));
      },
    );

    senaryo(
      'K05',
      'Üst klasör geri alınır ama ayrıca silinmiş alt klasör çöpte bırakılır',
      'Yalnız üst klasör görünür, alttaki çöpte kalır',
      () async {
        final a = await d.klasorEkle('Okul');
        final b = await d.klasorEkle('Fizik', ustId: a.id);
        await d.sil(k([b]));
        await d.sil(k([a]));
        await d.geriGetir(k([a]));
        expect(d.klasorler().single.ad, 'Okul');
        expect(d.klasorler(ustId: a.id), isEmpty);
        await d.geriGetir(k([b]));
        expect(d.klasorler(ustId: a.id).single.ad, 'Fizik');
      },
    );

    senaryo(
      'K06',
      'Klasör A, B içine; sonra B, A içine taşınmak istenir',
      'İkincisi yapılmaz, hiçbir klasör kaybolmaz',
      () async {
        final a = await d.klasorEkle('A');
        final b = await d.klasorEkle('B');
        await d.tasi(k([a]), klasorId: b.id);
        await d.tasi(k([b]), klasorId: a.id);
        expect(d.klasorler().single.ad, 'B');
        expect(d.klasorler(ustId: b.id).single.ad, 'A');
      },
    );

    senaryo(
      'K07',
      'Bir klasör ile onun içindeki sayfa birlikte seçilip başka yere taşınır',
      'İkisi de hedefe gider, sayfa iki kez sayılmaz',
      () async {
        final a = await d.klasorEkle('A');
        final h = await d.klasorEkle('Hedef');
        final n = await not('n', k: a.id);
        await d.tasi(
          Secim(klasorler: {a.id}, sayfalar: {n.id}),
          klasorId: h.id,
        );
        expect(d.klasorSayfaSayisi(h.id), 1);
        expect(d.sayfa(n.id)!.klasorId, h.id);
      },
    );

    senaryo(
      'K08',
      'Klasör, içinde kendisiyle aynı adlı klasör olan yere taşınır',
      'İkisi de durur, karışmaz',
      () async {
        final h = await d.klasorEkle('Hedef');
        final x = await d.klasorEkle('Fizik', ustId: h.id);
        final y = await d.klasorEkle('Fizik');
        await not('eski', k: x.id);
        await not('yeni', k: y.id);
        await d.tasi(k([y]), klasorId: h.id);
        expect(d.klasorler(ustId: h.id), hasLength(2));
        expect(adlar(d.klasorSayfalari(x.id)), {'eski'});
        expect(adlar(d.klasorSayfalari(y.id)), {'yeni'});
      },
    );

    senaryo(
      'K09',
      'Kopyanın kopyası alınır, sonra asıl silinir',
      'Kopyalar içleriyle birlikte sağlam kalır',
      () async {
        final a = await d.klasorEkle('A');
        await not('n', k: a.id);
        final b = (await d.kopyala(k([a]))).klasorler.single;
        final c = (await d.kopyala(Secim(klasorler: {b}))).klasorler.single;
        await d.sil(k([a]));
        await d.copuBosalt();
        expect(d.klasorSayfaSayisi(b), 1);
        expect(d.klasorSayfaSayisi(c), 1);
        expect(d.klasorBul(c)!.ad, 'A (kopya) (kopya)');
      },
    );

    senaryo(
      'K10',
      'Sayfanın kopyası değiştirilir',
      'Asıl sayfanın yazısı değişmez',
      () async {
        final n = await d.sayfaEkle(
          SayfaTuru.not,
          baslik: 'Asıl',
          icerik: 'ilk',
        );
        final y = (await d.kopyala(s([n]))).sayfalar.single;
        await d.sayfaKaydet(y, icerik: 'değişti', baslik: 'Başka');
        expect(await d.icerikOku(n.id), 'ilk');
        expect(d.sayfa(n.id)!.baslik, 'Asıl');
      },
    );

    for (final (i, (tur, ad)) in [
      (SayfaTuru.not, 'not'),
      (SayfaTuru.cizim, 'çizim'),
      (SayfaTuru.ses, 'ses'),
      (SayfaTuru.resim, 'resim'),
      (SayfaTuru.pdf, 'PDF'),
    ].indexed) {
      senaryo(
        'K${11 + i}',
        'Adı boş bırakılmış $ad sayfası kopyalanıp silinir ve geri alınır',
        'Her yerde "${tur.adsiz}" diye görünür, türü değişmez',
        () async {
          final n = await d.sayfaEkle(tur);
          expect(n.gorunenAd, tur.adsiz);
          final y = (await d.kopyala(s([n]))).sayfalar.single;
          expect(d.sayfa(y)!.gorunenAd, '${tur.adsiz} (kopya)');
          expect(d.sayfa(y)!.tur, tur);
          await d.sil(s([n]));
          expect(d.cop.single.ad, tur.adsiz);
          await d.geriGetir(s([n]));
          expect(d.sayfalar, hasLength(2));
        },
      );
    }

    senaryo(
      'K16',
      'Sabitlenen sayfa silinir, geri alınır',
      'Çöpteyken Sabitlenenler boşalır, dönünce yine sabittir',
      () async {
        final n = await not('Önemli');
        await d.sayfaSabitle(n.id, true);
        await d.sil(s([n]));
        expect(d.sabitlenenler, isEmpty);
        await d.geriGetir(s([n]));
        expect(adlar(d.sabitlenenler), {'Önemli'});
      },
    );

    senaryo(
      'K17',
      'Sabitlenen sayfa kopyalanır',
      'Kopya sabit değildir, simgesi aynıdır',
      () async {
        final n = await not('Önemli');
        await d.sayfaSabitle(n.id, true);
        await d.sayfaSimge(n.id, 'simsek', 'sari');
        final y = (await d.kopyala(s([n]))).sayfalar.single;
        expect(d.sayfa(y)!.sabit, isFalse);
        expect(d.sayfa(y)!.simge, 'simsek');
        expect(d.sayfa(y)!.renk, 'sari');
      },
    );

    senaryo(
      'K18',
      '12 sayfa sırayla açılır',
      'Kaldığın yer son açılan 8 sayfayı, en yenisi başta gösterir',
      () async {
        final l = [for (var i = 0; i < 12; i++) await not('$i')];
        for (final n in l) {
          await d.sayfaAcildi(n.id);
          await Future<void>.delayed(const Duration(milliseconds: 2));
        }
        expect(d.kaldiginYer.map((x) => x.baslik), [
          for (var i = 11; i > 3; i--) '$i',
        ]);
      },
    );

    senaryo(
      'K19',
      'Eski bir sayfa yalnız açılıp bakılır',
      'Kaldığın yer başına gelir ama değişme tarihi değişmez',
      () async {
        final a = await not('eski');
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await not('yeni');
        final z = d.sayfa(a.id)!.degisme;
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await d.sayfaAcildi(a.id);
        expect(d.kaldiginYer.first.baslik, 'eski');
        expect(d.sayfa(a.id)!.degisme, z);
        expect(d.sayfalar.first.baslik, 'yeni');
      },
    );

    senaryo(
      'K20',
      'Sayfa başka klasöre taşınır, sonra yeni klasörü silinir ve kalıcı yok edilir',
      'Sayfa da klasörle gider, eski klasör boş kalır',
      () async {
        final a = await d.klasorEkle('A'), b = await d.klasorEkle('B');
        final n = await not('n', k: a.id);
        await d.tasi(s([n]), klasorId: b.id);
        await d.sil(k([b]));
        await d.copuBosalt();
        expect(d.sayfa(n.id), isNull);
        expect(d.klasorSayfaSayisi(a.id), 0);
      },
    );
  });

  group('klasör rengi', () {
    setUp(() async => d = await depoAc());
    tearDown(() => d.kapat());

    senaryo(
      'K21',
      '10 klasör açılır',
      'İlk sekizi ayrı renktedir, dokuzuncuda renkler başa döner',
      () async {
        final l = [for (var i = 0; i < 10; i++) await d.klasorEkle('$i')];
        expect(l.take(8).map((x) => x.renk).toSet(), hasLength(8));
        expect(l[8].renk, l[0].renk);
        expect(l[9].renk, l[1].renk);
      },
    );

    senaryo(
      'K22',
      'Ayarlardan "Hep aynı renk: Pembe" seçilip 3 klasör açılır',
      'Üçü de pembedir, eski klasörler değişmez',
      () async {
        final eski = await d.klasorEkle('eski');
        await d.ayarYaz('klasor_rengi', 'ayni');
        await d.ayarYaz('klasor_rengi_secilen', 'pembe');
        for (var i = 0; i < 3; i++) {
          expect((await d.klasorEkle('$i')).renk, VurguRenk.pembe);
        }
        expect(d.klasorBul(eski.id)!.renk, eski.renk);
      },
    );

    senaryo(
      'K23',
      'Ayarlardan "Rastgele" seçilip 40 klasör açılır',
      'En az 5 ayrı renk çıkar, hepsi uygulamanın renklerindendir',
      () async {
        await d.ayarYaz('klasor_rengi', 'rastgele');
        final r = {
          for (var i = 0; i < 40; i++) (await d.klasorEkle('$i')).renk,
        };
        expect(r.length, greaterThanOrEqualTo(5));
      },
    );

    senaryo(
      'K24',
      'Alt klasör "Kendi rengi" iken mavi klasörün içine 3 klasör açılır',
      'Alt klasörler sırayla kendi renklerini alır',
      () async {
        await d.ayarYaz('alt_klasor_rengi', 'kendi');
        final a = await d.klasorEkle('A', renk: VurguRenk.mavi);
        final l = [
          for (var i = 0; i < 3; i++) await d.klasorEkle('$i', ustId: a.id),
        ];
        expect(l.map((x) => x.renk), VurguRenk.values.take(3));
      },
    );

    senaryo(
      'K25',
      'Alt klasörü olan klasörün rengi değiştirilir, biri elle boyanmıştır',
      'Elle boyanan kalır, ötekiler yeni rengi alır',
      () async {
        final a = await d.klasorEkle('A', renk: VurguRenk.mavi);
        final b = await d.klasorEkle('B', ustId: a.id);
        final c = await d.klasorEkle('C', ustId: a.id, renk: VurguRenk.limon);
        await d.klasorDuzenle(a.id, ad: 'A', renk: VurguRenk.mercan);
        expect(d.klasorBul(b.id)!.renk, VurguRenk.mercan);
        expect(d.klasorBul(c.id)!.renk, VurguRenk.limon);
      },
    );

    senaryo(
      'K26',
      'Rengi üstünden gelen klasör başka renkli klasöre taşınıp çöpe atılır, geri alınır',
      'Yeni üst klasörünün rengindedir',
      () async {
        final a = await d.klasorEkle('A', renk: VurguRenk.mavi);
        final b = await d.klasorEkle('B', renk: VurguRenk.pembe);
        final c = await d.klasorEkle('C', ustId: a.id);
        await d.tasi(k([c]), klasorId: b.id);
        await d.sil(k([c]));
        await d.geriGetir(k([c]));
        expect(d.klasorBul(c.id)!.renk, VurguRenk.pembe);
      },
    );
  });

  group('arama ve sıralama', () {
    setUp(() async => d = await depoAc());
    tearDown(() => d.kapat());

    for (final (i, (aranan, bulunan)) in [
      ('ISI', {'Isı ve sıcaklık'}),
      ('isi', {'Isı ve sıcaklık'}),
      ('İSTANBUL', {'istanbul turu'}),
      ('ıstanbul', {'istanbul turu'}),
      ('şeker', {'Şeker hesabı'}),
      ('SEKER', {'Şeker hesabı'}),
      ('tur plan', {'istanbul turu'}),
      ('plan   tur', {'istanbul turu'}),
      ('%', {'%50 indirim'}),
      ('_', <String>{}),
      ("d'ü", {"Mehmed'ün notu"}),
      ('🙂', {'gülen 🙂 yüz'}),
      ('zzz', <String>{}),
      ('   ', <String>{}),
    ].indexed) {
      senaryo(
        'K${27 + i}',
        'Kitaplıkta "$aranan" aranır',
        bulunan.isEmpty ? 'Sonuç çıkmaz' : 'Yalnız ${bulunan.first} bulunur',
        () async {
          await not('Isı ve sıcaklık');
          await not('istanbul turu', ozet: 'planı burada');
          await not('Şeker hesabı');
          await not('%50 indirim');
          await not("Mehmed'ün notu");
          await not('gülen 🙂 yüz');
          expect(adlar(d.ara(aranan).sayfalar), bulunan);
        },
      );
    }

    senaryo(
      'K41',
      'Aranan kelime bir sayfanın adında, ötekinin yazısında geçer',
      'Adında geçen önce gelir',
      () async {
        await not('Fizik');
        await not('Günlük', ozet: 'bugün fizik çalıştım');
        expect(d.ara('fizik').sayfalar.map((x) => x.baslik), [
          'Fizik',
          'Günlük',
        ]);
      },
    );

    senaryo(
      'K42',
      'Başka çalışma alanındaki not aranır',
      'Bu alanda çıkmaz, o alana geçince çıkar',
      () async {
        await not('Ev kirası');
        final is_ = await d.alanEkle('İş');
        await d.alanSec(is_.id);
        expect(d.ara('kira').sayfalar, isEmpty);
        await d.alanSec(d.alanlar.first.id);
        expect(d.ara('kira').sayfalar, hasLength(1));
      },
    );

    senaryo(
      'K43',
      'Sayfanın yazısı değiştirilip hemen aranır',
      'Yeni kelime bulunur, eskisi bulunmaz',
      () async {
        final n = await not('n', ozet: 'elma');
        await d.sayfaKaydet(n.id, ozet: 'armut');
        expect(d.ara('armut').sayfalar, hasLength(1));
        expect(d.ara('elma').sayfalar, isEmpty);
      },
    );

    senaryo(
      'K44',
      'Ada göre sıralanır: Çilek, Dut, Cam, İncir, Izgara, Zar',
      'Türk alfabesine göre Cam, Çilek, Dut, Izgara, İncir, Zar olur',
      () async {
        for (final a in ['Çilek', 'Dut', 'Cam', 'İncir', 'Izgara', 'Zar']) {
          await not(a);
        }
        await d.siralamaYaz(Siralama.isim);
        expect(d.sirali(d.sayfalar).map((x) => x.baslik), [
          'Cam',
          'Çilek',
          'Dut',
          'Izgara',
          'İncir',
          'Zar',
        ]);
      },
    );

    senaryo(
      'K45',
      'Sıralama ve görünüm değiştirilip uygulama kapatılıp açılır',
      'Seçimler hatırlanır',
      () async {
        await d.siralamaYaz(Siralama.isim);
        await d.gorunumYaz(Gorunum.kutular);
        await yeniden();
        expect(d.siralama, Siralama.isim);
        expect(d.gorunum, Gorunum.kutular);
      },
    );
  });

  group('çalışma alanı', () {
    setUp(() async => d = await depoAc());
    tearDown(() => d.kapat());

    senaryo(
      'K46',
      'Klasör, içindekilerle başka çalışma alanına taşınır ve alan silinir',
      'Alan geri alınınca klasör ve içi yerindedir',
      () async {
        final a = await d.klasorEkle('A');
        final alt = await d.klasorEkle('Alt', ustId: a.id);
        final n = await not('n', k: alt.id);
        final ilk = d.alan.id;
        final is_ = await d.alanEkle('İş');
        await d.alanSec(ilk);
        await d.tasi(k([a]), alanId: is_.id);
        expect(d.sayfalar, isEmpty);
        expect(await d.alanSil(is_.id), isTrue);
        await d.alanGeriGetir(is_.id);
        await d.alanSec(is_.id);
        expect(d.sayfalar.single.id, n.id);
        expect(d.klasorler(ustId: a.id).single.id, alt.id);
      },
    );

    senaryo(
      'K47',
      'Açık olan çalışma alanı silinir',
      'Başka bir alana geçilir, sayfa eklenince oraya gider',
      () async {
        final is_ = await d.alanEkle('İş');
        await d.alanSec(is_.id);
        await d.alanSil(is_.id);
        expect(d.alan.ad, 'Kişisel');
        await not('n');
        expect(d.sayfalar, hasLength(1));
      },
    );

    senaryo(
      'K48',
      'İki alanda da çöpe sayfa atılıp birinin çöpü boşaltılır',
      'Öteki alanın çöpü durur',
      () async {
        final a = await not('kişisel');
        await d.sil(s([a]));
        final is_ = await d.alanEkle('İş');
        await d.alanSec(is_.id);
        final b = await not('iş');
        await d.sil(s([b]));
        await d.copuBosalt();
        expect(d.cop, isEmpty);
        await d.alanSec(d.alanlar.first.id);
        expect(d.cop.single.ad, 'kişisel');
      },
    );

    senaryo(
      'K49',
      '15 çalışma alanı açılır, 14ü silinmeye çalışılır, sonuncusu da',
      'Bir alan her zaman kalır',
      () async {
        for (var i = 0; i < 14; i++) {
          await d.alanEkle('Alan $i');
        }
        for (final a in d.alanlar) {
          await d.alanSil(a.id);
        }
        expect(d.alanlar, hasLength(1));
        expect(d.silinenAlanlar, hasLength(14));
      },
    );
  });

  group('rastgele kullanım', () {
    for (var tohum = 1; tohum <= 20; tohum++) {
      senaryo(
        'KR${tohum.toString().padLeft(2, '0')}',
        'Karışık 150 işlem: ekle, taşı, kopyala, sil, geri al, yok et, '
            'kilitle, alan değiştir (dizi $tohum)',
        'Hiçbir adımda sahipsiz ya da görünmez sayfa kalmaz, dosyadan '
            'okunan ile ekrandaki aynıdır',
        () async {
          d = await depoAc();
          final r = math.Random(tohum);
          T? biri<T>(List<T> l) => l.isEmpty ? null : l[r.nextInt(l.length)];
          for (var i = 0; i < 150; i++) {
            final n = biri(d.sayfalar);
            final a = biri([
              for (final x in d.klasorler()) ...[
                x,
                ...d.klasorler(ustId: x.id),
              ],
            ]);
            final sec = Secim(
              sayfalar: {if (n != null && r.nextBool()) n.id},
              klasorler: {if (a != null && r.nextInt(3) == 0) a.id},
            );
            switch (r.nextInt(12)) {
              case 0 || 1 || 2:
                await not('$i', k: r.nextBool() ? a?.id : null);
              case 3 || 4:
                await d.klasorEkle('K$i', ustId: r.nextBool() ? a?.id : null);
              case 5:
                await d.tasi(sec, klasorId: biri(d.klasorler())?.id);
              case 6:
                if (d.sayfalar.length < 200) await d.kopyala(sec);
              case 7:
                await d.sil(sec);
              case 8:
                final c = biri(d.cop);
                if (c != null) await d.geriGetir(c.secim);
              case 9:
                final c = biri(d.cop);
                if (c != null) await d.yokEt(c.secim);
              case 10:
                await d.kilitle(sec, r.nextBool());
              case 11:
                if (d.alanlar.length < 3) await d.alanEkle('Alan $i');
                await d.alanSec(biri(d.alanlar)!.id);
            }
            denetle(d);
          }
          String resim(Depo d) => [
            for (final a in d.alanlar) ...[
              a.ad,
              for (final x in d.klasorler(alanId: a.id))
                '${x.id} ${x.ustId} ${x.renk} ${x.kilitli}',
            ],
            for (final x in d.sayfalar) '${x.id} ${x.klasorId} ${x.kilitli}',
          ].join('\n');
          final once = resim(d);
          await yeniden();
          expect(resim(d), once);
          await d.kapat();
        },
      );
    }
  });

  group('ekranda', () {
    setUpAll(yaziTipleriniYukle);

    ekranda(
      'K50',
      '60 klasör ve 200 sayfa varken Kitaplık açılıp en alta kaydırılır',
      'Takılmadan kayar, son sayfa menünün altında kalmaz',
      (t) async {
        d = (await t.runAsync(depoAc))!;
        await t.runAsync(() async {
          for (var i = 0; i < 60; i++) {
            await d.klasorEkle('Klasör $i');
          }
          for (var i = 0; i < 200; i++) {
            await not('Sayfa $i');
          }
        });
        await t.uygulamayiAc(d);
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        for (var i = 0; i < 60; i++) {
          await t.dragFrom(const Offset(200, 600), const Offset(0, -500));
          await t.pump(const Duration(milliseconds: 16));
        }
        await t.pumpAndSettle();
        expect(find.text('Sayfa 0').hitTestable(), findsOneWidget);
      },
    );

    ekranda(
      'K51',
      'Klasörün içindeyken + ile not eklenir',
      'O klasör hazır seçilidir, not oraya gider',
      (t) async {
        d = (await t.runAsync(depoAc))!;
        final f = await t.runAsync(() => d.klasorEkle('Fizik'));
        await t.uygulamayiAc(d);
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await t.tap(find.text('Fizik'));
        await t.pumpAndSettle();
        await t.tap(dugme('Ekle'));
        await t.pumpAndSettle();
        await t.tap(dugme('Not'));
        await t.pumpAndSettle();
        await t.tap(dugme('Fizik').last);
        await t.bekle();
        await t.bekle();
        await t.basligaYaz('İçerideki');
        await t.binding.handlePopRoute();
        await t.bekle();
        expect(d.klasorSayfalari(f!.id).single.baslik, 'İçerideki');
        expect(find.text('İçerideki'), findsOneWidget);
      },
    );

    ekranda(
      'K52',
      'Bir klasör ile bir sayfa birlikte seçilip silinir, Geri al denir',
      'İkisi de tek dokunuşla döner',
      (t) async {
        d = (await t.runAsync(depoAc))!;
        await t.runAsync(() async {
          await d.klasorEkle('Fizik');
          await not('Liste');
        });
        await t.uygulamayiAc(d);
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await t.longPress(find.text('Fizik'));
        await t.pumpAndSettle();
        await t.tap(find.text('Liste'));
        await t.pumpAndSettle();
        await t.tap(dugme('Sil'));
        await t.bekle();
        expect(find.byType(SayfaSatiri), findsNothing);
        expect(find.textContaining('2 öğe'), findsOneWidget);
        await t.tap(find.text('Geri al'));
        await t.bekle();
        expect(find.text('Fizik'), findsOneWidget);
        expect(find.text('Liste'), findsOneWidget);
      },
    );
  });
}

/// Her an doğru kalması gerekenler.
void denetle(Depo d) {
  for (final s in d.sayfalar) {
    for (final k in d.klasorYolu(s.klasorId)) {
      expect(k.alanId, s.alanId, reason: 'Sayfa ile klasörü ayrı alanda');
      expect(k.silinme, isNull);
    }
  }
  for (final k in d.klasorler()) {
    expect(d.altKlasorler(k.id), contains(k.id));
    final n = [
      for (final s in d.sayfalar)
        if (d.klasorYolu(s.klasorId).any((x) => x.id == k.id)) s,
    ].length;
    expect(d.klasorSayfaSayisi(k.id), n);
  }
  expect(d.alanlar, isNotEmpty);
}
