import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/kilit/kilit_ekrani.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/veri/veritabani.dart';
import 'package:noteclub/yedek/yedek.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(() => KilitKapisi.ornek = SahteKilit());

  Future<Depo> sifreli([Directory? k]) async {
    final d = await depoAc(k);
    await d.ayarYaz('kilit_sifre', 'o:4321');
    return d;
  }

  group('şifre', () {
    senaryo(
      'L01',
      '4 kez yanlış, 1 kez doğru, yine 4 kez yanlış girilir',
      'Doğru girince sayaç sıfırlanır, bekletme olmaz',
      () async {
        final d = await sifreli();
        final k = Kilit(d);
        for (var tur = 0; tur < 2; tur++) {
          for (var i = 0; i < 4; i++) {
            expect(await k.dene('000$i'), Deneme.yanlis);
          }
          expect(k.kalanBekleme, Duration.zero);
          expect(await k.dene('1234'), Deneme.dogru);
        }
        k.dispose();
        await d.kapat();
      },
    );

    senaryo(
      'L02',
      '4 yanlıştan sonra uygulama kapatılıp açılır, bir yanlış daha girilir',
      'Kapatıp açmak sayacı sıfırlamaz, 30 saniye bekletir',
      () async {
        final d = await sifreli();
        var k = Kilit(d);
        for (var i = 0; i < 4; i++) {
          await k.dene('0000');
        }
        k.dispose();
        k = Kilit(d);
        await k.dene('0000');
        expect(k.kalanBekleme, greaterThan(const Duration(seconds: 28)));
        expect(await k.dene('1234'), Deneme.bekle);
        k.dispose();
        await d.kapat();
      },
    );

    for (final (i, x) in ['', '12', '12345', ' 1234', '1234 '].indexed) {
      senaryo(
        'L0${i + 3}',
        'Şifre 1234 iken "$x" denenir',
        'Kabul edilmez',
        () async {
          final d = await sifreli();
          final k = Kilit(d);
          expect(await k.dene(x), Deneme.yanlis);
          k.dispose();
          await d.kapat();
        },
      );
    }

    for (var tohum = 1; tohum <= 10; tohum++) {
      senaryo(
        'LR${'$tohum'.padLeft(2, '0')}',
        'Karışık 100 kilitleme, taşıma, kopyalama, silme, geri alma '
            '(dizi $tohum)',
        'Kilitli bir sayfanın yazısı aramada ve Kaldığın yer de hiç görünmez, '
            'kilit kendiliğinden kalkmaz',
        () async {
          final r = math.Random(tohum);
          final d = await sifreli();
          final kilitlenen = <String>{};
          for (var i = 0; i < 100; i++) {
            final l = d.sayfalar, k = d.klasorler();
            final s = l.isEmpty ? null : l[r.nextInt(l.length)];
            final f = k.isEmpty ? null : k[r.nextInt(k.length)];
            final sec = Secim(
              sayfalar: {if (s != null) s.id},
              klasorler: {if (f != null && r.nextInt(4) == 0) f.id},
            );
            switch (r.nextInt(8)) {
              case 0 || 1 || 2:
                final n = await d.sayfaEkle(
                  SayfaTuru.not,
                  baslik: 'S$i',
                  ozet: 'gizemli',
                  klasorId: r.nextBool() ? f?.id : null,
                );
                await d.sayfaAcildi(n.id);
              case 3:
                await d.klasorEkle('K$i', ustId: r.nextBool() ? f?.id : null);
              case 4:
                await d.kilitle(sec, true);
                kilitlenen.addAll(sec.sayfalar);
              case 5:
                await d.tasi(sec, klasorId: r.nextBool() ? f?.id : null);
              case 6:
                if (l.length < 60) await d.kopyala(sec);
              case 7:
                await d.sil(sec);
                if (r.nextBool() && d.cop.isNotEmpty) {
                  await d.geriGetir(d.cop.first.secim);
                }
            }
            for (final x in [...d.ara('gizemli').sayfalar, ...d.kaldiginYer]) {
              expect(d.sayfaKilitli(x), isFalse, reason: 'adım $i');
            }
            for (final id in kilitlenen) {
              final x = d.sayfa(id);
              if (x != null) expect(x.kilitli, isTrue, reason: 'adım $i');
            }
          }
          await d.kapat();
        },
      );
    }
  });

  group('ekranda', () {
    Future<Depo> hazirla(
      WidgetTester t, {
      Size boyut = const Size(411, 914),
    }) async {
      final d = (await t.runAsync(sifreli))!;
      await t.runAsync(() async {
        final g = await d.sayfaEkle(
          SayfaTuru.not,
          baslik: 'Günlük',
          ozet: 'gizli cümle',
        );
        await d.sayfaEkle(SayfaTuru.not, baslik: 'Açık not', ozet: 'x');
        await d.sayfaSabitle(g.id, true);
        await d.kilitle(Secim(sayfalar: {g.id}), true);
      });
      await t.uygulamayiAc(d, boyut: boyut);
      return d;
    }

    Finder kilit() => find.byType(KilitEkrani);

    ekranda(
      'L08',
      'Sabitlenmiş kilitli nota ana sayfadan dokunulur',
      'Yazısı kartta görünmez, önce şifre sorulur',
      (t) async {
        await hazirla(t);
        expect(find.textContaining('gizli cümle'), findsNothing);
        await t.tap(find.text('Günlük').first);
        await t.pumpAndSettle();
        expect(kilit(), findsOneWidget);
        expect(find.byType(NotSayfasi), findsNothing);
      },
    );

    ekranda(
      'L09',
      'Başka bir nottaki bağlantıyla kilitli nota gidilir',
      'Bağlantı kilidi aşmaz, şifre sorulur',
      (t) async {
        final d = await hazirla(t);
        final id = d.sayfalar.firstWhere((s) => s.baslik == 'Günlük').id;
        final c = t.element(find.text('Bugün').first);
        // ignore: use_build_context_synchronously
        sayfaAc(c, id);
        await t.pumpAndSettle();
        expect(kilit(), findsOneWidget);
        expect(find.byType(NotSayfasi), findsNothing);
      },
    );

    ekranda(
      'L10',
      'Kilitli not silinir, çöp kutusuna bakılır, geri alınır',
      'Çöpte yazısı görünmez, dönünce hâlâ kilitlidir',
      (t) async {
        final d = await hazirla(t);
        final id = d.sayfalar.firstWhere((s) => s.baslik == 'Günlük').id;
        await t.runAsync(() => d.sil(Secim(sayfalar: {id})));
        await t.tap(dugme('Menü'));
        await t.pumpAndSettle();
        await t.tap(find.text('Çöp kutusu'));
        await t.pumpAndSettle();
        expect(find.text('Günlük'), findsWidgets);
        expect(find.textContaining('gizli cümle'), findsNothing);
        await t.runAsync(() => d.geriGetir(Secim(sayfalar: {id})));
        expect(d.sayfa(id)!.kilitli, isTrue);
      },
    );

    ekranda(
      'L11',
      'Hepsi seçilip silinmek istenir, seçimde bir kilitli not vardır',
      'Şifre sorulur; vazgeçilirse hiçbiri silinmez',
      (t) async {
        final d = await hazirla(t);
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await t.longPress(find.text('Açık not'));
        await t.pumpAndSettle();
        await t.tap(find.text('Günlük'));
        await t.pumpAndSettle();
        await t.tap(dugme('Sil'));
        await t.silmeyiOnayla();
        await t.pumpAndSettle();
        expect(kilit(), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.bekle();
        expect(d.sayfalar, hasLength(2));
      },
    );
  });

  group('yedek', () {
    const bilgi = (veri: veriSurumu, sayfa: 3, zaman: null);
    final f = databaseFactoryFfiNoIsolate;

    /// Bütün kaydın yazıya dökülmüş hali.
    Future<String> hepsi(Depo d) async {
      final b = StringBuffer();
      for (final t in [
        'alanlar',
        'klasorler',
        'sayfalar',
        'cizimler',
        'kagitlar',
        'gorevler',
        'surumler',
      ]) {
        for (final m in await d.db.query(t)) {
          b.writeln('$t ${m.values.toList()}');
        }
      }
      return b.toString();
    }

    Future<Depo> dolu(Directory k) async {
      final d = await depoAc(k);
      final a = await d.klasorEkle('Okul', renk: VurguRenk.pembe);
      final n = await d.sayfaEkle(
        SayfaTuru.not,
        baslik: 'Işık',
        icerik: '{}',
        klasorId: a.id,
      );
      await d.sayfaKaydet(n.id, icerik: '{"x":1}', ozet: 'kırınım');
      final c = await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Devre');
      await d.cizimKaydet(
        c.id,
        sayfaId: c.id,
        yapi: '{"sayfalar":[]}',
        degisen: {'k': Uint8List.fromList(List.generate(5000, (i) => i % 251))},
        kalan: ['k'],
      );
      await d.gorevEkle(ad: 'Rapor', gun: DateTime(2030), saat: 600);
      final cop = await d.sayfaEkle(SayfaTuru.not, baslik: 'Çöpteki');
      await d.sil(Secim(sayfalar: {cop.id}));
      final is_ = await d.alanEkle('İş');
      await d.alanSec(is_.id);
      final g = await d.sayfaEkle(SayfaTuru.not, baslik: 'Kilitli');
      await d.kilitle(Secim(sayfalar: {g.id}), true);
      final sil = await d.alanEkle('Silinen alan');
      await d.alanSil(sil.id);
      return d;
    }

    senaryo(
      'Y01',
      'Not, çizim, görev, çöp, kilitli not ve silinmiş alan içeren yedek '
          'boş telefona yüklenir',
      'Kaydın her satırı birebir aynıdır',
      () async {
        final k = geciciKlasor();
        final a = await dolu(k);
        final once = await hepsi(a);
        await a.kapat();
        final d = await depoAc();
        final y = await yedegiKoy(f, d.yol, simdiki: d, gelen: k, bilgi: bilgi);
        expect(await hepsi(y), once);
        await y.kapat();
      },
    );

    senaryo(
      'Y02',
      'Yedek ard arda iki kez yüklenir, arada yeni not eklenir',
      'İkincisinden sonra yalnız yedektekiler kalır, sayfa çoğalmaz',
      () async {
        Future<Directory> yap() async {
          final k = geciciKlasor();
          await (await dolu(k)).kapat();
          return k;
        }

        var d = await depoAc();
        d = await yedegiKoy(
          f,
          d.yol,
          simdiki: d,
          gelen: await yap(),
          bilgi: bilgi,
        );
        final n = d.alanlar.expand((a) => d.klasorler(alanId: a.id)).length;
        await d.sayfaEkle(SayfaTuru.not, baslik: 'arada');
        d = await yedegiKoy(
          f,
          d.yol,
          simdiki: d,
          gelen: await yap(),
          bilgi: bilgi,
        );
        expect(d.ara('arada').sayfalar, isEmpty);
        expect(d.alanlar.expand((a) => d.klasorler(alanId: a.id)).length, n);
        await d.kapat();
      },
    );

    ekranda(
      'Y03',
      'Kilitli notlu yedek, hiç şifresi olmayan telefona yüklenip nota '
          'dokunulur',
      'Kapıda kalınmaz: yeni şifre koydurur, sonra not açılır',
      (t) async {
        final y = (await t.runAsync(() async {
          final k = geciciKlasor();
          final a = await dolu(k);
          await a.kapat();
          final d = await depoAc();
          final y = await yedegiKoy(
            f,
            d.yol,
            simdiki: d,
            gelen: k,
            bilgi: bilgi,
          );
          await y.alanSec(y.alanlar.firstWhere((a) => a.ad == 'İş').id);
          return y;
        }))!;
        await t.uygulamayiAc(y);
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await t.tap(find.text('Kilitli').first);
        await t.pumpAndSettle();
        expect(find.text('Yeni şifre'), findsOneWidget);
        for (final h in '24682468'.split('')) {
          await t.tap(dugme(h).last);
          await t.bekle();
        }
        await t.bekle();
        await t.pumpAndSettle();
        expect(find.byType(NotSayfasi), findsOneWidget);
      },
    );

    senaryo(
      'Y04',
      'Hatırlatması olan telefona başka görevli yedek yüklenir',
      'Eski görevin bildirimi kalkar, yedektekininki kurulur',
      () async {
        final k = geciciKlasor();
        await (await dolu(k)).kapat();
        final d = await depoAc();
        await d.gorevEkle(ad: 'Eski iş', gun: DateTime(2031), saat: 60);
        await d.gorevEkle(ad: 'Eski iş 2', gun: DateTime(2031), saat: 61);
        final b = SahteBildirimler()..izin = true;
        var h = Hatirlatici(d, b, dokunuldu: (_) {});
        await h.basla();
        expect(b.planli, hasLength(2));
        h.birak();
        final y = await yedegiKoy(f, d.yol, simdiki: d, gelen: k, bilgi: bilgi);
        h = Hatirlatici(y, b, dokunuldu: (_) {});
        await h.basla();
        expect(b.planli.values.single.baslik, 'Rapor');
        h.birak();
        await y.kapat();
      },
    );

    senaryo(
      'Y05',
      'Yedeğin veri dosyası 20 ayrı yerinden kesik gelir',
      'Ya hata söylenir ve şimdiki notlar durur ya da eksiksiz açılır',
      () async {
        for (var i = 0; i < 20; i++) {
          final k = geciciKlasor();
          await (await dolu(k)).kapat();
          final v = File('${k.path}/noteclub.db');
          final b = v.readAsBytesSync();
          v.writeAsBytesSync(b.sublist(0, b.length * i ~/ 20));
          final h = geciciKlasor();
          final d = await depoAc(h);
          await d.sayfaEkle(SayfaTuru.not, baslik: 'Şimdiki');
          Depo? y;
          try {
            y = await yedegiKoy(f, d.yol, simdiki: d, gelen: k, bilgi: bilgi);
          } on Object {
            y = null;
          }
          if (y == null) {
            final s = d.kapandi ? await depoAc(h) : d;
            expect(s.sayfalar.single.baslik, 'Şimdiki', reason: '$i/20');
            await s.kapat();
          } else {
            expect(
              y.alanlar.expand((a) => y!.klasorler(alanId: a.id)),
              isNotEmpty,
              reason: '$i/20 kesik yedek boş açıldı',
            );
            await y.kapat();
          }
        }
      },
    );
  });
}
