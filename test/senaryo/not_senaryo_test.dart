import 'dart:convert';
import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/geri_alma.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/formul_parcasi.dart';
import 'package:noteclub/notlar/parcalar/tablo_parcasi.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'senaryo.dart';

EditorState ed(List<Node> l) =>
    EditorState(document: Document.blank()..insert([0], l))..yinelemeyiKoru();

void imlec(EditorState e, Path p, [int yer = 0]) =>
    e.selection = Selection.collapsed(Position(path: p, offset: yer));

/// Uygulamadaki sırayla: ilk uyan kural çalışır, yoksa düz yeni satır açılır.
Future<void> enter(EditorState e) async {
  for (final k in [notYeniSatir, ...standardCharacterShortcutEvents]) {
    if (k.character == '\n' && await k.execute(e)) return;
  }
  await e.insertNewLine();
}

String metin(EditorState e) => belgeMetni(e.document);

void main() {
  setUpAll(yaziTipleriniYukle);

  group('yazma', () {
    senaryo(
      'N01',
      'Yapılacaklar listesinde satır yazılıp Enter a basılır, 3 kez',
      'Her yeni satır işaretsiz kutucukla başlar',
      () async {
        final e = ed([paragraphNode()]);
        imlec(e, [0]);
        await e.yapilacakYap();
        for (final x in ['süt', 'ekmek', 'yumurta']) {
          await e.insertTextAtCurrentSelection(x);
          await enter(e);
        }
        expect(metin(e), '☐ süt\n☐ ekmek\n☐ yumurta\n☐');
      },
    );

    senaryo(
      'N02',
      'Boş yapılacak satırında bir kez daha Enter a basılır',
      'Kutucuk kalkar, düz yazıya geçilir',
      () async {
        final e = ed([todoListNode(checked: false, text: 'süt')]);
        imlec(e, [0], 3);
        await enter(e);
        await enter(e);
        expect(e.document.root.children.last.type, 'paragraph');
      },
    );

    senaryo(
      'N03',
      'Numaralı listenin ortasına satır eklenir, sonra biri silinir',
      'Numaralar 1 den başlayıp atlamadan gider',
      () async {
        final e = ed([
          for (final x in ['a', 'b', 'c'])
            numberedListNode(delta: Delta()..insert(x)),
        ]);
        imlec(e, [0], 1);
        await enter(e);
        await e.insertTextAtCurrentSelection('yeni');
        expect(metin(e), '1. a\n2. yeni\n3. b\n4. c');
        await e.apply(e.transaction..deleteNodesAtPath([2]));
        expect(metin(e), '1. a\n2. yeni\n3. c');
      },
    );

    senaryo(
      'N04',
      'Başlığın ortasında Enter a basılır',
      'Yazı ikiye bölünür, hiçbir harf kaybolmaz',
      () async {
        final e = ed([headingNode(level: 1, text: 'Işık hızı')]);
        imlec(e, [0], 5);
        await enter(e);
        expect(belgeOzeti(e.document).replaceAll('\n', ' '), 'Işık hızı');
        expect(e.document.root.children, hasLength(2));
      },
    );

    senaryo(
      'N05',
      'Bir kelime kalın, vurgulu ve renkli yapılıp yazı düz yazıdan maddeye '
          'çevrilir',
      'Biçimler kelimenin üstünde kalır',
      () async {
        final e = ed([paragraphNode(text: 'bir iki üç')]);
        e.selection = Selection.single(path: [0], startOffset: 4, endOffset: 7);
        await e.toggleAttribute(AppFlowyRichTextKeys.bold);
        await e.renkVer(AppFlowyRichTextKeys.textColor, VurguRenk.mavi);
        await e.renkVer(AppFlowyRichTextKeys.backgroundColor, VurguRenk.limon);
        await e.turDegistir(BulletedListBlockKeys.type);
        final d = belgeOku(belgeYaz(e.document));
        final n = d.root.children.first;
        expect(n.type, BulletedListBlockKeys.type);
        final p = n.delta!.whereType<TextInsert>().firstWhere(
          (x) => x.text == 'iki',
        );
        expect(p.attributes!.keys.toSet(), {
          'bold',
          AppFlowyRichTextKeys.textColor,
          AppFlowyRichTextKeys.backgroundColor,
        });
      },
    );

    senaryo(
      'N06',
      'Yazının tamamı seçilip silinir, geri alınır',
      'Bütün satırlar biçimleriyle döner',
      () async {
        final e = ed([
          headingNode(level: 2, text: 'Baş'),
          paragraphNode(text: 'düz'),
          todoListNode(checked: true, text: 'bitti'),
        ]);
        final once = belgeYaz(e.document);
        await e.deleteSelection(
          Selection(
            start: Position(path: [0]),
            end: Position(path: [2], offset: 5),
          ),
        );
        expect(belgeOzeti(e.document), isEmpty);
        e.undoManager.undo();
        expect(belgeYaz(e.document), once);
      },
    );

    senaryo(
      'N07',
      'Aç kapa başlığının içine 3 satır yazılıp kapatılır, not paylaşılır',
      'Kapalı olsa da içindekiler yazıda çıkar',
      () async {
        final e = ed([acKapaDugumu(yazi: Delta()..insert('Konu'))]);
        imlec(e, [0], 4);
        await enter(e);
        for (final x in ['a', 'b', 'c']) {
          await e.insertTextAtCurrentSelection(x);
          await e.insertNewLine();
        }
        final n = e.document.root.children.first;
        await e.apply(e.transaction..updateNode(n, {AcKapa.kapali: true}));
        expect(metin(e), contains('▸ Konu\n  a\n  b\n  c'));
      },
    );

    senaryo(
      'N08',
      '20 satır 8 sütun tablo doldurulur, ortadaki satır ve sütun silinir',
      'Kalan hücreler yerinde, sıra bozulmaz',
      () async {
        final e = ed([
          TableNode.fromList([
            for (var x = 0; x < 8; x++) [for (var y = 0; y < 20; y++) '$x.$y'],
          ]).node,
        ]);
        imlec(e, [0, 3 * 20 + 7, 0]);
        e
          ..tabloSil(TableDirection.row)
          ..tabloSil(TableDirection.col);
        expect(metin(e).split('\n'), [
          for (var y = 0; y < 20; y++)
            if (y != 7)
              [
                for (var x = 0; x < 8; x++)
                  if (x != 3) '$x.$y',
              ].join('\t'),
        ]);
      },
    );

    senaryo(
      'N09',
      'Belge yazısı 300 ayrı yerinden yarım kesilip açılır',
      'Her seferinde açılır, okunan harfler gösterilir',
      () async {
        final y = belgeYaz(
          ed([
            headingNode(level: 1, text: 'Işık'),
            tabloDugumu(),
            formulDugumu('E = mc^2'),
          ]).document,
        );
        for (var i = 1; i < 300; i++) {
          final d = belgeOku(y.substring(0, y.length * i ~/ 300));
          expect(d.root.children, isNotEmpty);
        }
      },
    );

    senaryo(
      'N10',
      'Kayıttaki belgede tanınmayan bir parça türü bulunur',
      'Not yine açılır, tanınan yazılar durur',
      () async {
        final j = jsonDecode(belgeYaz(ed([paragraphNode(text: 'a')]).document));
        ((j as Map)['document']['children'] as List).add({
          'type': 'gelecekten_gelen',
          'data': {'x': 1},
        });
        final d = belgeOku(jsonEncode(j));
        expect(belgeOzeti(d), 'a');
        expect(belgeYaz(d), contains('gelecekten_gelen'));
      },
    );

    for (final (i, (ad, dosya)) in [
      ('Fizik: 1/2 "özet"?', 'Fizik 1 2 özet'),
      ('..gizli', 'Not'),
      ('   ', 'Not'),
      ('😀' * 80, '😀' * 60),
      ('Satır\nsonu\tve sekme', 'Satır sonu ve sekme'),
    ].indexed) {
      senaryo(
        'N${11 + i}',
        'Adı ${jsonEncode(ad.length > 30 ? '${ad.substring(0, 8)}…' : ad)} '
            'olan not PDF olarak paylaşılır',
        'Dosya adı telefonun kabul ettiği biçimde olur',
        () async => expect(dosyaAdi(ad), dosya),
      );
    }

    senaryo(
      'N16',
      '400 satırlık, tablolu, Türkçe harfli not PDF yapılır',
      'PDF oluşur, sayfalara bölünür',
      () async {
        final e = ed([
          for (var i = 0; i < 400; i++)
            i % 50 == 0
                ? headingNode(level: 1, text: 'Bölüm $i ğüşiöçİ')
                : paragraphNode(
                    text: 'Satır $i: ışık, gölge, çağ, şöför. ' * 3,
                  ),
          tabloDugumu(satir: 30, sutun: 4),
        ]);
        final d = await depoAc();
        final b = await notPdf(baslik: 'Uzun', belge: e.document, depo: d);
        expect(latin1.decode(b.sublist(0, 5)), '%PDF-');
        final n = RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(b));
        expect(n.length, greaterThan(8));
        await d.kapat();
      },
    );
  });

  group('rastgele', () {
    for (var tohum = 1; tohum <= 25; tohum++) {
      senaryo(
        'NR${'$tohum'.padLeft(2, '0')}',
        'Notta karışık 120 işlem: yaz, Enter, sil, biçim, tablo, aç kapa, '
            'formül, geri al, yinele (dizi $tohum)',
        'Not hiç bozulmaz, kaydedilip okunan aynıdır, hep yazacak yer kalır',
        () async {
          final r = math.Random(tohum);
          final e = ed([paragraphNode()]);
          imlec(e, [0]);
          Position? rasgele() {
            final l = <Node>[];
            void gez(Node n) {
              if (n.delta != null) l.add(n);
              n.children.forEach(gez);
            }

            e.document.root.children.forEach(gez);
            if (l.isEmpty) return null;
            final n = l[r.nextInt(l.length)];
            return Position(
              path: n.path,
              offset: r.nextInt(n.delta!.length + 1),
            );
          }

          final izler = <String>[];
          for (var i = 0; i < 120; i++) {
            final p = rasgele();
            if (p != null && r.nextInt(3) == 0) {
              e.selection = Selection.collapsed(p);
            }
            if (e.selection == null && p != null) {
              e.selection = Selection.collapsed(p);
            }
            final is_ = r.nextInt(16);
            izler.add('$is_ ${e.selection?.start.path}');
            switch (is_) {
              case 0 || 1 || 2 || 3:
                await e.insertTextAtCurrentSelection('k$i ');
              case 4 || 5:
                await enter(e);
              case 6:
                await e.yapilacakYap();
              case 7:
                await e.baslikYap(1 + r.nextInt(3));
              case 8:
                await e.turDegistir(
                  r.nextBool()
                      ? NumberedListBlockKeys.type
                      : BulletedListBlockKeys.type,
                );
              case 9:
                await e.turDegistir(AcKapa.tur, ek: {AcKapa.kapali: false});
              case 10:
                await e.parcaEkle(
                  r.nextBool() ? formulDugumu('x^$i') : tabloDugumu(),
                );
              case 11:
                final d = r.nextBool()
                    ? TableDirection.row
                    : TableDirection.col;
                r.nextInt(3) > 0 ? e.tabloEkle(d) : e.tabloSil(d);
              case 12:
                final n = p == null ? null : e.getNodeAtPath(p.path);
                if (n != null && n.delta!.isNotEmpty) {
                  await e.deleteSelection(
                    Selection.single(
                      path: n.path,
                      startOffset: r.nextInt(n.delta!.length),
                      endOffset: n.delta!.length,
                    ),
                  );
                }
              case 13:
                e.sonrakiHucre();
              case 14:
                e.undoManager.undo();
              case 15:
                e.yinele();
            }
            await Future<void>.delayed(Duration.zero);
            final neden =
                'adım $i: ${izler.skip(math.max(0, i - 6)).join(' | ')}';
            final y = belgeYaz(e.document);
            expect(belgeYaz(belgeOku(y)), y, reason: neden);
            expect(e.document.root.children, isNotEmpty, reason: neden);
            belgeMetni(e.document);
            for (final n in e.document.root.children) {
              if (n.type != TableBlockKeys.type) continue;
              expect(
                tabloHucreleri(n).expand((x) => x),
                everyElement(isNotNull),
                reason: neden,
              );
            }
            final s = e.selection;
            if (s != null) {
              final n = e.getNodeAtPath(s.start.path);
              expect(n, isNotNull, reason: neden);
              expect(
                s.start.offset,
                lessThanOrEqualTo(math.max(1, n!.delta?.length ?? 1)),
                reason: neden,
              );
            }
          }
        },
      );
    }
  });

  group('ekranda', () {
    late Depo d;
    Future<void> ac(WidgetTester t) async {
      d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
    }

    Future<void> bekleKayit(WidgetTester t) async {
      await t.pump(const Duration(milliseconds: 600));
      await t.bekle();
    }

    ekranda(
      'N17',
      'Not yazılırken uygulama aniden arka plana atılıp kapatılır',
      'Son yazılan harfler de kayıttadır',
      (t) async {
        await ac(t);
        await t.imlec([0]);
        await t.editor.insertTextAtCurrentSelection('son cümle');
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.bekle();
        expect(d.sayfalar.single.ozet, 'son cümle');
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await bekleKayit(t);
      },
    );

    ekranda(
      'N18',
      '500 satırlık not açılıp en alta inilir, satır eklenir, kapatılıp açılır',
      'Takılmaz, eklenen satır sonda durur',
      (t) async {
        await ac(t);
        final e = t.editor;
        await e.apply(
          e.transaction..insertNodes(
            [0],
            [for (var i = 0; i < 500; i++) paragraphNode(text: 'Satır $i')],
          ),
        );
        await t.pump();
        await t.imlec([500]);
        await e.insertTextAtCurrentSelection('en son');
        await bekleKayit(t);
        await t.tap(dugme('Geri'));
        await t.bekle();
        await t.tap(find.text('Adsız not').first);
        await t.bekle();
        await t.bekle();
        expect(t.editor.document.root.children, hasLength(501));
        expect(belgeOzeti(t.editor.document), endsWith('en son'));
      },
    );

    ekranda(
      'N19',
      'Başlığa 300 harf ve satır sonu yapıştırılır',
      'Kaydolur, listede ve yolda taşma olmaz',
      (t) async {
        await ac(t);
        await t.enterText(find.byType(TextField).first, 'çok uzun ad ' * 25);
        await bekleKayit(t);
        expect(d.sayfalar.single.baslik, isNot(contains('\n')));
        await t.tap(dugme('Geri'));
        await t.bekle();
        expect(find.textContaining('çok uzun ad'), findsWidgets);
      },
    );

    ekranda(
      'N20',
      'Not açıkken başka yerden (Kitaplık) çöpe atılmış gibi silinip dönülür',
      'Yazılanlar kaybolmaz, çöpten geri alınınca durur',
      (t) async {
        await ac(t);
        await t.imlec([0]);
        await t.editor.insertTextAtCurrentSelection('önemli');
        await bekleKayit(t);
        final id = d.sayfalar.single.id;
        await t.runAsync(() => d.sil(Secim(sayfalar: {id})));
        await t.bekle();
        await t.binding.handlePopRoute();
        await t.bekle();
        await t.runAsync(() => d.geriGetir(Secim(sayfalar: {id})));
        expect(d.sayfa(id)!.ozet, 'önemli');
      },
    );

    ekranda(
      'N21',
      'Geri al düğmesine yazılanlar bitene kadar, sonra 10 kez daha basılır',
      'Not boşalır, hata çıkmaz, yinele ile yazı döner',
      (t) async {
        await ac(t);
        await t.imlec([0]);
        await t.editor.insertTextAtCurrentSelection('bir');
        await t.pump(const Duration(seconds: 1));
        for (var i = 0; i < 12; i++) {
          t.editor.undoManager.undo();
          await t.pump();
        }
        expect(belgeOzeti(t.editor.document), isEmpty);
        for (var i = 0; i < 12; i++) {
          t.editor.yinele();
          await t.pump();
        }
        expect(belgeOzeti(t.editor.document), 'bir');
        await bekleKayit(t);
      },
    );

    ekranda(
      'N22',
      'Yalnız ayraç ya da boş tablo eklenip nottan çıkılır',
      'Not silinmez, listede "Adsız not" olarak durur',
      (t) async {
        await ac(t);
        await t.imlec([0]);
        await t.editor.parcaEkle(tabloDugumu());
        await bekleKayit(t);
        await t.tap(dugme('Geri'));
        await t.bekle();
        expect(d.sayfalar, hasLength(1));
        expect(find.text('Adsız not'), findsWidgets);
      },
    );

    ekranda(
      'N23',
      'Başlık yazılıp Enter a basılır',
      'İmleç notun içine geçer, başlığa satır eklenmez',
      (t) async {
        await ac(t);
        await t.enterText(find.byType(TextField).first, 'Ders');
        await t.testTextInput.receiveAction(TextInputAction.next);
        await t.pumpAndSettle();
        await bekleKayit(t);
        expect(d.sayfalar.single.baslik, 'Ders');
        expect(t.editor.selection, isNotNull);
      },
    );
  });
}
