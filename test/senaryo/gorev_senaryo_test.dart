import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/takvim/ay_izgarasi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

final bugun = gunBasi(DateTime.now());
DateTime gun(int n) => DateTime(bugun.year, bugun.month, bugun.day + n);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Depo d;
  late SahteBildirimler b;
  late Hatirlatici h;

  Future<void> sakin() => Future<void>.delayed(const Duration(milliseconds: 5));
  Future<Gorev> ekle(String ad, int g, {int? saat, bool etkinlik = false}) =>
      d.gorevEkle(ad: ad, gun: gun(g), saat: saat, etkinlik: etkinlik);

  group('tarih', () {
    for (final (i, (simdi, g, beklenen)) in [
      (DateTime(2026, 12, 31, 23, 59), DateTime(2027), 'Yarın'),
      (DateTime(2027, 1, 1, 0, 1), DateTime(2026, 12, 31), 'Dün'),
      (DateTime(2028, 2, 28, 12), DateTime(2028, 2, 29), 'Yarın'),
      (DateTime(2028, 2, 28, 12), DateTime(2028, 3), '1 Mart, Çarşamba'),
      (DateTime(2027, 2, 28, 12), DateTime(2027, 3), 'Yarın'),
      (DateTime(2026, 12, 20), DateTime(2027, 1, 15), '15 Ocak, Cuma'),
      (DateTime(2026, 12, 20), DateTime(2027, 6, 15), '15 Haziran 2027'),
      (DateTime(2026, 3, 29, 1), DateTime(2026, 3, 30), 'Yarın'),
      (DateTime(2026, 10, 25, 23), DateTime(2026, 10, 25), 'Bugün'),
    ].indexed) {
      senaryo(
        'G${'${i + 1}'.padLeft(2, '0')}',
        '${simdi.day}.${simdi.month}.${simdi.year} '
            '${saatYazisi(simdi.hour * 60 + simdi.minute)} iken '
            '${g.day}.${g.month}.${g.year} gününün işine bakılır',
        '"$beklenen" yazar',
        () async => expect(isGunu(g, simdi: simdi), beklenen),
      );
    }

    for (final (i, (ay, hafta)) in [
      (DateTime(2027, 2), 4),
      (DateTime(2028, 2), 5),
      (DateTime(2026, 8), 6),
      (DateTime(2026, 12), 5),
      (DateTime(2027, 1), 5),
      (DateTime(2027, 5), 6),
    ].indexed) {
      senaryo(
        'G${i + 10}',
        'Takvimde ${ay.month}.${ay.year} açılır',
        '$hafta hafta görünür, ilk gün Pazartesidir, ayın son günü içindedir',
        () async {
          expect(AyIzgarasi.haftaSayisi(ay), hafta);
          final ilk = AyIzgarasi.ilkGun(ay);
          expect(ilk.weekday, DateTime.monday);
          final son = DateTime(ay.year, ay.month + 1, 0);
          expect(gunFarki(ilk, son), lessThan(hafta * 7));
        },
      );
    }
  });

  group('hatırlatma', () {
    setUp(() async {
      d = await depoAc();
      b = SahteBildirimler()..izin = true;
      h = Hatirlatici(d, b, dokunuldu: (_) {});
      await h.basla();
    });
    tearDown(() async {
      h.birak();
      await d.kapat();
    });

    senaryo(
      'G16',
      'Aynı güne, aynı saate 3 görev konur',
      'Üçü için de ayrı hatırlatma kurulur',
      () async {
        for (final a in ['Süt', 'Ekmek', 'Yumurta']) {
          await ekle(a, 1, saat: 540);
        }
        await sakin();
        expect(b.planli.values.map((x) => x.baslik).toSet(), hasLength(3));
      },
    );

    senaryo(
      'G17',
      'Yarın 00:00 ve 23:59 için görev konur',
      'İkisi de doğru güne, doğru dakikaya kurulur',
      () async {
        await ekle('Gece', 1, saat: 0);
        await ekle('Geç', 1, saat: 1439);
        await sakin();
        expect(b.planli.values.map((x) => x.an).toSet(), {
          gun(1),
          gun(1).add(const Duration(hours: 23, minutes: 59)),
        });
      },
    );

    senaryo(
      'G18',
      'Yarınki görevin günü düne alınır',
      'Hatırlatması kalkar, görev gecikmiş olarak durur',
      () async {
        final g = await ekle('Rapor', 1, saat: 600);
        await sakin();
        await d.gorevDuzenle(
          g.id,
          ad: g.ad,
          gun: gun(-1),
          saat: 600,
          renk: g.renk,
        );
        await sakin();
        expect(b.planli, isEmpty);
        expect(d.gorevGruplari(DateTime.now()).bugun, hasLength(1));
      },
    );

    senaryo(
      'G19',
      'Görev bitirilir, sonra yanlışlıkla bitirildiği için geri açılır',
      'Hatırlatma kalkar, geri açılınca yeniden kurulur',
      () async {
        final g = await ekle('Rapor', 1, saat: 600);
        await d.gorevTamamla(g.id, true);
        await sakin();
        expect(b.planli, isEmpty);
        await d.gorevTamamla(g.id, false);
        await sakin();
        expect(b.planli, hasLength(1));
      },
    );

    senaryo(
      'G20',
      'Saatli görev silinir, Geri al denir',
      'Hatırlatma aynı saate yeniden kurulur',
      () async {
        final g = await ekle('Rapor', 1, saat: 600);
        await sakin();
        final once = b.planli[g.no];
        await d.gorevSil(g.id);
        await sakin();
        expect(b.planli, isEmpty);
        await d.gorevKoy(g);
        await sakin();
        expect(b.planli[g.no], once);
      },
    );

    senaryo(
      'G21',
      'Saatli görevin saati kaldırılır',
      'Hatırlatma kalkar, görev kalır',
      () async {
        final g = await ekle('Rapor', 1, saat: 600);
        await sakin();
        await d.gorevDuzenle(
          g.id,
          ad: g.ad,
          gun: g.gun,
          saat: null,
          renk: g.renk,
        );
        await sakin();
        expect(b.planli, isEmpty);
        expect(d.gorev(g.id)!.saat, isNull);
      },
    );

    senaryo(
      'G22',
      'Görevin yalnız adı değiştirilir',
      'Bildirimde yeni ad çıkar, ikinci bildirim oluşmaz',
      () async {
        final g = await ekle('Rapr', 1, saat: 600);
        await sakin();
        await d.gorevDuzenle(
          g.id,
          ad: 'Rapor',
          gun: g.gun,
          saat: g.saat,
          renk: g.renk,
        );
        await sakin();
        expect(b.planli.values.single.baslik, 'Rapor');
      },
    );

    senaryo(
      'G23',
      'Uygulama kapatılıp açılır',
      'Kurulu hatırlatmalar iki katına çıkmaz, eksilmez',
      () async {
        for (var i = 1; i < 6; i++) {
          await ekle('$i', i, saat: 600);
        }
        await sakin();
        h.birak();
        h = Hatirlatici(d, b, dokunuldu: (_) {});
        await h.basla();
        expect(b.planli, hasLength(5));
      },
    );

    senaryo(
      'G24',
      'Bitmiş 3, bitmemiş 2 görev varken "Bitenleri temizle" denir',
      'Yalnız bitenler gider, bitmiş etkinlik ve öteki işler kalır',
      () async {
        for (var i = 0; i < 5; i++) {
          final g = await ekle('$i', 1, saat: 600 + i);
          if (i < 3) await d.gorevTamamla(g.id, true);
        }
        final e = await ekle('Konser', 0, etkinlik: true);
        await d.gorevTamamla(e.id, true);
        await d.bitenleriSil();
        await sakin();
        expect(d.butunGorevler.map((g) => g.ad).toSet(), {'3', '4', 'Konser'});
        expect(b.planli, hasLength(2));
      },
    );

    senaryo(
      'G25',
      '300 saatli görev varken en yakın 150si bitirilir',
      'Sıradakiler kurulur, telefonda en çok 200 hatırlatma olur',
      () async {
        final l = [
          for (var i = 0; i < 300; i++) await ekle('$i', 1 + i, saat: 600),
        ];
        await sakin();
        expect(b.planli, hasLength(200));
        for (final g in l.take(150)) {
          await d.gorevTamamla(g.id, true);
        }
        await sakin();
        expect(b.planli.values.map((x) => x.baslik).toSet(), {
          for (var i = 150; i < 300; i++) '$i',
        });
      },
    );

    senaryo(
      'G26',
      'Çok uzun adlı ve emojili etkinlik konur',
      'Bildirim adı ve saati bozulmadan çıkar',
      () async {
        final ad = '${'Doğum günü 🎂 ' * 12}son'.trim();
        await ekle(ad, 1, saat: 5, etkinlik: true);
        await sakin();
        expect(b.planli.values.single.baslik, ad);
        expect(b.planli.values.single.metin, 'Etkinlik, 00:05');
      },
    );

    for (var tohum = 1; tohum <= 15; tohum++) {
      senaryo(
        'GR${'$tohum'.padLeft(2, '0')}',
        'Karışık 120 görev işlemi: ekle, ertele, saati değiştir, bitir, geri '
            'aç, sil, geri al (dizi $tohum)',
        'Telefondaki hatırlatmalar hep görevlerle aynıdır, gruplarda hiçbir '
            'görev kaybolmaz, dosyadan okunan aynıdır',
        () async {
          final r = math.Random(tohum);
          final silinen = <Gorev>[];
          int? saat() => r.nextBool() ? r.nextInt(1440) : null;
          for (var i = 0; i < 120; i++) {
            final l = d.butunGorevler.toList();
            final g = l.isEmpty ? null : l[r.nextInt(l.length)];
            switch (r.nextInt(8)) {
              case 0 || 1 || 2:
                await ekle(
                  'İş $i',
                  r.nextInt(40) - 10,
                  saat: saat(),
                  etkinlik: r.nextInt(3) == 0,
                );
              case 3 || 4 when g != null:
                await d.gorevDuzenle(
                  g.id,
                  ad: 'Yeni $i',
                  gun: gun(r.nextInt(40) - 10),
                  saat: saat(),
                  renk: VurguRenk.values[r.nextInt(8)],
                );
              case 5 when g != null:
                await d.gorevTamamla(g.id, !g.bitti);
              case 6 when g != null:
                await d.gorevSil(g.id);
                silinen.add(g);
              case 7 when silinen.isNotEmpty:
                await d.gorevKoy(silinen.removeLast());
              default:
            }
            final gr = d.gorevGruplari(DateTime.now());
            expect(
              gr.bugun.length + gr.yaklasan.length + gr.biten.length,
              d.butunGorevler.where((g) => !g.etkinlik).length,
            );
          }
          await sakin();
          expect(b.planli, h.hesapla(DateTime.now()));
          final once = {for (final g in d.butunGorevler) g.id: g.yaz};
          final d2 = await Depo.ac(databaseFactoryFfiNoIsolate, d.yol);
          expect({for (final g in d2.butunGorevler) g.id: g.yaz}, once);
          await d2.kapat();
        },
      );
    }
  });

  group('ekranda', () {
    setUpAll(yaziTipleriniYukle);
    Future<void> ac(WidgetTester t, {Size boyut = const Size(411, 914)}) async {
      Bildirimler.ornek = b = SahteBildirimler()..izin = true;
      d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: boyut);
    }

    Future<void> kapa(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
      Bildirimler.ornek = TelefonBildirimleri();
    }

    Future<void> pencere(WidgetTester t, String tur) async {
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme(tur));
      await t.pumpAndSettle();
    }

    Future<void> kaydet(WidgetTester t, [String ad = 'Ekle']) async {
      await t.tap(dugme(ad).hitTestable().first);
      await t.bekle();
      await t.pumpAndSettle();
    }

    ekranda(
      'G27',
      'Görev adı boş ya da yalnız boşluk bırakılıp Ekle ye basılır',
      'Kaydedilmez, pencere açık kalır',
      (t) async {
        await ac(t);
        await pencere(t, 'Görev');
        await t.tap(dugme('Ekle').hitTestable().first, warnIfMissed: false);
        await t.bekle();
        await t.enterText(find.byType(EditableText), '    ');
        await t.pump();
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.bekle();
        expect(d.butunGorevler, isEmpty);
        expect(find.text('Yeni görev'), findsOneWidget);
        await kapa(t);
      },
    );

    ekranda(
      'G28',
      'Görev yazılırken geri tuşuna basılır',
      'Pencere kapanır, yarım görev kaydedilmez',
      (t) async {
        await ac(t);
        await pencere(t, 'Görev');
        await t.enterText(find.byType(EditableText), 'Yarım');
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        expect(find.text('Yeni görev'), findsNothing);
        expect(d.butunGorevler, isEmpty);
        await kapa(t);
      },
    );

    ekranda(
      'G29',
      'Ekle düğmesine çok hızlı iki kez basılır',
      'Bir görev eklenir',
      (t) async {
        await ac(t);
        await pencere(t, 'Görev');
        await t.enterText(find.byType(EditableText), 'Süt al');
        await t.pump();
        final yer = t.getCenter(dugme('Ekle').hitTestable().first);
        await t.tapAt(yer);
        await t.tapAt(yer);
        await t.bekle();
        await t.pumpAndSettle();
        expect(d.butunGorevler, hasLength(1));
        await kapa(t);
      },
    );

    ekranda(
      'G30',
      '6 renkten her biriyle görev eklenir',
      'Her görev seçilen renkle kaydedilir',
      (t) async {
        await ac(t);
        const l = [
          VurguRenk.sari,
          VurguRenk.mavi,
          VurguRenk.lila,
          VurguRenk.yesil,
          VurguRenk.mercan,
          VurguRenk.pembe,
        ];
        for (final c in l) {
          await pencere(t, 'Görev');
          await t.enterText(find.byType(EditableText), c.ad);
          await t.pump();
          await t.tap(dugme('Renk: ${c.okunus}'));
          await t.pump();
          await kaydet(t);
        }
        expect(
          {for (final g in d.butunGorevler) g.ad: g.renk},
          {for (final c in l) c.ad: c},
        );
        await kapa(t);
      },
    );

    ekranda(
      'G31',
      'Takvimde 14 ay ileri gidilir, ay adına dokunulur',
      'Yıl doğru yazar, dokununca bu aya ve bugüne döner',
      (t) async {
        await ac(t);
        await t.tap(dugme('Takvim'));
        await t.pumpAndSettle();
        for (var i = 0; i < 14; i++) {
          await t.tap(dugme('Sonraki ay'));
          await t.pumpAndSettle();
        }
        final h = DateTime(bugun.year, bugun.month + 14);
        String ad(DateTime x) => '${aylar[x.month - 1]} ${x.year}, bugüne dön';
        await t.tap(dugme(ad(h)));
        await t.pumpAndSettle();
        expect(dugme(ad(bugun)), findsOneWidget);
        await kapa(t);
      },
    );

    ekranda(
      'G32',
      '3 gün önceki bitmemiş görev varken uygulama açılır',
      'Görevlerde kırmızı tarihle en üstte durur, bitirilince Biten e geçer',
      (t) async {
        await ac(t);
        await t.runAsync(() async {
          await ekle('Bugünkü', 0);
          await ekle('Gecikmiş', -3);
        });
        await t.tap(dugme('Görevler'));
        await t.pumpAndSettle();
        final a = t.getTopLeft(find.text('Gecikmiş').hitTestable()).dy;
        expect(
          a,
          lessThan(t.getTopLeft(find.text('Bugünkü').hitTestable()).dy),
        );
        await t.tap(dugme('Gecikmiş, bitir').hitTestable());
        await t.bekle();
        await t.pumpAndSettle();
        expect(d.gorevGruplari(DateTime.now()).biten.single.ad, 'Gecikmiş');
        await kapa(t);
      },
    );

    ekranda(
      'G33',
      'Aynı güne 12 iş eklenip Takvimde o güne bakılır',
      'Hepsi listelenir, sonuncusu kaydırınca menünün üstünde görünür',
      (t) async {
        await ac(t);
        await t.runAsync(() async {
          for (var i = 0; i < 12; i++) {
            await ekle('İş $i', 0, saat: 60 * i + 30);
          }
        });
        await t.tap(dugme('Takvim'));
        await t.pumpAndSettle();
        await t.dragFrom(const Offset(200, 700), const Offset(0, -3000));
        await t.pumpAndSettle();
        expect(find.text('İş 11').hitTestable(), findsOneWidget);
        await kapa(t);
      },
    );

    ekranda(
      'G34',
      'Yazı boyu %200 iken görev penceresi açılıp 200 harflik ad yazılır',
      'Taşma olmaz, Ekle düğmesine ulaşılır',
      (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await ac(t, boyut: const Size(360, 640));
        await pencere(t, 'Görev');
        await t.enterText(find.byType(EditableText), 'uzun ' * 40);
        await t.pumpAndSettle();
        await t.ensureVisible(dugme('Ekle').last);
        await t.pumpAndSettle();
        await kaydet(t);
        expect(d.butunGorevler, hasLength(1));
        await t.tap(dugme('Görevler'));
        await t.pumpAndSettle();
        await kapa(t);
      },
    );

    ekranda(
      'G35',
      'Bildirim izni kapalıyken saatli görev eklenip Ayarlar a basılır',
      'Görev kayıtlıdır, telefonun ayarı açılır',
      (t) async {
        await ac(t);
        b
          ..izin = false
          ..izinVerir = false;
        await pencere(t, 'Görev');
        await t.enterText(find.byType(EditableText), 'Süt');
        await t.pump();
        await t.tap(dugme('Yarın'));
        await t.pump();
        await t.tap(dugme('Saat, yok'));
        await t.pumpAndSettle();
        await t.tap(dugme('Tamam'));
        await t.pumpAndSettle();
        await t.tap(dugme('Ekle').hitTestable().first);
        await t.bekle();
        await t.pump(const Duration(milliseconds: 600));
        expect(d.butunGorevler.single.saat, isNotNull);
        await t.tap(find.text('Ayarlar'));
        await t.pump();
        expect(b.olaylar, contains('ayarlar'));
        await kapa(t);
      },
    );
  });
}
