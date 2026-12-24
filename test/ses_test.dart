import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/ses/kayit_denetimi.dart';
import 'package:noteclub/ses/ses_icerigi.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/veri/modeller.dart';

import 'sahte.dart';
import 'yardimci.dart';

const besSn = Duration(seconds: 5);

void main() {
  late SahteSes s;
  late SahteCihaz c;

  setUp(() {
    SesMotoru.ornek = s = SahteSes();
    Cihaz.ornek = c = SahteCihaz();
    KayitDenetimi.ornek = KayitDenetimi(s);
  });

  File sesDosyasi(Directory k, [String ad = 'ders.m4a']) =>
      File('${k.path}/$ad')..writeAsBytesSync(List.filled(900, 1));

  Future<void> sesSec(WidgetTester t) async {
    await t.tap(dugme('Ekle'));
    await t.pumpAndSettle();
    await t.tap(dugme('Ses'));
    await t.pumpAndSettle();
    await t.tap(dugme('Buraya ekle'));
    await t.bekle();
  }

  group('ses içeriği', () {
    test('yazılan aynen okunur, bozuk içerik boş sayılır', () {
      final i = const SesIcerigi(dosya: 'a.m4a', sure: besSn)
          .notEkle(const SesNotu(id: '2', an: besSn, metin: 'son'))
          .notEkle(const SesNotu(id: '1', an: Duration.zero, metin: 'ilk'))
          .isaretle(const Duration(milliseconds: 3200))
          .isaretle(const Duration(milliseconds: 3900));
      final y = SesIcerigi.oku(i.yaz);
      expect(y.notlar.map((n) => n.metin), ['ilk', 'son']);
      expect(y.isaretler, [const Duration(milliseconds: 3200)]);
      expect((y.dosya, y.sure, y.ham), ('a.m4a', besSn, null));
      expect(y.ozet, 'ilk\nson');
      for (final b in ['', '{', '[]', '{"notlar":3}', 'null']) {
        expect(SesIcerigi.oku(b).bos, isTrue, reason: b);
      }
    });

    test('kayıt biterken yazılan not kaybolmaz', () async {
      final d = await depoAc();
      final x = await d.sesSayfasiEkle(
        const SesIcerigi(ham: 'a.ham'),
        baslik: 'K',
      );
      await Future.wait([
        for (var i = 0; i < 20; i++)
          d.sesDegistir(
            x.id,
            (y) => y.notEkle(SesNotu.yeni(Duration(seconds: i), 'n$i')),
          ),
        d.sesDegistir(x.id, (y) => y.kayitBitti('a.m4a', besSn)),
      ]);
      final y = await d.sesOku(x.id);
      expect(y.notlar.length, 20);
      expect((y.dosya, y.ham), ('a.m4a', null));
      expect(d.sayfa(x.id)!.ek, {'sure': 5000});
    });
  });

  test('kaydı süren sayfanın kopyası kaydı sahiplenmez', () async {
    final d = await depoAc();
    final x = await d.sesSayfasiEkle(
      SesIcerigi(ham: 'a.ham').notEkle(SesNotu.yeni(besSn, 'not')),
      baslik: 'D',
    );
    final k = (await d.kopyala(Secim(sayfalar: {x.id}))).sayfalar.single;
    final y = await d.sesOku(k);
    expect((y.ham, y.notlar.single.metin), (null, 'not'));
    expect(d.sayfa(k)!.ek.containsKey('ham'), isFalse);
    expect(d.hamKayitli('a.ham')!.id, x.id);
  });

  group('kurtarma', () {
    test(
      'yarım kalan kayıt sayfasına yazılır, sahipsizi yeni sayfa olur',
      () async {
        final d = await depoAc();
        await d.dosyalar.kok.create(recursive: true);
        d.dosyalar.dosya('a.ham').writeAsBytesSync(List.filled(4000, 1));
        d.dosyalar.dosya('b.ham').writeAsBytesSync(List.filled(4000, 1));
        d.dosyalar.dosya('bos.ham').writeAsBytesSync([]);
        final x = await d.sesSayfasiEkle(
          SesIcerigi(ham: 'a.ham').notEkle(SesNotu.yeni(besSn, 'not')),
          baslik: 'Ders',
        );
        await KayitDenetimi.ornek.kurtar(d);
        final y = await d.sesOku(x.id);
        expect(y.dosya, endsWith('.m4a'));
        expect(y.notlar.single.metin, 'not');
        expect(d.dosyalar.dosya(y.dosya!).existsSync(), isTrue);
        expect(d.sayfalar.map((s) => s.baslik), contains('Kurtarılan kayıt'));
        expect(d.sayfalar.length, 2);
        expect(
          d.dosyalar.kok.listSync().where((f) => f.path.endsWith('.ham')),
          isEmpty,
        );
      },
    );

    test('hâlâ süren kayda yeniden bağlanır', () async {
      final d = await depoAc();
      await d.dosyalar.kok.create(recursive: true);
      await s.kayitBasla(d.dosyalar.dosya('a.ham').path, 'x');
      s.kayitSure = const Duration(seconds: 40);
      final x = await d.sesSayfasiEkle(
        const SesIcerigi(ham: 'a.ham'),
        baslik: 'D',
      );
      final k = KayitDenetimi.ornek;
      await k.kurtar(d);
      expect((k.suruyor, k.sayfaId, k.sure.inSeconds), (true, x.id, 40));
      await k.bitir();
      expect((await d.sesOku(x.id)).sure.inSeconds, 40);
    });

    test('yer yokken ham kayıt silinmez', () async {
      final d = await depoAc();
      await d.dosyalar.kok.create(recursive: true);
      d.dosyalar.dosya('a.ham').writeAsBytesSync(List.filled(4000, 1));
      final x = await d.sesSayfasiEkle(
        const SesIcerigi(ham: 'a.ham'),
        baslik: 'D',
      );
      s
        ..cevrilemez = true
        ..bozuklar.add('.aac');
      await KayitDenetimi.ornek.kurtar(d);
      expect(d.dosyalar.dosya('a.ham').existsSync(), isTrue);
      expect((await d.sesOku(x.id)).ham, 'a.ham');
      await d.dosyalariTemizle();
      expect(d.dosyalar.dosya('a.ham').existsSync(), isTrue);
    });
  });

  testWidgets('kaydeder, not ekler, bitirir, dinler', (t) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await sesSec(t);
    expect(find.text('Ses ekle'), findsOneWidget);
    await t.tap(dugme('Kayda başla'));
    await t.ilerle(10);
    expect(find.text('Kaydediliyor'), findsOneWidget);
    s.kayitSure = const Duration(seconds: 12);
    await t.ilerle();
    expect(find.text('0:12'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Newton');
    await t.ilerle();
    // Not, yazmaya başlandığı ana bağlanır; gönderildiği ana değil.
    s.kayitSure = const Duration(seconds: 25);
    await t.ilerle();
    await t.tap(dugme('Notu ekle'));
    await t.ilerle();
    expect(dugme('0:12, Newton'), findsOneWidget);
    await t.tap(dugme('Bu anı işaretle'));
    await t.ilerle();
    await t.tap(dugme('Kaydı duraklat'));
    await t.ilerle();
    expect(find.text('Durakladı'), findsOneWidget);
    await t.tap(dugme('Kayda devam et'));
    await t.ilerle();

    // Ana sayfaya dönünce kayıt sürer ve hapla geri gelinir.
    await t.tap(dugme('Geri'));
    await t.ilerle(8);
    expect(dugme(RegExp('Ses kaydı sürüyor')), findsOneWidget);
    await t.tap(dugme(RegExp('Ses kaydı sürüyor')));
    await t.ilerle(8);
    await t.tap(dugme('Kaydı bitir'));
    await t.ilerle();
    await t.bekle();
    expect(s.durum, 'yok');
    expect(dugme('Dinle'), findsOneWidget);
    final x = d.sayfalar.single;
    expect(x.ek['sure'], 25000);
    expect(x.baslik, startsWith('Ses kaydı, '));

    await t.tap(dugme('0:12, Newton'));
    await t.ilerle(3);
    expect((s.caliyor, s.yer.inSeconds), (true, 12));
    s.yer = const Duration(seconds: 60);
    await t.ilerle();
    await t.bekle();
    expect(dugme('Dinle'), findsOneWidget);
    await t.tap(dugme('Hız 1'));
    await t.bekle();
    expect(dugme('Hız 1,5'), findsOneWidget);

    await t.longPress(dugme('0:12, Newton'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sil'));
    await t.silmeyiOnayla();
    await t.bekle();
    expect(dugme('0:12, Newton'), findsNothing);
    await t.tap(find.text('Geri al'));
    await t.bekle();
    expect(dugme('0:12, Newton'), findsOneWidget);
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
    await t.runAsync(d.kapat);
  });

  testWidgets('kaydederken sayfa silinirse kayıt durur, geri alınır', (
    t,
  ) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await sesSec(t);
    await t.tap(dugme('Kayda başla'));
    await t.ilerle(10);
    await t.tap(dugme('Menü'));
    await t.ilerle();
    await t.tap(find.text('Sil'));
    await t.silmeyiOnayla();
    await t.ilerle(16);
    await t.bekle();
    expect(s.durum, 'yok');
    expect(d.sayfalar, isEmpty);
    await t.tap(find.text('Geri al'));
    await t.bekle();
    final y = (await t.runAsync(() => d.sesOku(d.sayfalar.single.id)))!;
    expect(y.dosya, isNotNull);
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('izin yoksa ve mikrofon doluysa söyler, boş sayfa kalmaz', (
    t,
  ) async {
    final d = (await t.runAsync(depoAc))!;
    c.izinler[Izin.mikrofon] = IzinDurumu.kapali;
    await t.uygulamayiAc(d);
    await sesSec(t);
    await t.tap(dugme('Kayda başla'));
    await t.bekle();
    expect(find.textContaining('ses kaydedilemez'), findsOneWidget);
    expect(d.sayfalar, isEmpty);
    await t.pump(const Duration(seconds: 8));
    await t.pumpAndSettle();
    c.izinler[Izin.mikrofon] = IzinDurumu.var_;
    s.mikrofonDolu = true;
    await t.tap(dugme('Kayda başla'));
    await t.ilerle(8);
    expect(find.textContaining('Kayıt başlatılamadı'), findsOneWidget);
    expect(d.sayfalar, isEmpty);
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('telefondaki ses eklenir, bozuk ses söylenir', (t) async {
    final d = (await t.runAsync(depoAc))!;
    final k = geciciKlasor();
    c
      ..sesler = [(adres: 'content://ses/1', ad: 'Ders', sure: besSn)]
      ..alinacak = (dosya: sesDosyasi(k), ad: 'Ders');
    await t.uygulamayiAc(d);
    await sesSec(t);
    await t.tap(dugme('Ders, dinle'));
    await t.ilerle(2);
    expect((s.acik, s.caliyor), ('content://ses/1', true));
    s.yer = s.sure;
    await t.ilerle();
    await t.tap(dugme('Ders, 0:05, ekle'));
    await t.ilerle(12);
    await t.bekle();
    expect(find.text('Notlar'), findsOneWidget);
    expect(d.sayfalar.single.baslik, 'Ders');
    await t.tap(dugme('Geri'));
    await t.bekle();

    c.secilecek = [(dosya: sesDosyasi(k, 'b.txt'), ad: 'bozuk')];
    s.bozuklar.add('.');
    await sesSec(t);
    await t.tap(dugme('Başka dosya seç'));
    await t.gorun(find.text('Bu ses dosyası açılamadı'));
    expect(d.sayfalar.length, 1);
    expect(d.dosyalar.kok.listSync().length, 1);
    await t.pump(const Duration(seconds: 8));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('ses dosyası kaybolmuş sayfa açılır ve söyler', (t) async {
    final d = (await t.runAsync(depoAc))!;
    final x = (await t.runAsync(
      () => d.sesSayfasiEkle(
        const SesIcerigi(dosya: 'yok.m4a', sure: besSn),
        baslik: 'Kayıp',
      ),
    ))!;
    await t.uygulamayiAc(d);
    sayfaAc(Kabuk.anahtar.currentContext!, x.id).ignore();
    await t.bekle();
    await t.tap(dugme('Dinle'));
    await t.bekle();
    expect(find.text('Bu ses dosyası açılamadı'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('notun içine ses kaydedilir', (t) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await t.yeniNot();
    await t.enterText(find.byType(TextField).first, 'Ders');
    await t.imlec([0]);
    await t.tap(dugme('Ekle'));
    await t.pumpAndSettle();
    t.klavye(0);
    await t.pumpAndSettle();
    await t.ensureVisible(dugme('Ses').last);
    await t.pumpAndSettle();
    await t.tap(dugme('Ses').last);
    await t.bekle();
    await t.tap(dugme('Kayda başla'));
    await t.ilerle();
    s.kayitSure = const Duration(seconds: 9);
    await t.ilerle();
    expect(find.text('0:09'), findsOneWidget);
    await t.tap(find.text('Bitir ve ekle'));
    await t.ilerle();
    await t.bekle();
    expect(find.text('0:09'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.bekle();
    expect(d.sayfalar.single.tur, SayfaTuru.not);
    final metin = (await t.runAsync(() => d.icerikOku(d.sayfalar.single.id)))!;
    expect(belgeMetni(belgeOku(metin)), contains('[Ses: Ses kaydı, '));
    await t.runAsync(d.dosyalariTemizle);
    expect(d.dosyalar.kok.listSync().length, 1);
    await t.pumpWidget(const SizedBox());
    await t.bekle();
  });
}
