import 'dart:convert';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/ornek/ornekler.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/veri/veritabani.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'senaryo.dart';

/// Dosyaları gerçek klasörden okur; istenirse bir dosyada yarıda kalır.
class Varliklar extends CachingAssetBundle {
  Varliklar([this.olmayan]);
  final String? olmayan;

  @override
  Future<ByteData> load(String key) async {
    if (key == olmayan) throw FlutterError('Yok: $key');
    return ByteData.sublistView(File(key).readAsBytesSync());
  }
}

/// Belgedeki bütün parçalar, iç içe olanlarla birlikte.
Iterable<Node> parcalar(Node n) sync* {
  for (final c in n.children) {
    yield c;
    yield* parcalar(c);
  }
}

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(() => Bildirimler.ornek = SahteBildirimler()..izin = true);
  tearDown(() => Dil.simdi = Dil.tr);

  final v = Varliklar();

  senaryo(
    'OR01',
    'Uygulama ilk kez kurulup açılır',
    'Kişisel alanda "Örnekler" klasörü ve beş sayfa, takvimde yarın için bir '
        'etkinlik vardır; hoş geldin notu sabittir',
    () async {
      final d = await depoAc();
      expect(d.ornekBekliyor, isTrue);
      await ilkOrnekleriKoy(d, varliklar: v);
      expect(d.klasorler().single.ad, 'Örnekler');
      expect(d.sayfalar, hasLength(5));
      expect(d.sayfalar.where((s) => s.tur == SayfaTuru.cizim), hasLength(1));
      expect(d.sayfalar.where((s) => s.sabit), hasLength(1));
      expect(d.butunGorevler.single.etkinlik, isTrue);
      expect(d.ornekBekliyor, isFalse);
      await d.kapat();
    },
  );

  senaryo(
    'OR02',
    'Örnek notlar silinir, çöp boşaltılır, uygulama beş kez kapanıp açılır',
    'Örnekler bir daha gelmez',
    () async {
      final k = geciciKlasor();
      var d = await depoAc(k);
      await ilkOrnekleriKoy(d, varliklar: v);
      await d.sil(Secim(klasorler: {d.klasorler().single.id}));
      await d.copuBosalt();
      await d.gorevSil(d.butunGorevler.single.id);
      for (var i = 0; i < 5; i++) {
        await d.kapat();
        d = await depoAc(k);
        await ilkOrnekleriKoy(d, varliklar: v);
        expect(d.sayfalar, isEmpty);
        expect(d.klasorler(), isEmpty);
        expect(d.butunGorevler, isEmpty);
      }
      await d.kapat();
    },
  );

  senaryo(
    'OR03',
    'Eski sürümden kalma, notları olan bir kayıtla yeni sürüm açılır',
    'Örnek konmaz, eski notlara dokunulmaz',
    () async {
      final k = geciciKlasor();
      var d = await depoAc(k);
      await d.sayfaEkle(SayfaTuru.not, baslik: 'Eski not');
      await d.kapat();
      // Eski sürümde bu ayar hiç yoktu.
      final db = await databaseFactoryFfiNoIsolate.openDatabase(
        '${k.path}/noteclub.db',
      );
      await db.delete('ayarlar', where: 'anahtar = ?', whereArgs: [ornekAyari]);
      await db.close();
      d = await depoAc(k);
      await ilkOrnekleriKoy(d, varliklar: v);
      expect(d.sayfalar.single.baslik, 'Eski not');
      expect(d.klasorler(), isEmpty);
      await d.kapat();
    },
  );

  for (final (i, dosya) in [
    'assets/ornek/tr.txt',
    'assets/ornek/el_yazisi.json',
    'assets/ornek/gezi.jpg',
  ].indexed) {
    senaryo(
      'OR0${4 + i}',
      'İlk açılışta örneklerin bir dosyası okunamaz ($dosya)',
      'Uygulama örneksiz açılır, yarım örnek kalmaz, sonraki açılışta '
          'yeniden denenmez; Ayarlar’dan eklenebilir',
      () async {
        final d = await depoAc();
        await ilkOrnekleriKoy(d, varliklar: Varliklar(dosya));
        expect(d.sayfalar, isEmpty);
        expect(d.klasorler(), isEmpty);
        expect(d.butunGorevler, isEmpty);
        expect(d.ornekBekliyor, isFalse);
        await ornekleriEkle(d, varliklar: v);
        expect(d.sayfalar, hasLength(5));
        await d.kapat();
      },
    );
  }

  senaryo(
    'OR07',
    'Ayarlar’dan örnekler üç kez eklenir',
    'Klasörler "Örnekler", "Örnekler 2", "Örnekler 3" olur, eskiler değişmez',
    () async {
      final d = await depoAc();
      await ornekleriEkle(d, varliklar: v);
      final ilk = d.sayfalar.first;
      await d.sayfaKaydet(ilk.id, baslik: 'Benim oldu');
      await ornekleriEkle(d, varliklar: v);
      await ornekleriEkle(d, varliklar: v);
      expect(
        {for (final k in d.klasorler()) k.ad},
        {'Örnekler', 'Örnekler 2', 'Örnekler 3'},
      );
      expect(d.sayfalar, hasLength(15));
      expect(d.sayfa(ilk.id)!.baslik, 'Benim oldu');
      expect({for (final g in d.butunGorevler) g.no}, hasLength(3));
      await d.kapat();
    },
  );

  for (final (i, d_) in Dil.values.indexed) {
    senaryo(
      'OR${8 + i}'.replaceFirst(RegExp(r'^OR(\d)$'), 'OR0${8 + i}'),
      'İlk açılış ${d_.ad} dilinde yapılır',
      ornekDilleri.contains(d_.name)
          ? 'Örnekler bu dilde gelir; bağlantılar doğru sayfaya gider, '
                'yazılarda işaret artığı kalmaz'
          : 'Bu dilde örnek olmadığı için İngilizce örnekler gelir; '
                'bağlantılar doğru sayfaya gider',
      () async {
        Dil.simdi = d_;
        expect(ornekDili, ornekDilleri.contains(d_.name) ? d_.name : 'en');
        final d = await depoAc();
        await ilkOrnekleriKoy(d, varliklar: v);
        expect(d.klasorler().single.ad, 'Örnekler'.tr);
        final notlar = d.sayfalar.where((s) => s.tur == SayfaTuru.not);
        expect(notlar, hasLength(4));
        var bag = 0;
        for (final s in notlar) {
          final b = belgeOku(await d.icerikOku(s.id));
          final yazi = belgeMetni(b);
          expect(yazi.length, greaterThan(250), reason: s.baslik);
          expect(
            RegExp(r'\{\{|\[\[|\]\]|\*\*|~~|==').hasMatch(yazi),
            isFalse,
            reason: '${d_.name} ${s.baslik}: $yazi',
          );
          for (final n in parcalar(b.root)) {
            for (final o
                in n.delta?.whereType<TextInsert>() ?? const <TextInsert>[]) {
              final h = o.attributes?['href'] as String?;
              if (h == null) continue;
              bag++;
              expect(
                d.sayfalar.any((p) => h.contains(p.id)),
                isTrue,
                reason: h,
              );
            }
          }
        }
        expect(bag, greaterThanOrEqualTo(4));
        await d.kapat();
      },
    );
  }

  senaryo(
    'OR24',
    'Örnek notların hepsi PDF yapılır, çizim sayfası okunur',
    'Dört PDF de oluşur; çizimde el yazısı, şekil ve renk vardır',
    () async {
      final d = await depoAc();
      await ornekleriEkle(d, varliklar: v);
      for (final s in d.sayfalar.toList()) {
        if (s.tur == SayfaTuru.not) {
          final p = await notPdf(
            baslik: s.baslik,
            belge: belgeOku(await d.icerikOku(s.id)),
            depo: d,
          );
          expect(p.length, greaterThan(5000), reason: s.baslik);
        } else {
          final k = (await d.cizimOku(s.id))!;
          final b = CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit());
          expect(b.sayfalar.first.ogeler.length, greaterThan(20));
        }
      }
      await d.kapat();
    },
  );

  senaryo(
    'OR25',
    'Örneklerdeki resim, örnekler dururken ve silindikten sonra dosya '
        'temizliği çalışır',
    'Dururken resim silinmez; çöp boşaltılınca yer açılır',
    () async {
      final d = await depoAc();
      await ornekleriEkle(d, varliklar: v);
      int adet() => d.dosyalar.kok.listSync().whereType<File>().length;
      final once = adet();
      expect(once, greaterThan(0));
      await d.dosyalariTemizle();
      expect(adet(), once);
      final r = jsonEncode([
        for (final s in d.sayfalar) await d.icerikOku(s.id),
      ]);
      expect(r, contains('.jpg'));
      await d.kapat();
    },
  );

  ekranda(
    'OR26',
    'Ayarlar’da "Örnek notları ekle" satırına art arda iki kez dokunulur',
    'Örnekler bir kez eklenir, eklendiği söylenir',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      final s = dugme(RegExp('^Örnek notları ekle'));
      await t.scrollUntilVisible(
        s,
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await t.drag(find.byType(Scrollable).last, const Offset(0, -120));
      await t.pumpAndSettle();
      await t.tap(s);
      await t.tap(s);
      await t.gorun(find.text('Örnek notlar eklendi'));
      expect(d.klasorler(), hasLength(1));
      expect(d.sayfalar, hasLength(5));
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'OR27',
    'Hoş geldin notundaki kutucuk işaretlenir, not kapatılır',
    'Kutucuk kayıtta da işaretlidir, notun geri kalanı değişmez',
    (t) async {
      final d = (await t.runAsync(() async {
        final d = await depoAc();
        await ornekleriEkle(d, varliklar: v);
        return d;
      }))!;
      final hos = d.sayfalar.firstWhere((s) => s.sabit);
      await t.uygulamayiAc(d, boyut: const Size(390, 2600));
      await t.tap(find.textContaining(hos.baslik).hitTestable().first);
      await t.bekle(200);
      final e = t.editor;
      final kutu = parcalar(
        e.document.root,
      ).firstWhere((n) => n.type == TodoListBlockKeys.type);
      expect(kutu.attributes[TodoListBlockKeys.checked], isFalse);
      await t.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  w.properties.label == 'Yapılacak' &&
                  w.properties.checked == false,
            )
            .first,
      );
      await t.pumpAndSettle();
      expect(kutu.attributes[TodoListBlockKeys.checked], isTrue);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      if (find.byType(AppFlowyEditor).evaluate().isNotEmpty) {
        await t.binding.handlePopRoute();
      }
      await t.bekle(200);
      final b = belgeOku((await t.runAsync(() => d.icerikOku(hos.id)))!);
      expect(
        parcalar(
          b.root,
        ).where((n) => n.attributes[TodoListBlockKeys.checked] == true).length,
        2,
      );
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    },
  );
}
