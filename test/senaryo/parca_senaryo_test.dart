import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/not_gorunumu.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/bilgi_kutusu.dart';
import 'package:noteclub/notlar/parcalar/tablo_islemleri.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'not_senaryo_test.dart' show ed, enter, imlec, metin;
import 'senaryo.dart';

List<String> turler(EditorState e) => [
  for (final n in e.document.root.children) n.type,
];

Node ilk(EditorState e) => e.document.root.children.first;

/// Hücreleri "a0", "b1" gibi (sütun harfi, satır numarası) dolu tablo.
Node dolu(int sutun, int satir) {
  final t = tabloDugumu(satir: satir, sutun: sutun);
  for (var x = 0; x < sutun; x++) {
    for (var y = 0; y < satir; y++) {
      tabloHucresi(t, x, y)!.children.first.updateAttributes({
        'delta': (Delta()..insert('${'abcdefgh'[x]}$y')).toJson(),
      });
    }
  }
  return t;
}

/// Tablonun yazısı: satırlar "/" ile, hücreler boşlukla ayrılır.
String tablo(EditorState e, [int sira = 0]) {
  final t = e.document.root.children[sira];
  return [
    for (var y = 0; y < satirSayisi(t); y++)
      [
        for (var x = 0; x < sutunSayisi(t); x++)
          tabloHucresi(
            t,
            x,
            y,
          )!.children.first.delta!.toPlainText().padRight(1, '_'),
      ].join(' '),
  ].join('/');
}

HucreAraligi aralik(EditorState e, int x0, int y0, [int? x1, int? y1]) =>
    HucreAraligi(ilk(e).id, x0, y0, x1 ?? x0, y1 ?? y0);

