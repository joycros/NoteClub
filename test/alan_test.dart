import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/alanlar/alan_rozeti.dart';
import 'package:noteclub/ana/ana_bolumler.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/ortak/secilen_simgeler.dart';
import 'package:noteclub/ortak/simgeler.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  group('kayıt', () {
    test('alanlar birbirinden ayrıdır', () async {
      final d = await depoAc();
      final kisisel = d.alan;
      final k = await d.klasorEkle('Ev', renk: VurguRenk.sari);
      await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: 'Fatura');
      final okul = await d.alanEkle('  Okul ');
      expect(okul.ad, 'Okul');
      expect(d.alan.id, okul.id);
      expect(d.klasorler(), isEmpty);
      expect(d.sayfalar, isEmpty);
      await d.alanSec(kisisel.id);
      expect(d.klasorler().single.ad, 'Ev');
      expect(d.alanSayfaSayisi(kisisel.id), 1);
      await d.kapat();
    });

    test('silinen alan bütün döner; içi, klasörü ve çöpü bozulmaz', () async {
      final klasor = geciciKlasor();
      var d = await depoAc(klasor);
      final okul = await d.alanEkle('Okul');
      final f = await d.klasorEkle('Fizik', renk: VurguRenk.mavi);
      final alt = await d.klasorEkle(
        'Elektrik',
        renk: VurguRenk.lila,
        ustId: f.id,
      );
      final a = await d.sayfaEkle(SayfaTuru.not, klasorId: alt.id, baslik: 'A');
      final cop = await d.sayfaEkle(SayfaTuru.not, baslik: 'Çöpteki');
      await d.sayfaSil(cop.id);

      expect(await d.alanSil(okul.id), isTrue);
      expect(d.alan.ad, 'Kişisel');
      expect(d.silinenAlanlar.single.ad, 'Okul');
      expect(d.sayfalar, isEmpty);
      await d.kapat();

      d = await depoAc(klasor);
      expect(d.silinenAlanlar.single.ad, 'Okul');
      await d.alanGeriGetir(okul.id);
      expect(d.alan.ad, 'Kişisel', reason: 'Geri gelen alan açılmaz');
      await d.alanSec(okul.id);
      expect(d.sayfalar.single.id, a.id);
      expect(d.yolYazisi(okul.id, alt.id), 'Okul › Fizik › Elektrik');
      expect(d.sayfa(cop.id)!.silinme, isNotNull);
      await d.kapat();
    });

    test('son alan silinemez', () async {
      final d = await depoAc();
      expect(await d.alanSil(d.alan.id), isFalse);
      final b = await d.alanEkle('B');
      expect(await d.alanSil(b.id), isTrue);
      expect(await d.alanSil(d.alan.id), isFalse);
      expect(d.alanlar, hasLength(1));
      await d.kapat();
    });

    test('kalıcı silme yalnız çöpteki alanı ve içindekileri siler', () async {
      final klasor = geciciKlasor();
      var d = await depoAc(klasor);
      final ilk = d.alan;
      await d.sayfaEkle(SayfaTuru.not, baslik: 'Kalacak');
      final b = await d.alanEkle('B');
      final k = await d.klasorEkle('K', renk: VurguRenk.sari);
      await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: 'Gidecek');
      await d.alanYokEt(b.id);
      expect(d.alanBul(b.id), isNotNull, reason: 'çöpte değilken silinmez');
      await d.alanSil(b.id);
      await d.alanYokEt(b.id);
      await d.kapat();
      d = await depoAc(klasor);
      expect(d.alanlar.single.id, ilk.id);
      expect(d.silinenAlanlar, isEmpty);
      expect(d.sayfalar.single.baslik, 'Kalacak');
      await d.kapat();
    });

    test('ana sayfa bölümleri: bozuk kayıt tamamlanır', () async {
      final d = await depoAc();
      await d.ayarYaz('ana_bolumler', 'bozuk');
      expect(d.anaBolumler, hasLength(4));
      await d.ayarYaz('ana_bolumler', '[{"b":"kitaplik","a":false},{"b":"x"}]');
      expect(d.anaBolumler.first, (bolum: AnaBolum.kitaplik, acik: false));
      expect(d.anaBolumler, hasLength(4));
      await d.kapat();
    });
  });

  test('rozet harfi Türkçe büyür', () {
    expect(AlanRozeti.harf('iş'), 'İ');
    expect(AlanRozeti.harf('ılık'), 'I');
    expect(AlanRozeti.harf(' okul'), 'O');
    expect(AlanRozeti.harf(''), '?');
    expect(AlanRozeti.harf('👍 emoji'), '👍');
  });

  test('bütün simge yolları okunur ve 24x24 alana sığar', () {
    for (final s in [
      ...secilenSimgeler.values,
      S.cark,
      S.surguler,
      S.ev,
      S.kitaplik,
      S.gorevler,
      S.takvim,
    ]) {
      final b = svgYolu(s.cizgi).getBounds();
      expect(b.isEmpty, isFalse);
      expect(b.left, greaterThanOrEqualTo(0));
      expect(b.top, greaterThanOrEqualTo(0));
      expect(b.right, lessThanOrEqualTo(24));
      expect(b.bottom, lessThanOrEqualTo(24));
    }
  });

  group('ekran', () {
    Future<void> menuAc(WidgetTester t) async {
      await t.tap(dugme(RegExp('^Çalışma alanı: ')));
      await t.pumpAndSettle();
    }

    testWidgets('alan ekle, adını ve simgesini değiştir, sil, geri al', (
      t,
    ) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await menuAc(t);
      await t.tap(dugme('Yeni çalışma alanı'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Okul');
      await t.pump();
      await t.tap(dugme('Ekle').last);
      await t.bekle();
      expect(d.alan.ad, 'Okul');

      await menuAc(t);
      await t.tap(dugme('Okul alanını düzenle'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Üniversite');
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Simge: Mezuniyet',
        ),
      );
      await t.pump();
      await t.tap(dugme('Kaydet'));
      await t.bekle();
      expect(d.alan.ad, 'Üniversite');
      expect(d.alan.simge, 'sapka');
      expect(find.text('Üniversite'), findsWidgets);

      await menuAc(t);
      await t.tap(dugme('Üniversite alanını düzenle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çalışma alanını sil'));
      await t.pumpAndSettle();
      expect(find.textContaining('İçinde sayfa yok'), findsOneWidget);
      await t.tap(dugme('Vazgeç'));
      await t.pumpAndSettle();
      expect(d.alanlar, hasLength(2));

      await menuAc(t);
      await t.tap(dugme('Üniversite alanını düzenle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çalışma alanını sil'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.bekle();
      expect(d.alanlar.single.ad, 'Kişisel');

      await menuAc(t);
      await t.tap(dugme(RegExp('^Silinen çalışma alanları')));
      await t.pumpAndSettle();
      await t.tap(dugme('Üniversite alanını geri getir'));
      await t.bekle();
      expect(d.alanlar, hasLength(2));
      expect(find.text('Burası boş'), findsOneWidget);
    });

    testWidgets('son alan silinmek istenince uyarır', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await menuAc(t);
      await t.tap(dugme('Kişisel alanını düzenle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Çalışma alanını sil'));
      await t.pumpAndSettle();
      expect(find.text('Son çalışma alanı silinemez'), findsOneWidget);
      expect(d.alanlar, hasLength(1));
    });

    testWidgets('klasöre not ekle, kitaplıkta gez, geri tuşu', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Not'));
      await t.pumpAndSettle();
      await t.tap(dugme('Yeni klasör'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Fizik');
      await t.pump();
      await t.tap(dugme('Ekle').last);
      await t.bekle();
      await t.bekle();
      await t.tap(dugme('Buraya ekle'));
      await t.bekle();
      await t.bekle();
      await t.enterText(find.byType(TextField), 'Optik');
      expect(find.text('Kişisel › Fizik'), findsOneWidget);
      await t.tap(dugme('Geri').last);
      await t.bekle();
      expect(d.sayfalar.single.klasorId, d.klasorler().single.id);

      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.tap(find.text('Fizik').last);
      await t.pumpAndSettle();
      expect(find.text('Optik'), findsOneWidget);
      Future<void> geri() async {
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
      }

      await geri();
      expect(find.text('Kitaplık'), findsOneWidget);
      await geri();
      expect(find.text('Bugün'), findsOneWidget);
    });

    testWidgets('özelleştir: kapat, taşı, sıfırla', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ana sayfayı özelleştir'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kitaplık yukarı'));
      await t.pumpAndSettle();
      expect(d.anaBolumler[1].bolum, AnaBolum.kitaplik);
      await t.tap(find.byType(Anahtar).first);
      await t.pumpAndSettle();
      expect(d.anaBolumler.first, (bolum: AnaBolum.bugun, acik: false));
      await t.tap(dugme('Sıfırla'));
      await t.pumpAndSettle();
      expect(d.anaBolumler.map((b) => b.bolum), AnaBolum.values);
      expect(d.anaBolumler.every((b) => b.acik), isTrue);
    });

    testWidgets('küçük ekran, büyük yazı, uzun adlar taşmaz', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.alanEkle('Çok uzun bir çalışma alanı adı, neden olmasın');
        final k = await d.klasorEkle(
          'Uzun klasör adı ' * 3,
          renk: VurguRenk.sari,
        );
        await d.sayfaEkle(
          SayfaTuru.not,
          klasorId: k.id,
          baslik: 'Uzun not adı ' * 9,
        );
      });
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.uygulamayiAc(d, boyut: const Size(320, 568), ust: 24);
      for (final e in ['Menü', RegExp('^Çalışma alanı: ')]) {
        await t.tap(dugme(e));
        await t.pumpAndSettle();
        await t.tapAt(const Offset(300, 560));
        await t.pumpAndSettle();
      }
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kapat'));
      await t.pumpAndSettle();
      for (final s in ['Kitaplık', 'Görevler', 'Takvim']) {
        await t.tap(dugme(s));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
    });
  });
  testWidgets('Lisanslar satırı ekran okuyucuda ayrı düğmedir', (t) async {
    final h = t.ensureSemantics();
    final d = await t.runAsync(depoAc) as Depo;
    await t.uygulamayiAc(d);
    await t.tap(dugme('Menü'));
    await t.pumpAndSettle();
    await t.tap(dugme(RegExp('Ayarlar')));
    await t.pumpAndSettle();
    final satir = dugme(RegExp('hakkında'));
    await t.ensureVisible(satir);
    await t.pumpAndSettle();
    await t.tap(satir);
    await t.pumpAndSettle();
    await t.ensureVisible(dugme('Lisanslar'));
    await t.pumpAndSettle();
    expect(find.semantics.byLabel('Lisanslar'), findsOne);
    h.dispose();
  });
}
