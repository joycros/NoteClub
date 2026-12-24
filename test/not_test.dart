import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/geri_alma.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import 'package:noteclub/ortak/hata.dart';

import 'yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  group('içerik', () {
    test('yaz ve oku aynı belgeyi verir', () {
      final d = Document.blank()
        ..insert(
          [0],
          [
            paragraphNode(text: 'Çığ düşen öğün'),
            todoListNode(checked: true, text: 'şu iş'),
            bulletedListNode(
              text: 'a',
              children: [bulletedListNode(text: 'b')],
            ),
          ],
        );
      final y = belgeOku(belgeYaz(d));
      expect(belgeYaz(y), belgeYaz(d));
      expect(belgeOzeti(y), 'Çığ düşen öğün\nşu iş\na\nb');
    });

    test('bozuk kayıt yazıyı kaybettirmez', () {
      expect(belgeOzeti(belgeOku('bozuk { yazı')), 'bozuk { yazı');
      expect(belgeBos(belgeOku('')), isTrue);
      expect(belgeBos(belgeOku('{"document":{"type":"page"}}')), isTrue);
    });

    test('ayraç varsa not boş sayılmaz', () {
      expect(belgeBos(Document.blank()..insert([0], [dividerNode()])), isFalse);
    });
  });

  group('şerit işleri', () {
    EditorState ed() => EditorState(
      document: Document.blank()
        ..insert(
          [0],
          [paragraphNode(text: 'bir iki'), paragraphNode(text: 'üç')],
        ),
    );

    test('yapılacak aç kapa, yazı ve biçim korunur', () async {
      final e = ed();
      e.selection = Selection.single(path: [0], startOffset: 0, endOffset: 3);
      await e.toggleAttribute('bold');
      await e.yapilacakYap();
      expect(e.document.root.children.first.type, TodoListBlockKeys.type);
      await e.yapilacakYap();
      final n = e.document.root.children.first;
      expect(n.type, ParagraphBlockKeys.type);
      expect(n.delta!.toPlainText(), 'bir iki');
      expect(e.ozellikAcik('bold'), isTrue);
    });

    test('başlık düzeyleri ve renk', () async {
      final e = ed();
      e.selection = Selection.single(path: [1], startOffset: 0, endOffset: 2);
      await e.baslikYap(1);
      await e.baslikYap(2);
      expect(e.secilenParca!.attributes['level'], 2);
      await e.baslikYap(2);
      expect(e.secilenParca!.type, ParagraphBlockKeys.type);
      await e.renkVer(AppFlowyRichTextKeys.textColor, VurguRenk.mercan);
      expect(e.secimRengi(AppFlowyRichTextKeys.textColor), '0xffff8e7a');
      await e.renkVer(AppFlowyRichTextKeys.textColor, null);
      expect(e.secimRengi(AppFlowyRichTextKeys.textColor), isNull);
    });

    test('iki satır birden değişir', () async {
      final e = ed();
      e.selection = Selection(
        start: Position(path: [0]),
        end: Position(path: [1], offset: 2),
      );
      await e.turDegistir(BulletedListBlockKeys.type);
      expect(
        e.document.root.children.map((n) => n.type),
        everyElement(BulletedListBlockKeys.type),
      );
    });
  });

  group('geri al ve yinele', () {
    Future<EditorState> yazili(List<String> l) async {
      final e = EditorState(document: Document.blank(withInitialText: true))
        ..yinelemeyiKoru();
      e.selection = Selection.collapsed(Position(path: [0]));
      for (final x in l) {
        await e.insertTextAtCurrentSelection(x);
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
      return e;
    }

    test('geri alınan bütün adımlar tek tek yinelenir', () async {
      final e = await yazili(['a', 'b', 'c']);
      final haller = [belgeOzeti(e.document)];
      for (var i = 0; i < 3; i++) {
        e.undoManager.undo();
        haller.add(belgeOzeti(e.document));
      }
      expect(haller, ['abc', 'ab', 'a', '']);
      for (final h in haller.reversed.skip(1)) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
        e.yinele();
        expect(belgeOzeti(e.document), h);
      }
      e.undoManager.undo();
      expect(belgeOzeti(e.document), 'ab');
    });

    test('geri alıp yeni şey yapınca eski adım yinelenmez', () async {
      final e = await yazili([]);
      await e.yapilacakYap();
      e.undoManager.undo();
      await e.insertTextAtCurrentSelection('yeni');
      expect(e.undoManager.redoStack.isEmpty, isTrue);
      e.yinele();
      expect(belgeOzeti(e.document), 'yeni');
      e.undoManager.undo();
      expect(e.document.root.children, hasLength(1));
    });
  });

  testWidgets('boş bırakılan yeni not listede kalmaz', (t) async {
    final depo = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(depo);
    await t.yeniNot();
    expect(find.byType(AppFlowyEditor), findsOneWidget);
    await t.tap(dugme('Geri'));
    await t.bekle();
    expect(depo.sayfalar, isEmpty);
    expect(find.text('Açtığın son sayfalar burada görünür'), findsOneWidget);
  });

  testWidgets('başlık ve yazı kaydedilir, silinip geri gelir', (t) async {
    final depo = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(depo);
    await t.yeniNot();
    await t.enterText(find.byType(TextField), 'Çok İyi Not');
    final e = t.widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState;
    e.selection = Selection.collapsed(Position(path: [0]));
    await e.insertTextAtCurrentSelection('ilk satır');
    await t.pump(const Duration(milliseconds: 600));
    await t.bekle();
    expect(depo.sayfalar.single.baslik, 'Çok İyi Not');
    expect(depo.sayfalar.single.ozet, 'ilk satır');

    await t.tap(dugme('Menü'));
    await t.pumpAndSettle();
    await t.tap(dugme('Sil'));
    await t.silmeyiOnayla();
    await t.bekle();
    expect(depo.sayfalar, isEmpty);
    await t.tap(find.text('Geri al'));
    await t.bekle();
    expect(find.text('Çok İyi Not'), findsOneWidget);
  });

  testWidgets('kaydedilemezse söylenir, yazı durur, yer açılınca kaydolur', (
    t,
  ) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await t.yeniNot();
    await t.enterText(find.byType(TextField).first, 'İlk');
    await t.pump(const Duration(milliseconds: 600));
    await t.bekle();
    expect(d.sayfalar.single.baslik, 'İlk');
    await t.runAsync(
      () => d.db.execute(
        'CREATE TRIGGER dolu BEFORE UPDATE ON sayfalar '
        "BEGIN SELECT RAISE(FAIL, 'database or disk is full'); END",
      ),
    );
    await t.enterText(find.byType(TextField).first, 'İkinci');
    await t.pump(const Duration(milliseconds: 600));
    await t.bekle();
    expect(find.text(kayitHatasiYazisi), findsOneWidget);
    await t.tap(dugme('Geri'));
    await t.bekle();
    await t.bekle();
    expect(find.text('Kaydedilmeden çıkılsın mı?'), findsOneWidget);
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(find.text('İkinci'), findsWidgets);
    await t.runAsync(() => d.db.execute('DROP TRIGGER dolu'));
    await t.pump(const Duration(seconds: 5));
    await t.bekle();
    expect(d.sayfalar.single.baslik, 'İkinci');
    await t.tap(dugme('Geri'));
    await t.bekle();
    expect(find.text('Bugün'), findsWidgets);
  });

  testWidgets('kaydetme beklenmeden çıkılırsa yazı kaybolmaz', (t) async {
    final depo = (await t.runAsync(depoAc))!;
    final s = (await t.runAsync(() => depo.sayfaEkle(SayfaTuru.not)))!;
    await t.uygulamayiAc(depo);
    await t.tap(find.text('Adsız not').first);
    await t.bekle();
    await t.bekle();
    final e = t.widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState;
    e.selection = Selection.collapsed(Position(path: [0]));
    await e.insertTextAtCurrentSelection('son harf');
    await t.tap(dugme('Geri'));
    await t.bekle();
    expect(depo.sayfa(s.id)!.ozet, 'son harf');
  });

  testWidgets('büyük yazı ve dar ekranda taşma olmaz', (t) async {
    final depo = (await t.runAsync(depoAc))!;
    await t.runAsync(() async {
      final s = await depo.sayfaEkle(SayfaTuru.not);
      await depo.sayfaKaydet(s.id, baslik: 'Uzun başlık ' * 20);
    });
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.uygulamayiAc(depo, boyut: const Size(320, 560));
    await t.tap(find.textContaining('Uzun başlık'));
    await t.bekle();
    await t.bekle();
    expect(t.takeException(), isNull);
  });
}