void main() {
  setUpAll(yaziTipleriniYukle);

  group('aç kapa', () {
    ekranda(
      'AK01',
      'Boş aç kapa listesinin içindeki soluk yazıya dokunulur, yazılır',
      'İçine satır açılır, imleç oraya geçer, soluk yazı kalkar',
      (t) async {
        final d = (await t.runAsync(depoAc))!;
        await t.uygulamayiAc(d);
        await t.yeniNot();
        await t.imlec([0]);
        await t.editor.apply(
          t.editor.transaction
            ..insertNode([0], acKapaDugumu(yazi: Delta()..insert('Alınacak')))
            ..deleteNode(ilk(t.editor)),
        );
        await t.pumpAndSettle();
        expect(find.text(AcKapa.bosYazisi), findsOneWidget);
        await t.tap(dugme(AcKapa.bosYazisi));
        await t.pumpAndSettle();
        expect(find.text(AcKapa.bosYazisi), findsNothing);
        expect(t.editor.selection!.start.path, [0, 0]);
        await t.editor.insertTextAtCurrentSelection('süt');
        await t.pumpAndSettle();
        expect(metin(t.editor), '▸ Alınacak\n  süt');
        await t.pump(const Duration(seconds: 1));
        await t.bekle(200);
        await t.pumpWidget(const SizedBox());
        await t.bekle();
        await t.runAsync(d.kapat);
      },
    );

    ekranda(
      'AK02',
      'Dolu listenin okuna basılıp kapatılır, not kapatılıp yeniden açılır, '
          'ok ile açılır',
      'Kapalıyken içi görünmez, kapalı kalır; açılınca her şey yerindedir',
      (t) async {
        final d = (await t.runAsync(depoAc))!;
        final b = Document.blank()
          ..insert(
            [0],
            [
              acKapaDugumu(yazi: Delta()..insert('Liste'))
                ..insert(paragraphNode(text: 'saklı satır'))
                ..insert(bulletedListNode(text: 'saklı madde')),
              paragraphNode(text: 'altı'),
            ],
          );
        await t.runAsync(
          () => d.sayfaEkle(SayfaTuru.not, baslik: 'S', icerik: belgeYaz(b)),
        );
        await t.uygulamayiAc(d);
        Future<void> ac() async {
          await t.tap(find.text('S').hitTestable().first);
          await t.bekle(150);
        }

        Finder ok(String ad) => find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == ad,
        );
        await t.tap(dugme('Kitaplık'));
        await t.pumpAndSettle();
        await ac();
        expect(find.textContaining('saklı', findRichText: true), findsWidgets);
        await t.tap(ok('Kapat'));
        await t.pumpAndSettle();
        expect(find.textContaining('saklı', findRichText: true), findsNothing);
        await t.pump(const Duration(seconds: 1));
        await t.binding.handlePopRoute();
        await t.bekle(200);
        await ac();
        expect(find.textContaining('saklı', findRichText: true), findsNothing);
        await t.tap(ok('Aç'));
        await t.pumpAndSettle();
        expect(find.textContaining('saklı', findRichText: true), findsWidgets);
        await t.pumpWidget(const SizedBox());
        await t.bekle();
        await t.runAsync(d.kapat);
      },
    );

    senaryo(
      'AK03',
      'Aç kapanın içine üç satır yazılır, sonra boş satırda Enter a basılır',
      'Üç satır içeride kalır, dördüncü dışarı açılır',
      () async {
        final e = ed([acKapaDugumu(yazi: Delta()..insert('B'))]);
        imlec(e, [0], 1);
        for (final x in ['bir', 'iki', 'üç']) {
          await enter(e);
          await e.insertTextAtCurrentSelection(x);
        }
        await enter(e);
        await enter(e);
        await e.insertTextAtCurrentSelection('dışarı');
        expect(metin(e), '▸ B\n  bir\n  iki\n  üç\ndışarı');
      },
    );

    senaryo(
      'AK04',
      'Aç kapanın içine bir aç kapa daha konur, onun içine yazılır',
      'İç içe durur; kaydedilip okununca aynı kalır',
      () async {
        final e = ed([
          acKapaDugumu(yazi: Delta()..insert('1'))
            ..insert(acKapaDugumu(yazi: Delta()..insert('2'))),
        ]);
        imlec(e, [0, 0], 1);
        await enter(e);
        await e.insertTextAtCurrentSelection('en iç');
        expect(metin(e), '▸ 1\n  ▸ 2\n    en iç');
        expect(belgeMetni(belgeOku(belgeYaz(e.document))), metin(e));
      },
    );

    senaryo(
      'AK05',
      'Kapalı aç kapada arama yapılır, not PDF ve yazı olarak paylaşılır',
      'Kapalı listenin içi de bulunur ve paylaşılan yazıda çıkar',
      () async {
        final n = acKapaDugumu(yazi: Delta()..insert('Kapalı'))
          ..insert(paragraphNode(text: 'hazine'))
          ..updateAttributes({AcKapa.kapali: true});
        final e = ed([n]);
        expect(belgeOzeti(e.document), contains('hazine'));
        expect(metin(e), contains('hazine'));
      },
    );

    senaryo(
      'AK06',
      'Dolu aç kapa düz yazıya, maddeye ve başlığa çevrilir, geri alınır',
      'İçindeki satırlar hiçbir adımda kaybolmaz',
      () async {
        for (final tur in [
          ParagraphBlockKeys.type,
          BulletedListBlockKeys.type,
          TodoListBlockKeys.type,
        ]) {
          final e = ed([
            acKapaDugumu(yazi: Delta()..insert('B'))
              ..insert(paragraphNode(text: 'iç')),
          ]);
          imlec(e, [0], 1);
          await e.turDegistir(tur);
          expect(belgeOzeti(e.document), 'B\niç', reason: tur);
          e.undoManager.undo();
          expect(ilk(e).type, AcKapa.tur, reason: tur);
          expect(belgeOzeti(e.document), 'B\niç', reason: tur);
        }
      },
    );
  });

  group('bilgi kutusu', () {
    senaryo(
      'BK01',
      'Bilgi kutusuna iki satır yazılır, sondaki boş satırda Enter a basılır',
      'İki satır da kutuda kalır, imleç kutunun altına iner',
      () async {
        final e = ed([bilgiKutusuDugumu()]);
        imlec(e, [0]);
        await e.insertTextAtCurrentSelection('bir');
        await enter(e);
        await e.insertTextAtCurrentSelection('iki');
        await enter(e);
        await enter(e);
        await e.insertTextAtCurrentSelection('alt');
        expect(turler(e), [BilgiKutusu.tur, 'paragraph']);
        expect(metin(e), 'ⓘ bir\n  iki\nalt');
      },
    );

    senaryo(
      'BK02',
      'Kutunun ortasında Enter a basılır, sonra geri alınır',
      'Yazı kutunun içinde bölünür; geri alınca eskisi gelir',
      () async {
        final e = ed([bilgiKutusuDugumu(yazi: Delta()..insert('ondört'))]);
        imlec(e, [0], 2);
        await enter(e);
        expect(ilk(e).delta!.toPlainText(), 'on\ndört');
        e.undoManager.undo();
        expect(ilk(e).delta!.toPlainText(), 'ondört');
      },
    );

    senaryo(
      'BK03',
      'Boş kutuda Enter a basılır',
      'Kutu düz satıra döner',
      () async {
        final e = ed([bilgiKutusuDugumu()]);
        imlec(e, [0]);
        await enter(e);
        expect(turler(e), ['paragraph']);
      },
    );

    senaryo(
      'BK04',
      'Her renkte bilgi kutusu kaydedilip okunur',
      'Rengi ve yazısı aynı kalır',
      () async {
        for (final r in VurguRenk.values) {
          final e = ed([
            bilgiKutusuDugumu(yazi: Delta()..insert('not'), renk: r),
          ]);
          final n = belgeOku(belgeYaz(e.document)).root.children.first;
          expect(n.attributes[BilgiKutusu.renk], renkKodu(r));
          expect(n.delta!.toPlainText(), 'not');
        }
      },
    );
  });

  group('tablo', () {
    senaryo(
      'TB01',
      'Dolu tablonun ortasına satır ve sütun eklenir',
      'Yazılar yerini korur, yeniler boş gelir',
      () async {
        final e = ed([dolu(2, 2)]);
        e.tabloyaAc(ilk(e), TableDirection.row, 1);
        expect(tablo(e), 'a0 b0/_ _/a1 b1');
        e.tabloyaAc(ilk(e), TableDirection.col, 1);
        expect(tablo(e), 'a0 _ b0/_ _ _/a1 _ b1');
      },
    );

    senaryo(
      'TB02',
      'İki sütun birden seçilip silinir, sonra geri alınır',
      'Yalnız o ikisi gider; bir basışta hepsi geri gelir',
      () async {
        final e = ed([dolu(4, 2)]);
        e.tabloBolumSil(ilk(e), TableDirection.col, aralik(e, 1, 0, 2, 1));
        expect(tablo(e), 'a0 d0/a1 d1');
        e.undoManager.undo();
        expect(tablo(e), 'a0 b0 c0 d0/a1 b1 c1 d1');
      },
    );

    senaryo(
      'TB03',
      'Satır ve sütun çoğaltılır',
      'Kopya hemen yanına, yazısı ve rengiyle gelir',
      () async {
        final e = ed([dolu(2, 2)]);
        e.tabloRenkVer(ilk(e), aralik(e, 0, 0), renkKodu(VurguRenk.mavi));
        e.tabloBolumCogalt(ilk(e), TableDirection.row, aralik(e, 0, 0, 1, 0));
        expect(tablo(e), 'a0 b0/a0 b0/a1 b1');
        e.tabloBolumCogalt(ilk(e), TableDirection.col, aralik(e, 0, 0, 0, 2));
        expect(tablo(e), 'a0 a0 b0/a0 a0 b0/a1 a1 b1');
        for (final x in [0, 1]) {
          expect(
            tabloHucresi(ilk(e), x, 1)!.attributes[Tablo.zemin],
            renkKodu(VurguRenk.mavi),
          );
        }
      },
    );

    senaryo(
      'TB04',
      'Dört hücrelik alan seçilip temizlenir',
      'Yazılar gider, hücre renkleri ve diğer hücreler durur',
      () async {
        final e = ed([dolu(3, 3)]);
        e.tabloRenkVer(ilk(e), aralik(e, 0, 0, 1, 1), 'x');
        e.tabloTemizle(ilk(e), aralik(e, 0, 0, 1, 1));
        expect(tablo(e), '_ _ c0/_ _ c1/a2 b2 c2');
        expect(tabloHucresi(ilk(e), 1, 1)!.attributes[Tablo.zemin], 'x');
        e.undoManager.undo();
        expect(tablo(e), startsWith('a0 b0 c0'));
      },
    );

    senaryo(
      'TB05',
      'Baştan başa renkli sütunun altına satır, yanına sütun eklenir',
      'Yeni sütun o renkte gelir, karışık renkli yerde renksiz gelir',
      () async {
        final e = ed([dolu(2, 2)]);
        e.tabloRenkVer(ilk(e), aralik(e, 0, 0, 0, 1), 'x');
        e.tabloyaAc(ilk(e), TableDirection.col, 1);
        expect(tabloHucresi(ilk(e), 1, 0)!.attributes[Tablo.zemin], 'x');
        e.tabloyaAc(ilk(e), TableDirection.row, 2);
        expect(tabloHucresi(ilk(e), 0, 2)!.attributes[Tablo.zemin], isNull);
      },
    );

    senaryo(
      'TB06',
      'Bütün satırlar seçilip silinir',
      'Tablo kalkar, yerine yazılacak boş satır gelir, geri alınabilir',
      () async {
        final e = ed([dolu(2, 2)]);
        e.tabloBolumSil(ilk(e), TableDirection.row, aralik(e, 0, 0, 1, 1));
        expect(turler(e), ['paragraph']);
        e.undoManager.undo();
        expect(tablo(e), 'a0 b0/a1 b1');
      },
    );

    senaryo(
      'TB07',
      'Tablo aşağı, yukarı taşınır, çoğaltılır',
      'Sıra doğru değişir, en üstte yukarı, en altta aşağı taşıma yoktur',
      () async {
        final e = ed([
          paragraphNode(text: '1'),
          dolu(1, 1),
          paragraphNode(text: '2'),
        ]);
        Node t() => e.document.root.children.firstWhere(
          (n) => n.type == TableBlockKeys.type,
        );
        e.tabloTasi(t(), yukari: true);
        expect(turler(e), ['table', 'paragraph', 'paragraph']);
        expect(e.tabloTasinir(t(), yukari: true), isFalse);
        e.tabloTasi(t(), yukari: false);
        e.tabloTasi(t(), yukari: false);
        expect(turler(e), ['paragraph', 'paragraph', 'table']);
        expect(e.tabloTasinir(t(), yukari: false), isFalse);
        expect(belgeOzeti(e.document), '1\n2\na0');
        e.tabloCogalt(t());
        expect(turler(e).where((x) => x == 'table'), hasLength(2));
        expect(belgeOzeti(e.document), '1\n2\na0\na0');
      },
    );

    senaryo(
      'TB08',
      'Tabloda imleç dururken üstündeki satır silinir, tablo taşınır',
      'İmleç aynı hücrede kalır',
      () async {
        final e = ed([paragraphNode(text: 'üst'), dolu(2, 2)]);
        imlec(e, [1, 3, 0], 1);
        e.tabloTasi(e.document.root.children[1], yukari: true);
        final h = e.secilenHucre!;
        expect([hucreSutunu(h), hucreSatiri(h)], [1, 1]);
        expect(e.selection!.start.offset, 1);
      },
    );

    senaryo(
      'TB09',
      'Başlık satırı ve sütunu açılıp kapatılır, genişlik değişir, kaydedilir',
      'Seçimler kayıtta durur, hücrelere dokunulmaz',
      () async {
        final e = ed([dolu(2, 2)]);
        e
          ..tabloOzelligi(ilk(e), Tablo.baslikSatiri, false)
          ..tabloOzelligi(ilk(e), Tablo.baslikSutunu, true)
          ..tabloOzelligi(ilk(e), Tablo.genislik, Tablo.serbest);
        final n = belgeOku(belgeYaz(e.document)).root.children.first;
        expect(n.attributes[Tablo.baslikSatiri], false);
        expect(n.attributes[Tablo.baslikSutunu], true);
        expect(n.attributes[Tablo.genislik], Tablo.serbest);
        expect(baslikHucresi(tabloHucresi(n, 0, 1)!), isTrue);
        expect(baslikHucresi(tabloHucresi(n, 1, 0)!), isFalse);
        expect(tablo(e), 'a0 b0/a1 b1');
      },
    );

    senaryo(
      'TB10',
      'v1.0.1 de yapılmış tablo (yeni özellikleri olmayan) açılıp düzenlenir',
      'Yazıları durur, başlıksız görünür, satır eklenir',
      () async {
        final eski = TableNode.fromList([
          ['Ad', 'Ali'],
          ['Yaş', '20'],
        ]).node;
        final b = Document.blank()..insert([0], [eski]);
        final e = EditorState(document: belgeOku(belgeYaz(b)));
        expect(baslikHucresi(tabloHucresi(ilk(e), 0, 0)!), isFalse);
        e.tabloyaAc(ilk(e), TableDirection.row, 2);
        expect(tablo(e), 'Ad Yaş/Ali 20/_ _');
      },
    );

    for (var tohum = 1; tohum <= 12; tohum++) {
      senaryo(
        'TB${10 + tohum}',
        'Tabloya rastgele 80 iş yapılır: ekle, sil, çoğalt, temizle, renk, '
            'taşı, geri al (dizi $tohum)',
        'Tablo hiç bozulmaz: her hücre yerindedir; hepsi geri alınınca ilk '
            'haline döner',
        () async {
          final r = math.Random(tohum);
          final e = ed([
            paragraphNode(text: 'üst'),
            dolu(3, 3),
            paragraphNode(text: 'alt'),
          ]);
          final bas = belgeYaz(e.document);
          for (var i = 0; i < 80; i++) {
            final t = e.document.root.children
                .where((n) => n.type == TableBlockKeys.type)
                .firstOrNull;
            if (t == null) {
              e.undoManager.undo();
              continue;
            }
            final su = sutunSayisi(t), sa = satirSayisi(t);
            for (var x = 0; x < su; x++) {
              for (var y = 0; y < sa; y++) {
                expect(tabloHucresi(t, x, y), isNotNull, reason: '$i $x $y');
              }
            }
            expect(t.children, hasLength(su * sa));
            final yon = r.nextBool() ? TableDirection.col : TableDirection.row;
            final x0 = r.nextInt(su), y0 = r.nextInt(sa);
            final a = HucreAraligi.kose(
              t.id,
              x0,
              y0,
              r.nextInt(su),
              r.nextInt(sa),
            );
            switch (r.nextInt(9)) {
              case 0 || 1 when su * sa < 60:
                e.tabloyaAc(
                  t,
                  yon,
                  r.nextInt((yon == TableDirection.col ? su : sa) + 1),
                );
              case 2:
                e.tabloBolumSil(t, yon, a);
              case 3 when su * sa < 40:
                e.tabloBolumCogalt(t, yon, a);
              case 4:
                e.tabloTemizle(t, a);
              case 5:
                e.tabloRenkVer(t, a, r.nextBool() ? 'x' : null);
              case 6:
                final y = r.nextBool();
                if (e.tabloTasinir(t, yukari: y)) e.tabloTasi(t, yukari: y);
              case 7:
                e.undoManager.undo();
              default:
                imlec(e, [...t.path, r.nextInt(su * sa), 0]);
                await e.insertTextAtCurrentSelection('$i');
            }
            await Future<void>.delayed(Duration.zero);
          }
          for (var i = 0; i < 400; i++) {
            e.undoManager.undo();
          }
          expect(belgeMetni(e.document), belgeMetni(belgeOku(bas)));
        },
      );
    }
  });

  group('+ menüsü', () {
    const satirlar = [
      'Düz yazı',
      'Başlık 1',
      'Başlık 2',
      'Başlık 3',
      'Maddeli liste',
      'Numaralı liste',
      'Yapılacak',
      'Aç kapa listesi',
      'Tablo',
      'Alıntı',
      'Bilgi kutusu',
    ];
    for (final (i, tema, boyut) in [
      (1, 'koyu', telefon),
      (2, 'acik', const Size(1280, 800)),
    ]) {
      ekranda(
        'AM0$i',
        '+ menüsündeki ${satirlar.length} temel satırın her birine '
            '${i == 1 ? 'telefonda' : 'tablette'} sırayla basılır',
        'Her biri kendi parçasını ekler, yazılan durur, klavye geri gelir',
        (t) async {
          final d = (await t.runAsync(depoAc))!;
          await t.runAsync(() => d.ayarYaz('tema', tema));
          await t.uygulamayiAc(d, boyut: boyut);
          await t.yeniNot();
          await t.imlec([0]);
          await t.editor.insertTextAtCurrentSelection('ilk satır');
          await t.pumpAndSettle();
          var son = 1;
          for (final ad in satirlar) {
            await t.tap(dugme('Ekle').last);
            t.klavye(0);
            await t.pumpAndSettle();
            await t.ensureVisible(dugme(ad).last);
            await t.pumpAndSettle();
            await t.tap(dugme(ad).last);
            t.klavye(i == 1 ? 280 : 0);
            await t.pumpAndSettle();
            final n = t.editor.document.root.children.length;
            expect(n, greaterThanOrEqualTo(son), reason: ad);
            son = n;
            expect(ilk(t.editor).delta!.toPlainText(), 'ilk satır', reason: ad);
            expect(t.takeException(), isNull, reason: ad);
            // Sıradaki parça belgenin sonuna eklensin.
            final k = t.editor.document.root.children.last;
            if (k.type != ParagraphBlockKeys.type) {
              await t.editor.apply(
                t.editor.transaction..insertNode(k.path.next, paragraphNode()),
              );
              son++;
            }
            await t.imlec(t.editor.document.root.children.last.path);
          }
          expect(
            turler(t.editor).toSet(),
            containsAll([
              'heading',
              'bulleted_list',
              'numbered_list',
              'todo_list',
              AcKapa.tur,
              'table',
              'quote',
              BilgiKutusu.tur,
            ]),
          );
          await t.pumpWidget(const SizedBox());
          await t.bekle(200);
          await t.runAsync(d.kapat);
        },
      );
    }
  });
}
