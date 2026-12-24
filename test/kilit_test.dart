import 'package:appflowy_editor/appflowy_editor.dart' show AppFlowyEditor;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/kilit/kilit_ekrani.dart';
import 'package:noteclub/kitaplik/kitaplik_parcalari.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/veri/modeller.dart';

import 'sahte.dart';
import 'yardimci.dart';

late SahteKilit kapi;

extension on WidgetTester {
  Future<void> sifre(String s) async {
    for (final h in s.split('')) {
      await tap(dugme(h).last);
      await pump(const Duration(milliseconds: 20));
    }
    await bekle();
    await bekle();
  }

  Future<void> yasam(List<AppLifecycleState> l) async {
    for (final s in l) {
      binding.handleAppLifecycleStateChanged(s);
    }
  }

  Future<void> arkaya() => yasam([
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);

  Future<void> one() async {
    await yasam([
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await pump();
  }

  Future<void> geriTusu() async {
    await binding.handlePopRoute();
    await bekle();
  }

  Finder get kilitEkrani => find.byType(KilitEkrani);
}

Future<Depo> hazirla(
  WidgetTester t, {
  bool sifre = true,
  bool acik = false,
  Map<String, String> ayar = const {},
  Future<void> Function(Depo)? once,
}) async {
  final d = (await t.runAsync(depoAc))!;
  await t.runAsync(() async {
    if (sifre) {
      await d.ayarYaz('kilit_sifre', await kapi.ozet('1234'));
      await d.ayarYaz('kilit_hane', '4');
    }
    if (acik) await d.ayarYaz('kilit_acik', '1');
    for (final MapEntry(:key, :value) in ayar.entries) {
      await d.ayarYaz(key, value);
    }
    final f = await d.klasorEkle('Fizik');
    await d.sayfaEkle(SayfaTuru.not, baslik: 'Günlük', ozet: 'çok gizli cümle');
    await d.sayfaEkle(SayfaTuru.not, baslik: 'Alışveriş', ozet: 'süt ekmek');
    await d.sayfaEkle(
      SayfaTuru.not,
      klasorId: f.id,
      baslik: 'Dalgalar',
      ozet: 'frekans',
    );
    await once?.call(d);
  });
  await t.uygulamayiAc(d);
  return d;
}

String kimlik(Depo d, String ad) =>
    d.sayfalar.firstWhere((s) => s.baslik == ad).id;

Finder anahtar(String ad) =>
    find.byWidgetPredicate((w) => w is Anahtar && w.etiket == ad);

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(() => KilitKapisi.ornek = kapi = SahteKilit());

  group('uygulama kilidi', () {
    testWidgets('açılışta sorar, yanlış girilince açmaz, doğruyla açar', (
      t,
    ) async {
      await hazirla(t, acik: true);
      expect(t.kilitEkrani, findsOneWidget);
      expect(find.text('Dalgalar'), findsNothing);
      await t.sifre('1111');
      expect(find.text('Şifre yanlış'), findsOneWidget);
      await t.sifre('1234');
      expect(t.kilitEkrani, findsNothing);
      expect(find.text('Dalgalar'), findsWidgets);
    });

    testWidgets('5 yanlışta 30 saniye bekletir, sonra doğru şifre açar', (
      t,
    ) async {
      final d = await hazirla(t, acik: true);
      for (var i = 0; i < 5; i++) {
        await t.tap(dugme('9'));
        await t.tap(dugme('9'));
        await t.tap(dugme('9'));
        await t.tap(dugme('9'));
        await t.ilerle(2);
      }
      expect(find.textContaining('saniye bekle'), findsOneWidget);
      expect(Kilit.ornek!.kalanBekleme.inSeconds, inInclusiveRange(27, 30));
      // Beklerken doğru şifre de işe yaramaz.
      for (final h in '1234'.split('')) {
        await t.tap(dugme(h));
      }
      await t.ilerle(2);
      expect(t.kilitEkrani, findsOneWidget);
      // Uygulama kapatılıp açılınca bekleme sürer.
      await t.pumpWidget(const SizedBox());
      await t.uygulamayiAcBeklemeden(d);
      expect(find.textContaining('saniye bekle'), findsOneWidget);
      await t.runAsync(() => d.ayarYaz('kilit_bekle', '1'));
      await t.pump(const Duration(milliseconds: 300));
      await t.sifre('1234');
      expect(t.kilitEkrani, findsNothing);
      expect(d.ayar('kilit_yanlis'), '0');
    });

    test('saat geri alınırsa bekleme en çok 30 saniyedir', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final d = await depoAc();
      var an = DateTime(2026, 12, 24, 12);
      await d.ayarYaz('kilit_sifre', 'o:4321');
      final k = Kilit(d, saat: () => an);
      for (var i = 0; i < 5; i++) {
        await k.dene('0000');
      }
      an = DateTime(2020);
      expect(k.kalanBekleme, const Duration(seconds: 30));
      an = DateTime(2027);
      expect(k.kalanBekleme, Duration.zero);
      k.dispose();
      await d.kapat();
    });

    testWidgets('süre dolmadan dönünce sormaz, dolunca ilk karede sorar', (
      t,
    ) async {
      final d = await hazirla(t, acik: true, ayar: {'kilit_sure': '60'});
      await t.sifre('1234');
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsNothing);
      var an = DateTime.now();
      // Aynı depo, elle ilerleyen saat.
      await t.pumpWidget(const SizedBox());
      final k = Kilit(d, saat: () => an)..ac();
      k.didChangeAppLifecycleState(AppLifecycleState.hidden);
      k.didChangeAppLifecycleState(AppLifecycleState.paused);
      an = an.add(const Duration(seconds: 59));
      k.didChangeAppLifecycleState(AppLifecycleState.hidden);
      expect(k.kapali, isFalse);
      k.didChangeAppLifecycleState(AppLifecycleState.inactive);
      k.didChangeAppLifecycleState(AppLifecycleState.resumed);
      k.didChangeAppLifecycleState(AppLifecycleState.inactive);
      k.didChangeAppLifecycleState(AppLifecycleState.hidden);
      k.didChangeAppLifecycleState(AppLifecycleState.paused);
      an = an.add(const Duration(seconds: 60));
      k.didChangeAppLifecycleState(AppLifecycleState.hidden);
      expect(k.kapali, isTrue, reason: 'Öne gelmeden, daha gizliyken');
      k.dispose();
    });

    testWidgets('Hemen: her dönüşte sorar; bildirim perdesi inince sormaz', (
      t,
    ) async {
      await hazirla(t, acik: true, ayar: {'kilit_sure': '0'});
      await t.sifre('1234');
      await t.yasam([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await t.pump();
      expect(t.kilitEkrani, findsNothing);
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsOneWidget);
      expect(find.text('Dalgalar'), findsNothing);
      await t.sifre('1234');
      expect(find.text('Dalgalar'), findsWidgets);
    });

    testWidgets('kendi açtığı kamera ve galeriden dönünce sormaz', (t) async {
      await hazirla(t, acik: true, ayar: {'kilit_sure': '0'});
      await t.sifre('1234');
      kapi.disari!();
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsNothing);
      // Hak bir keredir; sonraki çıkışta yine sorulur.
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsOneWidget);
    });

    testWidgets('açılan ekranda çok uzun kalınırsa sorar', (t) async {
      final d = await hazirla(t, acik: true);
      await t.pumpWidget(const SizedBox());
      var an = DateTime.now();
      final k = Kilit(d, saat: () => an)..ac();
      kapi.disari!();
      k.didChangeAppLifecycleState(AppLifecycleState.paused);
      an = an.add(const Duration(minutes: 9));
      k.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(k.kapali, isFalse);
      kapi.disari!();
      k.didChangeAppLifecycleState(AppLifecycleState.paused);
      an = an.add(const Duration(minutes: 11));
      k.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(k.kapali, isTrue);
      k.dispose();
    });

    testWidgets('kilitlenince açık sayfa ve yazılan durur', (t) async {
      final d = await hazirla(t, acik: true, ayar: {'kilit_sure': '0'});
      await t.sifre('1234');
      await t.tap(find.text('Alışveriş').first);
      await t.bekle();
      await t.bekle();
      await t.enterText(
        find
            .descendant(
              of: find.byType(NotSayfasi),
              matching: find.byType(EditableText),
            )
            .first,
        'Alışveriş yarım',
      );
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsOneWidget);
      expect(find.byType(AppFlowyEditor), findsNothing);
      // Geri tuşu arkadaki sayfayı kapatmaz.
      var cikti = false;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (c) async {
          if (c.method == 'SystemNavigator.pop') cikti = true;
          return null;
        },
      );
      await t.geriTusu();
      expect(cikti, isTrue);
      expect(t.kilitEkrani, findsOneWidget);
      await t.sifre('1234');
      expect(find.byType(AppFlowyEditor), findsOneWidget);
      expect(find.text('Alışveriş yarım'), findsWidgets);
      await t.geriTusu();
      expect(d.sayfalar.any((s) => s.baslik == 'Alışveriş yarım'), isTrue);
    });

    testWidgets('parmak izi: kendiliğinden sorar, tamamsa açar', (t) async {
      kapi
        ..parmak_ = true
        ..parmakSonucu = 'tamam';
      await hazirla(t, acik: true);
      await t.bekle();
      expect(kapi.parmakSoruldu, 1);
      expect(t.kilitEkrani, findsNothing);
    });

    testWidgets('parmak izinden vazgeçince şifreyle açılır', (t) async {
      kapi.parmak_ = true;
      await hazirla(t, acik: true);
      await t.bekle();
      expect(t.kilitEkrani, findsOneWidget);
      await t.tap(dugme('Parmak izi ile aç'));
      await t.pump();
      expect(kapi.parmakSoruldu, 2);
      await t.sifre('1234');
      expect(t.kilitEkrani, findsNothing);
    });

    testWidgets('şifremi unuttum: telefon kilidiyle yeni şifre konur', (
      t,
    ) async {
      final d = await hazirla(t, acik: true);
      await t.tap(dugme('Şifremi unuttum'));
      await t.bekle();
      expect(find.text('Yeni şifre'), findsOneWidget);
      await t.tap(dugme('6 haneli yap'));
      await t.pumpAndSettle();
      await t.sifre('246810');
      await t.sifre('246811');
      expect(find.textContaining('aynı değildi'), findsOneWidget);
      await t.sifre('246810');
      await t.sifre('246810');
      expect(t.kilitEkrani, findsNothing);
      expect(Kilit.ornek!.hane, 6);
      expect(d.sayfalar, hasLength(3), reason: 'Not silinmez');
    });

    testWidgets('telefonda ekran kilidi yoksa şifre sıfırlanmaz', (t) async {
      kapi.telefonKilitli = false;
      await hazirla(t, acik: true);
      await t.tap(dugme('Şifremi unuttum'));
      await t.bekle();
      expect(find.textContaining('ekran kilidi yok'), findsOneWidget);
      expect(find.text('Yeni şifre'), findsNothing);
    });

    testWidgets('telefon onayından vazgeçilirse kilit durur', (t) async {
      kapi.telefonOnayi = false;
      await hazirla(t, acik: true);
      await t.tap(dugme('Şifremi unuttum'));
      await t.bekle();
      expect(find.text('Şifreni gir'), findsOneWidget);
    });
  });

  group('ayarlar', () {
    Future<void> kilitAyari(WidgetTester t) async {
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      await t.tap(dugme(RegExp('^Uygulama kilidi')));
      await t.pumpAndSettle();
    }

    testWidgets('kilit kurulur, süre seçilir, kapatmak şifre ister', (t) async {
      final d = await hazirla(t, sifre: false);
      await kilitAyari(t);
      await t.tap(anahtar('Kilidi kullan'));
      await t.pumpAndSettle();
      await t.sifre('5555');
      await t.sifre('5555');
      expect(Kilit.ornek!.acik, isTrue);
      expect(kapi.gizli, isTrue);
      expect(d.ayar('kilit_sifre'), isNot(contains('5555x')));
      await t.tap(find.text('3 dakika sonra'));
      await t.pumpAndSettle();
      expect(Kilit.ornek!.sure, 180);
      await t.tap(anahtar('Önizlemeyi gizle'));
      await t.pumpAndSettle();
      expect(kapi.gizli, isFalse);
      await t.tap(anahtar('Kilidi kullan'));
      await t.pumpAndSettle();
      expect(t.kilitEkrani, findsOneWidget);
      await t.sifre('0000');
      expect(Kilit.ornek!.acik, isTrue);
      await t.sifre('5555');
      expect(Kilit.ornek!.acik, isFalse);
      expect(Kilit.ornek!.sifreVar, isTrue, reason: 'Sayfa kilitleri sürer');
    });

    testWidgets('telefonda ekran kilidi yoksa kurarken uyarır', (t) async {
      kapi.telefonKilitli = false;
      await hazirla(t, sifre: false);
      await kilitAyari(t);
      await t.tap(anahtar('Kilidi kullan'));
      await t.pumpAndSettle();
      expect(find.text('Telefonunda ekran kilidi yok'), findsOneWidget);
      await t.tap(find.text('Vazgeç'));
      await t.pumpAndSettle();
      expect(Kilit.ornek!.sifreVar, isFalse);
    });

    testWidgets('şifre değiştirmek eskisini ister', (t) async {
      await hazirla(t);
      await kilitAyari(t);
      await t.tap(dugme('Şifreyi değiştir'));
      await t.pumpAndSettle();
      await t.sifre('1234');
      await t.sifre('7777');
      await t.sifre('7777');
      expect(await Kilit.ornek!.dene('7777'), Deneme.dogru);
    });
  });

  group('sayfa ve klasör kilidi', () {
    Future<void> kitaplik(WidgetTester t) async {
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
    }

    testWidgets('basılı tutup kilitle: şifre yoksa önce konur', (t) async {
      final d = await hazirla(t, sifre: false);
      await kitaplik(t);
      await t.longPress(find.text('Günlük'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Kilitle'));
      await t.pumpAndSettle();
      await t.sifre('1234');
      await t.sifre('1234');
      expect(d.sayfa(kimlik(d, 'Günlük'))!.kilitli, isTrue);
      expect(find.byType(KilitIsareti), findsOneWidget);
      await t.tap(find.text('Günlük'));
      await t.pumpAndSettle();
      expect(t.kilitEkrani, findsOneWidget);
      expect(find.byType(NotSayfasi), findsNothing);
      await t.geriTusu();
      expect(find.byType(NotSayfasi), findsNothing);
      // Her açılışta yeniden sorulur.
      for (var i = 0; i < 2; i++) {
        await t.tap(find.text('Günlük'));
        await t.pumpAndSettle();
        await t.sifre('1234');
        expect(find.byType(NotSayfasi), findsOneWidget);
        expect(kapi.gizli, isTrue);
        await t.geriTusu();
        await t.bekle();
        expect(kapi.gizli, isFalse);
      }
    });

    testWidgets('içeriği arama, Kaldığın yer ve önizlemede görünmez', (
      t,
    ) async {
      final d = await hazirla(
        t,
        once: (d) => d.kilitle(Secim(sayfalar: {kimlik(d, 'Günlük')}), true),
      );
      expect(d.kaldiginYer.map((s) => s.baslik), isNot(contains('Günlük')));
      expect(d.ara('gizli').sayfalar, isEmpty);
      expect(d.ara('günlük').sayfalar, hasLength(1));
      await t.tap(dugme('Ara'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'günlük');
      await t.pumpAndSettle();
      expect(find.textContaining('cümle', findRichText: true), findsNothing);
      await t.geriTusu();
      await kitaplik(t);
      await t.runAsync(() => d.ayarYaz('gorunum', 'kutular'));
      await t.pumpAndSettle();
      expect(find.textContaining('cümle', findRichText: true), findsNothing);
    });

    testWidgets('kilitli klasör: şifreyle girilir, çıkınca kilitlenir', (
      t,
    ) async {
      final d = await hazirla(
        t,
        once: (d) =>
            d.kilitle(Secim(klasorler: {d.klasorler().single.id}), true),
      );
      expect(d.ara('dalgalar').sayfalar, isEmpty);
      expect(d.kaldiginYer.map((s) => s.baslik), isNot(contains('Dalgalar')));
      await kitaplik(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      expect(find.text('Dalgalar'), findsNothing);
      await t.sifre('1234');
      expect(find.text('Dalgalar'), findsOneWidget);
      // İçindeki sayfa için yeniden sorulmaz.
      await t.tap(find.text('Dalgalar'));
      await t.bekle();
      await t.bekle();
      expect(find.byType(NotSayfasi), findsOneWidget);
      await t.geriTusu();
      // Başka sekmeye geçince klasör kilitlenir.
      await t.tap(dugme('Takvim'));
      await t.pumpAndSettle();
      await kitaplik(t);
      expect(find.text('Dalgalar'), findsNothing);
      expect(find.text('Günlük'), findsOneWidget);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      expect(t.kilitEkrani, findsOneWidget);
    });

    testWidgets('kilitli olanı silmek, taşımak, kilidini açmak şifre ister', (
      t,
    ) async {
      final d = await hazirla(
        t,
        once: (d) => d.kilitle(Secim(sayfalar: {kimlik(d, 'Günlük')}), true),
      );
      await kitaplik(t);
      for (final is_ in ['Sil', 'Taşı', 'Kilidi kaldır']) {
        await t.longPress(find.text('Günlük'));
        await t.pumpAndSettle();
        if (is_ == 'Kilidi kaldır') {
          await t.tap(dugme('Diğer'));
          await t.pumpAndSettle();
        }
        await t.tap(find.text(is_).last);
        if (is_ == 'Sil') await t.silmeyiOnayla();
        await t.pumpAndSettle();
        expect(t.kilitEkrani, findsOneWidget, reason: is_);
        await t.geriTusu();
        expect(d.sayfa(kimlik(d, 'Günlük'))!.kilitli, isTrue);
        if (dugme(RegExp('Seçimi kapat')).evaluate().isNotEmpty) {
          await t.tap(dugme(RegExp('Seçimi kapat')));
          await t.pumpAndSettle();
        }
      }
      await t.longPress(find.text('Günlük'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sil').last);
      await t.silmeyiOnayla();
      await t.pumpAndSettle();
      await t.sifre('1234');
      expect(d.sayfalar.any((s) => s.baslik == 'Günlük'), isFalse);
    });

    testWidgets('açık kilitli sayfadayken uzun ayrılınca yine sorar', (
      t,
    ) async {
      final d = await hazirla(
        t,
        ayar: {'kilit_sure': '0'},
        once: (d) => d.kilitle(Secim(sayfalar: {kimlik(d, 'Günlük')}), true),
      );
      expect(t.kilitEkrani, findsNothing, reason: 'Uygulama kilidi kapalı');
      await kitaplik(t);
      await t.tap(find.text('Günlük'));
      await t.pumpAndSettle();
      await t.sifre('1234');
      await t.basligaYaz('Günlük 2');
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsOneWidget);
      // Şifreyi bilmeyen kilitli sayfayı kapatıp uygulamayı kullanabilir.
      await t.tap(dugme('Kilitli sayfayı kapat'));
      await t.bekle();
      await t.bekle();
      expect(t.kilitEkrani, findsNothing);
      expect(find.byType(NotSayfasi), findsNothing);
      expect(d.sayfalar.any((s) => s.baslik == 'Günlük 2'), isTrue);
      // Kilitli sayfa açık değilken ayrılıp dönünce sorulmaz.
      await t.arkaya();
      await t.one();
      expect(t.kilitEkrani, findsNothing);
    });

    test('kopya kilitli olur, kilitli klasörden çıkan kilitli kalır', () async {
      final d = await depoAc();
      final k = await d.klasorEkle('Gizli');
      final alt = await d.klasorEkle('Alt', ustId: k.id);
      final a = await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: 'a');
      final b = await d.sayfaEkle(SayfaTuru.not, baslik: 'b');
      await d.kilitle(Secim(klasorler: {k.id}, sayfalar: {b.id}), true);
      expect(d.sayfaKilitli(d.sayfa(a.id)!), isTrue);
      expect(d.klasorKilitli(alt.id), isTrue);
      final y = await d.kopyala(Secim(klasorler: {k.id}, sayfalar: {b.id}));
      expect(d.klasorBul(y.klasorler.single)!.kilitli, isTrue);
      expect(d.sayfa(y.sayfalar.single)!.kilitli, isTrue);
      await d.tasi(Secim(sayfalar: {a.id}, klasorler: {alt.id}));
      expect(d.sayfa(a.id)!.kilitli, isTrue);
      expect(d.klasorBul(alt.id)!.kilitli, isTrue);
      // Çöpten, kilitli klasörü artık olmayan sayfa da kilitli döner.
      final c = await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: 'c');
      final e = await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: 'e');
      await d.sil(Secim(sayfalar: {c.id, e.id}));
      await d.sil(Secim(klasorler: {k.id}));
      await d.geriGetir(Secim(sayfalar: {c.id}));
      expect(d.sayfa(c.id)!.klasorId, isNull);
      expect(d.sayfa(c.id)!.kilitli, isTrue);
      await d.yokEt(Secim(klasorler: {k.id}));
      expect(d.sayfa(e.id)!.kilitli, isTrue);
      await d.kapat();
    });

    testWidgets('başka alana geçince açılmış klasör kilitlenir', (t) async {
      final d = await hazirla(
        t,
        once: (d) =>
            d.kilitle(Secim(klasorler: {d.klasorler().single.id}), true),
      );
      await kitaplik(t);
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.sifre('1234');
      final ilk = d.alan.id;
      await t.runAsync(() async {
        final y = await d.alanEkle('İş');
        await d.alanSec(y.id);
        await d.alanSec(ilk);
      });
      await t.pumpAndSettle();
      expect(find.text('Dalgalar'), findsNothing);
      expect(Kabuk.anahtar.currentState!.gecerliKlasor, isNull);
    });
  });

  for (final b in [
    const Size(320, 568),
    const Size(1280, 800),
    const Size(640, 360),
  ]) {
    testWidgets('$b ve büyük yazıda kilit ekranı taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() async {
        await d.ayarYaz('kilit_sifre', await kapi.ozet('1234'));
        await d.ayarYaz('kilit_acik', '1');
      });
      await t.uygulamayiAc(d, boyut: b);
      expect(t.takeException(), isNull);
      await t.sifre('1234');
      expect(t.kilitEkrani, findsNothing);
    });
  }
}
