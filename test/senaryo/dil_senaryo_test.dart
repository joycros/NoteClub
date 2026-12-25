import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/dil/metinler/en.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

/// Hangi dilde bir sayının kaç biçimi var?
const bicimSayisi = {
  Dil.tr: 1,
  Dil.id: 1,
  Dil.ms: 1,
  Dil.vi: 1,
  Dil.pl: 3,
  Dil.ro: 3,
  Dil.cs: 3,
  Dil.ru: 3,
  Dil.zh: 1,
  Dil.ja: 1,
  Dil.ko: 1,
  Dil.th: 1,
  Dil.ar: 6,
};

List<String> yerler(String s) =>
    [for (final m in RegExp(r'\{\w+\}').allMatches(s)) m[0]!]..sort();

void telefonDili(String kod, [String? ulke]) =>
    Dil.telefonDili = () => Locale(kod, ulke);

void main() {
  setUpAll(yaziTipleriniYukle);
  tearDown(() {
    telefonDili('tr');
    Dil.simdi = Dil.tr;
  });

  var no = 0;
  String sonraki() => 'DL${'${++no}'.padLeft(2, '0')}';

  for (final d in Dil.values) {
    if (d == Dil.tr) continue;
    senaryo(
      sonraki(),
      '${d.ad} dilindeki bütün yazılar İngilizcesiyle karşılaştırılır',
      'Eksik ya da boş yazı yok; sayı ve ad yerleri tam; tekil çoğul '
          'biçimleri dilin kuralına uyar',
      () async {
        final eksik = enMetinler.keys.toSet().difference(
          d.metinler.keys.toSet(),
        );
        final fazla = d.metinler.keys.toSet().difference(
          enMetinler.keys.toSet(),
        );
        expect(eksik, isEmpty);
        expect(fazla, isEmpty);
        final n = bicimSayisi[d] ?? 2;
        for (final MapEntry(:key, :value) in d.metinler.entries) {
          expect(value.trim(), isNotEmpty, reason: key);
          final l = value.split('|');
          if (l.length > 1) {
            expect(l, hasLength(n), reason: '$key: $value');
          }
          for (final b in l) {
            // Tekilde sayı yazıyla geçebilir ("1 sayfa" yerine "bir sayfa").
            final eski = yerler(key).toSet(), yeni = yerler(b).toSet();
            expect(yeni.difference(eski), isEmpty, reason: '$key: $b');
            if (l.length == 1) expect(yeni, eski, reason: '$key: $b');
          }
          expect(value, isNot(contains('—')), reason: 'uzun çizgi: $value');
        }
      },
    );
  }

  senaryo(
    sonraki(),
    'Uygulama, dili bizde olan ve olmayan telefonlarda ilk kez açılır '
        '(Almanca, Brezilya Portekizcesi, Japonca, Arapça, Yunanca, Kürtçe)',
    'Dili olan kendi dilinde, olmayan İngilizce açılır',
    () async {
      for (final (kod, dil) in [
        ('de', Dil.de),
        ('pt', Dil.pt),
        ('id', Dil.id),
        ('vi', Dil.vi),
        ('ja', Dil.ja),
        ('ar', Dil.ar),
        ('fil', Dil.fil),
        ('el', Dil.en),
        ('ku', Dil.en),
      ]) {
        telefonDili(kod);
        expect(Dil.bul(null), dil, reason: kod);
        expect(Dil.bul(''), dil, reason: kod);
      }
    },
  );

  ekranda(
    sonraki(),
    'Telefonun dili İspanyolcayken uygulama kurulup açılır',
    'Bütün ana ekran ve hazır çalışma alanının adı İspanyolcadır; ayara '
        'dokunulmamıştır',
    (t) async {
      telefonDili('es', 'MX');
      // Uygulama, kaydı açmadan önce telefonun diline bakar.
      Dil.simdi = Dil.telefonunki();
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      expect(Dil.simdi, Dil.es);
      expect(d.ayar('dil'), isNull);
      expect(d.alan.ad, Dil.es.metinler['Kişisel@alan']);
      expect(find.text('Kişisel'), findsNothing);
      expect(dugme(Dil.es.metinler['Kitaplık']!), findsOneWidget);
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    sonraki(),
    'Ayarlar’dan Dil açılır, Almanca seçilir, sonra uygulama kapanıp açılır, '
        'telefonun dili Fransızca yapılır',
    'Ekran yerinde Almanca olur; elle seçilen dil sonra da Almanca kalır',
    (t) async {
      final k = geciciKlasor();
      var d = (await t.runAsync(() => depoAc(k)))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      await t.tap(dugme(RegExp('^Dil, ')));
      await t.pumpAndSettle();
      expect(find.text('Türkçe'), findsNWidgets(2));
      await t.scrollUntilVisible(
        find.text('Deutsch'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Deutsch'));
      await t.bekle();
      expect(Dil.simdi, Dil.de);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text(Dil.de.metinler['Ayarlar']!), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
      telefonDili('fr');
      Dil.simdi = Dil.tr;
      d = (await t.runAsync(() => depoAc(k)))!;
      await t.uygulamayiAc(d);
      expect(Dil.simdi, Dil.de);
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    sonraki(),
    'Dil ayarı "Telefonun dili" iken uygulama açık dururken telefonun dili '
        'İtalyancaya çevrilir',
    'Açık ekran kapanmadan İtalyancaya döner',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      expect(dugme('Kitaplık'), findsOneWidget);
      telefonDili('it');
      t.platformDispatcher.localesTestValue = const [Locale('it')];
      addTearDown(t.platformDispatcher.clearLocalesTestValue);
      await t.pumpAndSettle();
      expect(Dil.simdi, Dil.it);
      expect(dugme(Dil.it.metinler['Kitaplık']!), findsOneWidget);
      expect(dugme('Kitaplık'), findsNothing);
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    sonraki(),
    'Bir not yazılırken dil değişir, yazmaya devam edilir',
    'Yazılan durur, imleç yerinde kalır, ipuçları yeni dildedir',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
      await t.imlec([0]);
      await t.editor.insertTextAtCurrentSelection('Yarım kalan söz');
      await t.pump();
      await t.runAsync(() => d.ayarYaz('dil', 'pl'));
      await t.pumpAndSettle();
      expect(
        t.editor.document.root.children.first.delta!.toPlainText(),
        'Yarım kalan söz',
      );
      expect(find.text(Dil.pl.metinler['Başlık@not']!), findsWidgets);
      expect(t.editor.selection, isNotNull);
      await t.binding.handlePopRoute();
      await t.binding.handlePopRoute();
      await t.bekle(200);
      expect(d.sayfalar.single.ozet, 'Yarım kalan söz');
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    sonraki(),
    'Uygulama Almanca telefonda kurulur, hazır çalışma alanının adı '
        'değiştirilir, sonra dil Fransızca yapılır',
    'Alan Almanca adla gelir; adlar kullanıcının sayılır, dil değişince '
        'değişmez',
    () async {
      Dil.simdi = Dil.de;
      final d = await depoAc();
      expect(d.alan.ad, Dil.de.metinler['Kişisel@alan']);
      Dil.simdi = Dil.fr;
      expect(d.alan.ad, Dil.de.metinler['Kişisel@alan']);
      await d.alanDuzenle(d.alan.id, ad: 'Evim', simge: null, renk: null);
      expect(d.alan.ad, 'Evim');
      await d.kapat();
    },
  );

  senaryo(
    sonraki(),
    'Her dilde bugünün tarihi, ay başlığı ve haftanın günleri yazılır',
    'Yedi gün de farklı ve o dilde; tarihte gün ve yıl okunur, Türkçe ad '
        'kalmaz',
    () async {
      const trAylar = ['Ocak', 'Aralık', 'Pazartesi', 'Çarşamba'];
      for (final d in Dil.values) {
        Dil.simdi = d;
        expect(gunler.toSet(), hasLength(7), reason: d.name);
        expect(kisaGunler.toSet(), hasLength(7), reason: d.name);
        for (final g in kisaGunler) {
          // Arapçada kısa ad da tam addır; şeride sığması gezide denenir.
          expect(g.length, lessThanOrEqualTo(8), reason: '${d.name} $g');
        }
        final t = gunAyYazisi(DateTime(2026, 12, 24), yil: true);
        expect(t, allOf(contains('24'), contains('2026')), reason: d.name);
        expect(ayYili(DateTime(2026, 12)), contains('2026'), reason: d.name);
        if (d != Dil.tr) {
          final hepsi = [...gunler, t, ayYili(DateTime(2026))].join(' ');
          for (final a in trAylar) {
            expect(hepsi, isNot(contains(a)), reason: d.name);
          }
        }
      }
    },
  );

  senaryo(
    sonraki(),
    'Sayılı yazılar 0, 1, 2, 5, 12, 22 ve 105 için her dilde yazılır',
    'Her sayıda o dilin doğru biçimi seçilir, içinde | ya da {0} kalmaz',
    () async {
      const anahtar = '{0} sayfa';
      for (final d in Dil.values) {
        Dil.simdi = d;
        for (final n in [0, 1, 2, 5, 12, 22, 105]) {
          final s = anahtar.trp([n]);
          expect(s, isNot(contains('|')), reason: '${d.name} $n');
          expect(s, isNot(contains('{')), reason: '${d.name} $n');
          // Arapçada sıfır, bir ve iki sayı yazılmadan söylenir.
          if (d != Dil.ar || n > 2) {
            expect(s, contains('$n'), reason: '${d.name} $n: $s');
          }
        }
      }
      Dil.simdi = Dil.en;
      expect(anahtar.trp([1]), '1 page');
      expect(anahtar.trp([2]), '2 pages');
      Dil.simdi = Dil.pl;
      expect(anahtar.trp([2]), isNot(anahtar.trp([5]).replaceAll('5', '2')));
      expect(anahtar.trp([22]).replaceAll('22', '2'), anahtar.trp([2]));
      expect(anahtar.trp([12]).replaceAll('12', '5'), anahtar.trp([5]));
      Dil.simdi = Dil.ru;
      expect(anahtar.trp([1]), '1 страница');
      expect(anahtar.trp([21]), '21 страница');
      expect(anahtar.trp([3]), '3 страницы');
      expect(anahtar.trp([11]), '11 страниц');
      Dil.simdi = Dil.ar;
      expect(anahtar.trp([1]), 'صفحة واحدة');
      expect(anahtar.trp([2]), 'صفحتان');
      expect(anahtar.trp([5]), '5 صفحات');
      expect(anahtar.trp([12]), '12 صفحة');
      expect(anahtar.trp([105]), '105 صفحات');
    },
  );

  ekranda(
    sonraki(),
    'Saatli görev varken dil değişir',
    'Kurulu hatırlatma yeni dilde yeniden kurulur, iki kez çalmaz',
    (t) async {
      final b = Bildirimler.ornek = SahteBildirimler()..izin = true;
      final d = (await t.runAsync(depoAc))!;
      final yarin = DateTime.now().add(const Duration(days: 1));
      await t.runAsync(
        () => d.gorevEkle(
          ad: 'Dişçi',
          gun: DateTime(yarin.year, yarin.month, yarin.day),
          saat: 600,
          renk: VurguRenk.mavi,
          etkinlik: true,
        ),
      );
      await t.uygulamayiAc(d);
      await t.bekle();
      expect(b.planli, hasLength(1));
      await t.runAsync(() => d.ayarYaz('dil', 'nl'));
      await t.bekle(200);
      expect(b.planli, hasLength(1));
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    sonraki(),
    'Dil değişince Android tarafına bildirim yazıları gönderilir',
    'Yedi yazının hepsi yeni dilde gider',
    (t) async {
      final gelen = <Map<Object?, Object?>>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('noteclub/cihaz'),
        (c) async {
          if (c.method == 'metinler') {
            gelen.add(c.arguments as Map<Object?, Object?>);
          }
          return null;
        },
      );
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.runAsync(() => d.ayarYaz('dil', 'sv'));
      await t.pumpAndSettle();
      expect(gelen.last, hasLength(7));
      expect(gelen.first['bitir'], 'Bitir');
      expect(gelen.last['bitir'], Dil.sv.metinler['Bitir']);
      expect(
        gelen.last.values.toSet().intersection(gelen.first.values.toSet()),
        isEmpty,
      );
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    sonraki(),
    'Haftalık kâğıt Türkçe ve İngilizce çizilir',
    'Kâğıttaki gün adları seçili dilde çıkar, yani iki resim farklıdır',
    () async {
      final d = await depoAc();
      Future<List<int>> ciz(Dil x) async {
        Dil.simdi = x;
        final r = ResimBellegi(d.dosyalar);
        final i = await kagitResmi(
          const CizimSayfa(
            id: 'a',
            kagit: Kagit(desen: KagitDeseni.haftalik),
          ),
          r,
          en: 400,
        );
        final b = (await i.toByteData())!.buffer.asUint8List();
        i.dispose();
        r.dispose();
        return b;
      }

      final a = await ciz(Dil.tr), b = await ciz(Dil.en);
      expect(a, isNot(b));
      expect(await ciz(Dil.tr), a);
      await d.kapat();
    },
  );

  senaryo(
    sonraki(),
    'Daha yeni bir sürümde seçilmiş, bu sürümde olmayan bir dil kayıtta durur',
    'Telefonun dili kullanılır, seçim silinmez',
    () async {
      telefonDili('de');
      final d = await depoAc();
      await d.ayarYaz('dil', 'xx');
      expect(Dil.bul(d.ayar('dil')), Dil.de);
      expect(d.ayar('dil'), 'xx');
      await d.kapat();
    },
  );

  senaryo(
    sonraki(),
    'Başka dilde yazılmış notlar aranır: "ısı", "ISI", "Übung", "ÉTÉ"',
    'Büyük küçük harf ve işaret fark etmeden bulunur',
    () async {
      final d = await depoAc();
      for (final b in ['Isı geçişi', 'Übung zwei', 'Un été à Nice']) {
        await d.sayfaEkle(SayfaTuru.not, baslik: b);
      }
      expect(d.ara('ısı').sayfalar, hasLength(1));
      Dil.simdi = Dil.de;
      expect(d.ara('übung').sayfalar, hasLength(1));
      expect(d.ara('UBUNG').sayfalar, hasLength(1));
      Dil.simdi = Dil.fr;
      expect(d.ara('ETE').sayfalar, hasLength(1));
      await d.kapat();
    },
  );

  senaryo(
    sonraki(),
    'Dil listesindeki adlara bakılır',
    'Her dil kendi adıyla ve bir kez yazar',
    () async {
      expect({for (final d in Dil.values) d.ad}, hasLength(Dil.values.length));
      expect(Dil.values.length, greaterThanOrEqualTo(16));
      expect(File('lib/dil/metinler/en.dart').existsSync(), isTrue);
    },
  );
}
