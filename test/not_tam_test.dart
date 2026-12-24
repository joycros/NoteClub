import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as resim;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:noteclub/notlar/geri_alma.dart';
import 'package:noteclub/notlar/not_baglantisi.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/notlar/not_seridi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/formul_parcasi.dart';
import 'package:noteclub/notlar/parcalar/resim_parcasi.dart';
import 'package:noteclub/notlar/parcalar/tablo_parcasi.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

/// 40x20 kırmızı PNG.
final png = resim.encodePng(
  resim.fill(
    resim.Image(width: 40, height: 20),
    color: resim.ColorRgb8(200, 30, 30),
  ),
);

EditorState ed(List<Node> l) =>
    EditorState(document: Document.blank()..insert([0], l));

List<String> turler(EditorState e) => [
  for (final n in e.document.root.children) n.type,
];

void imlec(EditorState e, Path p, [int yer = 0]) =>
    e.selection = Selection.collapsed(Position(path: p, offset: yer));

/// Enter'a basar; bizim kural karışmazsa düz yeni satır açar.
Future<void> enter(EditorState e) async {
  if (!await notYeniSatir.execute(e)) await e.insertNewLine();
}

void main() {
  setUpAll(yaziTipleriniYukle);

  group('parça ekleme', () {
    test('boş satırın yerine, dolunun altına gelir', () async {
      final e = ed([paragraphNode(text: 'a'), paragraphNode()]);
      imlec(e, [1]);
      await e.parcaEkle(dividerNode());
      expect(turler(e), ['paragraph', 'divider', 'paragraph']);
      expect(e.selection!.start.path, [2]);
      imlec(e, [0], 1);
      await e.parcaEkle(formulDugumu('x'));
      expect(turler(e), [
        'paragraph',
        'formul',
        'paragraph',
        'divider',
        'paragraph',
      ]);
    });

    test('birden çok parça sırasıyla girer', () async {
      final e = ed([paragraphNode()]);
      imlec(e, [0]);
      await e.parcalariEkle([
        for (final x in ['1', '2', '3']) formulDugumu(x),
      ]);
      expect(e.document.root.children.take(3).map(formulYazisi), [
        '1',
        '2',
        '3',
      ]);
      expect(turler(e).last, 'paragraph');
    });

    test('tablo hücresindeyken tablonun altına gelir', () async {
      final e = ed([tabloDugumu(), paragraphNode()]);
      imlec(e, [0, 1, 0]);
      await e.parcaEkle(dividerNode());
      expect(turler(e), ['table', 'divider', 'paragraph']);
    });
  });

  group('tablo', () {
    int sutun(EditorState e) =>
        e.document.root.children.first.attributes[TableBlockKeys.colsLen]
            as int;
    int satir(EditorState e) =>
        e.document.root.children.first.attributes[TableBlockKeys.rowsLen]
            as int;

    test('satır ve sütun eklenir, silinir, geri alınır', () async {
      final e = ed([tabloDugumu(), paragraphNode()]);
      imlec(e, [0, 0, 0]);
      await e.insertTextAtCurrentSelection('ilk');
      e.tabloEkle(TableDirection.col);
      expect([sutun(e), satir(e)], [3, 3]);
      e.tabloEkle(TableDirection.row);
      expect([sutun(e), satir(e)], [3, 4]);
      expect(e.document.root.children.first.children, hasLength(12));
      expect(belgeOzeti(e.document), 'ilk');
      e.tabloSil(TableDirection.row);
      e.tabloSil(TableDirection.col);
      expect([sutun(e), satir(e)], [2, 3]);
      expect(
        tabloHucreleri(e.document.root.children.first).expand((x) => x),
        everyElement(isNotNull),
      );
    });

    test('son sütun silinince tablo kalkar, yazacak satır kalır', () async {
      final e = ed([tabloDugumu(satir: 2, sutun: 1)]);
      imlec(e, [0, 0, 0]);
      e.tabloSil(TableDirection.col);
      expect(turler(e), ['paragraph']);
      e.undoManager.undo();
      expect(turler(e), ['table']);
    });

    test('Enter hücreleri gezer, sonunda tablodan çıkar', () async {
      final e = ed([tabloDugumu(satir: 2, sutun: 2)]);
      imlec(e, [0, 0, 0]);
      final gezilen = <String>[];
      for (var i = 0; i < 3; i++) {
        await enter(e);
        final h = e.secilenHucre!;
        gezilen.add(
          '${h.attributes['colPosition']}${h.attributes['rowPosition']}',
        );
      }
      expect(gezilen, ['10', '01', '11']);
      await enter(e);
      expect(turler(e), ['table', 'paragraph']);
      expect(e.selection!.start.path, [1]);
    });

    test('bağlı klavyenin Enter tuşu da aynı sırayla gezer', () async {
      final e = ed([tabloDugumu(satir: 2, sutun: 2), paragraphNode(text: 'a')]);
      final k = notKisayollari.where((k) => k.command == 'enter').toList();
      imlec(e, [0, 0, 0]);
      final gezilen = <String>[];
      for (var i = 0; i < 3; i++) {
        expect(k.first.handler(e), KeyEventResult.handled);
        final h = e.secilenHucre!;
        gezilen.add(
          '${h.attributes['colPosition']}${h.attributes['rowPosition']}',
        );
      }
      expect(gezilen, ['10', '01', '11']);
      expect(k.first.handler(e), KeyEventResult.handled);
      expect(e.selection!.start.path, [1]);
      // Tablo dışında karışmaz.
      expect(k.first.handler(e), KeyEventResult.ignored);
      expect(k, hasLength(1));
    });

    test('kaydedilip okununca aynı kalır', () {
      final e = ed([
        tabloDugumu(),
        acKapaDugumu(),
        resimDugumu('a.png', en: 4, boy: 3),
      ]);
      final d = belgeOku(belgeYaz(e.document));
      expect(belgeYaz(d), belgeYaz(e.document));
    });
  });

  group('aç kapa', () {
    test('Enter açıkken içine, kapalıyken altına satır açar', () async {
      final e = ed([acKapaDugumu(yazi: Delta()..insert('Başlık'))]);
      imlec(e, [0], 6);
      await enter(e);
      expect(e.selection!.start.path, [0, 0]);
      await e.insertTextAtCurrentSelection('iç');
      final n = e.document.root.children.first;
      await e.apply(e.transaction..updateNode(n, {AcKapa.kapali: true}));
      imlec(e, [0], 6);
      await enter(e);
      expect(turler(e), ['ac_kapa', 'ac_kapa']);
      expect(
        e.document.root.children.first.children.single.delta!.toPlainText(),
        'iç',
      );
    });

    test('ortadan bölünürse yazı kaybolmaz', () async {
      final e = ed([acKapaDugumu(yazi: Delta()..insert('ondört'))]);
      imlec(e, [0], 2);
      await enter(e);
      final n = e.document.root.children.single;
      expect(n.delta!.toPlainText(), 'on');
      expect(n.children.single.delta!.toPlainText(), 'dört');
    });

    test(
      'içinin son boş satırında Enter dışarı çıkar, boş başlık düzleşir',
      () async {
        final e = ed([
          acKapaDugumu(yazi: Delta()..insert('B'))..insert(paragraphNode()),
        ]);
        imlec(e, [0, 0]);
        await enter(e);
        expect(turler(e), ['ac_kapa', 'paragraph']);
        expect(e.selection!.start.path, [1]);
        final b = ed([acKapaDugumu()]);
        imlec(b, [0]);
        await enter(b);
        expect(turler(b), ['paragraph']);
      },
    );
  });

  group('bağlantı', () {
    test('adres tanıma', () {
      expect(adresYap('zencros.com'), 'https://zencros.com');
      expect(adresYap('www.a.com.tr/yol?x=1'), 'https://www.a.com.tr/yol?x=1');
      expect(adresYap(' https://a.b/c '), 'https://a.b/c');
      expect(adresYap('ali@okul.edu.tr'), 'mailto:ali@okul.edu.tr');
      expect(adresYap('çiçek.com'), 'https://çiçek.com');
      for (final x in [
        '',
        'merhaba',
        'iki kelime.com',
        'javascript:alert(1)',
        'file:///data/x',
        'intent://x',
        'https://',
        '3.14',
        'a..b',
      ]) {
        expect(adresYap(x), isNull, reason: x);
      }
      expect(adrestekiSayfa(sayfaAdresi('abc')), 'abc');
      expect(adrestekiSayfa('https://a.b'), isNull);
    });
  });

  group('sürüm geçmişi', () {
    test('önceki hal saklanır, dönülür, dönüşten de geri dönülür', () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'Bir');
      await d.sayfaKaydet(s.id, icerik: 'ilk', ozet: 'ilk');
      await d.sayfaKaydet(s.id, icerik: 'ikinci', ozet: 'ikinci');
      // On dakika dolmadan yeni hal saklanmaz.
      var l = await d.surumler(s.id);
      expect(l, hasLength(1));
      await d.db.execute(
        'UPDATE surumler SET alinma = alinma - 700000, zaman = zaman - 700000',
      );
      await d.sayfaKaydet(s.id, icerik: 'üçüncü', ozet: 'üçüncü');
      l = await d.surumler(s.id);
      expect(l.map((x) => x.ozet), ['ikinci', 'ilk']);
      expect(await d.surumIcerigi(l.first.id), 'ikinci');
      await d.surumeDon(s.id, l.first.id);
      expect(await d.icerikOku(s.id), 'ikinci');
      expect(d.sayfa(s.id)!.ozet, 'ikinci');
      l = await d.surumler(s.id);
      expect(l.first.ozet, 'üçüncü');
      await d.sayfaYokEt(s.id);
      expect(await d.surumler(s.id), isEmpty);
      await d.kapat();
    });

    test('en çok 20 hal tutulur', () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'S');
      for (var i = 0; i < 60; i++) {
        await d.sayfaKaydet(s.id, icerik: '$i', ozet: '$i');
        await d.db.execute('UPDATE surumler SET alinma = alinma - 700000');
      }
      final l = await d.surumler(s.id);
      expect(l, hasLength(20));
      expect(l.first.ozet, '58');
      await d.kapat();
    });
  });

  test('kullanılmayan dosya silinir, geçmişte geçen durur', () async {
    final d = await depoAc();
    final a = await d.dosyalar.ekleBayt(png, '.PNG');
    final b = await d.dosyalar.ekleBayt(png, 'png');
    final c = await d.dosyalar.ekleBayt(png, 'png');
    final yeni = await d.dosyalar.ekleBayt(png, 'png');
    final eski = DateTime.now().subtract(const Duration(days: 3));
    for (final x in [a, b, c]) {
      d.dosyalar.dosya(x).setLastModifiedSync(eski);
    }
    final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'x');
    await d.sayfaKaydet(s.id, icerik: '{"dosya":"$a"}');
    await d.db.execute('DELETE FROM surumler');
    await d.sayfaKaydet(s.id, icerik: '{"dosya":"$b"}');
    await d.dosyalariTemizle();
    bool var_(String x) => d.dosyalar.dosya(x).existsSync();
    expect([a, b, c, yeni].map(var_), [true, true, false, true]);
    await d.kapat();
  });

  test('düz yazıya çevirme', () {
    final t = tabloDugumu(satir: 2, sutun: 2);
    t.children.first.children.first.updateAttributes({
      'delta': (Delta()..insert('h')).toJson(),
    });
    final e = ed([
      headingNode(level: 1, text: 'Baş'),
      todoListNode(checked: true, text: 'bitti'),
      todoListNode(checked: false, text: 'kaldı'),
      numberedListNode(delta: Delta()..insert('bir')),
      numberedListNode(delta: Delta()..insert('iki')),
      bulletedListNode(
        text: 'm',
        children: [bulletedListNode(text: 'alt')],
      ),
      formulDugumu(r'\pi'),
      t,
    ]);
    expect(
      belgeMetni(e.document),
      'Baş\n☑ bitti\n☐ kaldı\n1. bir\n2. iki\n• m\n  • alt\n\\pi\nh',
    );
    expect(dosyaAdi('a/b:c*?"<>|'), 'a b c');
    expect(dosyaAdi('  '), 'Not');
    expect(dosyaAdi('..gizli'), 'Not');
    expect(dosyaAdi('ü' * 200).length, 60);
  });

  group('sayfa', () {
    Future<Depo> ac(WidgetTester t, {Size boyut = telefon}) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: boyut);
      await t.yeniNot();
      await t.enterText(find.byType(TextField), 'Deneme');
      await t.imlec([0]);
      return d;
    }

    testWidgets('+ paneli açılır, klavyeyle yer değişir, geri tuşu kapatır', (
      t,
    ) async {
      await ac(t);
      await t.tap(dugme('Ekle'));
      t.klavye(0);
      await t.pumpAndSettle();
      expect(find.text('Medya'), findsOneWidget);
      expect(t.editor.selection, isNotNull);
      // Yazıya dokununca klavye gelir, panel gider.
      t.klavye(280);
      await t.pumpAndSettle();
      expect(find.text('Medya'), findsNothing);
      expect(find.byType(NotSeridi), findsOneWidget);
      await t.tap(dugme('Ekle'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Medya'), findsNothing);
      expect(find.byType(AppFlowyEditor), findsOneWidget);
    });

    testWidgets('panelden tablo, alıntı, aç kapa eklenir', (t) async {
      final d = await ac(t);
      Future<void> ekle(String ad) async {
        await t.tap(dugme('Ekle'));
        t.klavye(0);
        await t.pumpAndSettle();
        await t.ensureVisible(dugme(ad));
        await t.pumpAndSettle();
        await t.tap(dugme(ad));
        t.klavye(280);
        await t.pumpAndSettle();
      }

      await ekle('Tablo');
      expect(turler(t.editor).first, 'table');
      expect(dugme('Satır ekle'), findsOneWidget);
      await t.tap(dugme('Sütun ekle'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.imlec([1]);
      expect(dugme('Satır ekle'), findsNothing);
      await ekle('Aç kapa listesi');
      expect(turler(t.editor)[1], AcKapa.tur);
      await t.pump(const Duration(milliseconds: 600));
      await t.bekle();
      expect(
        await t.runAsync(() => d.icerikOku(d.sayfalar.single.id)),
        contains('ac_kapa'),
      );
    });

    testWidgets('Aa paneli başlık ve renk verir, klavye açılmaz', (t) async {
      await ac(t);
      await t.editor.insertTextAtCurrentSelection('yazı');
      await t.imlec([0], 0, 4);
      await t.tap(dugme('Araçlara dön'));
      await t.pumpAndSettle();
      await t.tap(dugme('Yazı boyu'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.tap(dugme('Orta'));
      await t.pumpAndSettle();
      expect(turler(t.editor), ['heading']);
      await t.tap(dugme('İtalik').last);
      await t.pumpAndSettle();
      expect(t.editor.ozellikAcik('italic'), isTrue);
      expect(t.testTextInput.isVisible, isFalse);
      await t.tap(dugme('Düz yazı'));
      await t.pumpAndSettle();
      expect(turler(t.editor), ['paragraph']);
    });

    testWidgets('imleç yanıp sönerken ekran okuyucuya bildirim gitmez', (
      t,
    ) async {
      final a = t.ensureSemantics();
      await ac(t);
      final e = t.editor;
      final p = e.transaction
        ..insertTextDelta(
          e.document.root.children.first,
          0,
          Delta()
            ..insert('düz ')
            ..insert('bağlantı', attributes: {'href': 'https://ornek.com'})
            ..insert(' son'),
        );
      await e.apply(p);
      await t.imlec([0], 14);
      await t.pump(const Duration(seconds: 3));
      var n = 0;
      final sahip = t.binding.renderViews.first.owner!.semanticsOwner!;
      void say() => n++;
      sahip.addListener(say);
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      sahip.removeListener(say);
      expect(n, 0);
      a.dispose();
    });

    testWidgets('bağlantıya dokununca açılır, yanına dokununca açılmaz', (
      t,
    ) async {
      final d = await ac(t);
      final h = (await t.runAsync(
        () => d.sayfaEkle(SayfaTuru.not, baslik: 'Ohm yasası'),
      ))!;
      final e = t.editor;
      await e.apply(
        e.transaction..insertTextDelta(
          e.document.root.children.first,
          0,
          Delta()
            ..insert('önce ')
            ..insert('bağlantı', attributes: {'href': sayfaAdresi(h.id)}),
        ),
      );
      await t.pumpAndSettle();
      final k = t.getRect(
        find.textContaining('bağlantı', findRichText: true).last,
      );
      Offset yer(double dx) => Offset(k.left + dx, k.top + 14);
      expect(noktadakiBaglanti(e, yer(8)), isNull);
      expect(noktadakiBaglanti(e, yer(60)), sayfaAdresi(h.id));
      expect(noktadakiBaglanti(e, yer(220)), isNull);
      await t.tapAt(yer(8));
      await t.pumpAndSettle();
      expect(find.text('Ohm yasası'), findsNothing);
      await t.tapAt(yer(60));
      await t.pumpAndSettle();
      expect(find.text('Ohm yasası'), findsWidgets);
    });

    testWidgets('sayfaya bağlantı verilir, dokununca açılır', (t) async {
      final d = await ac(t);
      await t.runAsync(() => d.sayfaEkle(SayfaTuru.not, baslik: 'Ohm yasası'));
      await t.pumpAndSettle();
      await t.drag(find.byType(NotSeridi), const Offset(-300, 0));
      await t.pumpAndSettle();
      await t.tap(dugme('Bağlantı'));
      t.klavye(0);
      await t.pumpAndSettle();
      expect(find.text('Deneme'), findsNothing, skip: true);
      await t.enterText(find.byType(TextField).last, 'ohm');
      await t.pumpAndSettle();
      await t.tap(find.text('Ohm yasası'));
      await t.pumpAndSettle();
      final ilk = t.editor.document.root.children.first.delta!;
      expect(ilk.toPlainText(), 'Ohm yasası ');
      expect(ilk.first.attributes!['href'], startsWith('noteclub://sayfa/'));

      await baglantiyiAcDene(t, ilk.first.attributes!['href'] as String);
      expect(find.text('Ohm yasası'), findsWidgets);
      expect(find.byType(AppFlowyEditor), findsOneWidget);
      await t.tap(dugme('Geri'));
      await t.pumpAndSettle();
      final hedef = d.sayfalar.firstWhere((s) => s.baslik == 'Ohm yasası');
      await t.runAsync(() => d.sayfaSil(hedef.id));
      await t.pumpAndSettle();
      await baglantiyiAcDene(t, sayfaAdresi(hedef.id));
      expect(find.text('Bu sayfa çöp kutusunda'), findsOneWidget);
    });

    testWidgets('web bağlantısı eklenir ve kaldırılır', (t) async {
      await ac(t);
      await t.editor.insertTextAtCurrentSelection('site');
      await t.imlec([0], 0, 4);
      Future<void> pencere() async {
        await t.drag(find.byType(NotSeridi), const Offset(-300, 0));
        await t.pumpAndSettle();
        await t.tap(dugme('Bağlantı'));
        await t.pumpAndSettle();
      }

      await pencere();
      await t.enterText(find.byType(TextField).last, 'zencros.com');
      await t.pumpAndSettle();
      await t.tap(find.text('Bu adrese bağla: zencros.com'));
      await t.pumpAndSettle();
      Object? href() => t
          .editor
          .document
          .root
          .children
          .first
          .delta!
          .first
          .attributes?['href'];
      expect(href(), 'https://zencros.com');
      await t.imlec([0], 0, 4);
      await pencere();
      await t.tap(find.text('Bağlantıyı kaldır'));
      await t.pumpAndSettle();
      expect(href(), isNull);
    });

    testWidgets('pencerenin klavyesi kapanınca imleç kaybolmaz', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
      await t.imlec([0]);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      t.klavye(0);
      await t.pumpAndSettle();
      await t.ensureVisible(dugme('Formül'));
      await t.pumpAndSettle();
      await t.tap(dugme('Formül'));
      await t.pumpAndSettle();
      t.klavye(280);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'a+b');
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle').last);
      await t.pump(const Duration(milliseconds: 100));
      t.klavye(0);
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(t.editor.selection, isNotNull);
      // Yavaş telefonda klavye geç gelir.
      await t.pump(const Duration(milliseconds: 1000));
      await t.pump(const Duration(milliseconds: 800));
      expect(t.editor.selection, isNotNull);
      t.klavye(280);
      await t.pumpAndSettle(const Duration(milliseconds: 300));
      await t.pump(const Duration(seconds: 3));
      expect(t.editor.selection, isNotNull);
      // Klavye gerçekten kapatılırsa şerit de kapanır.
      await t.pump(const Duration(seconds: 1));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(t.editor.selection, isNull);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });

    testWidgets('pencereden dönünce baloncuk çıkmaz, imleç görünür', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
      await t.imlec([0]);
      t.klavye(280);
      await t.pumpAndSettle();
      for (var i = 0; i < 12; i++) {
        await t.editor.insertTextAtCurrentSelection('satır $i');
        await t.editor.insertNewLine();
      }
      await t.pumpAndSettle();
      Rect imlecYeri() => t.editor.selectionRects().last;
      final sinir = t.view.physicalSize.height / t.view.devicePixelRatio - 280;
      for (var i = 0; i < 3; i++) {
        await t.tap(dugme('Ekle'));
        await t.pumpAndSettle();
        t.klavye(0);
        await t.pumpAndSettle();
        await t.ensureVisible(dugme('Formül'));
        await t.pumpAndSettle();
        await t.tap(dugme('Formül'));
        await t.pumpAndSettle();
        t.klavye(280);
        await t.pumpAndSettle();
        await t.enterText(find.byType(TextField).last, 'a+$i');
        await t.pumpAndSettle();
        await t.tap(dugme('Ekle').last);
        for (var k = 0; k < 14; k++) {
          await t.pump(const Duration(milliseconds: 50));
          if (k == 2) t.klavye(0);
          if (k == 8) t.klavye(280);
          expect(find.text('Tümünü seç'), findsNothing, reason: '$i $k');
        }
        await t.pumpAndSettle();
        expect(t.editor.selection, isNotNull);
        expect(
          t
              .editor
              .selectionExtraInfo?[selectionExtraInfoDisableFloatingToolbar],
          isTrue,
        );
        expect(imlecYeri().bottom, lessThan(sinir - 40));
        expect(imlecYeri().top, greaterThan(60));
      }
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    });

    testWidgets('formül eklenir, değişir, boşaltılınca kalkar', (t) async {
      await ac(t);
      await t.tap(dugme('Ekle'));
      t.klavye(0);
      await t.pumpAndSettle();
      await t.ensureVisible(dugme('Formül'));
      await t.pumpAndSettle();
      await t.tap(dugme('Formül'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle: a/b'));
      await t.pumpAndSettle();
      final alan = t.widget<TextField>(find.byType(TextField).last);
      expect(alan.controller!.text, r'\frac{}{}');
      expect(alan.controller!.selection.baseOffset, 6);
      await t.enterText(find.byType(TextField).last, r'\frac{V}{R');
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.enterText(find.byType(TextField).last, r'\frac{V}{R}');
      await t.pumpAndSettle();
      await t.tap(find.text('Ekle').last);
      await t.pumpAndSettle();
      expect(turler(t.editor).first, FormulParcasi.tur);
      await t.tap(find.byType(FormulGoster));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, '');
      await t.pumpAndSettle();
      await t.tap(find.text('Kaydet'));
      await t.pumpAndSettle();
      expect(turler(t.editor), isNot(contains(FormulParcasi.tur)));
    });

    testWidgets(
      'resim seçilir, boyu değişir, silinir; vazgeçmek zararsız',
      (t) async {
        final d = await ac(t);
        final k = geciciKlasor();
        final f = File('${k.path}/x.png')..writeAsBytesSync(png);
        var liste = <String>[f.path];
        ImagePickerPlatform.instance = _SahteSecici(() => liste);
        await t.tap(dugme('Resim'));
        for (var i = 0; i < 25; i++) {
          await t.bekle(12);
        }
        final n = t.editor.document.root.children.first;
        expect(n.type, ResimParcasi.tur);
        expect([n.attributes['en'], n.attributes['boy']], [40, 20]);
        expect(
          d.dosyalar.dosya(n.attributes['dosya'] as String).existsSync(),
          isTrue,
        );
        await t.tap(find.bySemanticsLabel('Resim').first);
        await t.pumpAndSettle();
        await t.tap(find.text('Küçük'));
        await t.pumpAndSettle();
        expect(n.attributes['oran'], .4);
        await t.tap(find.text('Resmi kaldır'));
        await t.pumpAndSettle();
        expect(turler(t.editor), ['paragraph']);
        liste = [];
        await t.imlec([0]);
        await t.tap(dugme('Resim'));
        await t.bekle(100);
        expect(turler(t.editor), ['paragraph']);
        expect(t.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({TargetPlatform.android}),
    );

    testWidgets('menü: simge, sabitle, kopyala, geçmiş, taşı', (t) async {
      final d = await ac(t);
      await t.runAsync(() => d.klasorEkle('Fizik', renk: VurguRenk.sari));
      await t.editor.insertTextAtCurrentSelection('ilk hal');
      await t.pump(const Duration(milliseconds: 600));
      await t.bekle();
      final id = d.sayfalar.single.id;
      await t.runAsync(() async {
        await d.db.execute('DELETE FROM surumler');
      });
      await t.editor.insertTextAtCurrentSelection(' değişti');
      await t.pump(const Duration(milliseconds: 600));
      await t.bekle();
      Future<void> menu(String ad) async {
        await t.tap(dugme('Menü'));
        t.klavye(0);
        await t.pumpAndSettle();
        await t.tap(dugme(ad));
        await t.bekle();
      }

      await menu('Simge ekle');
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Simge: Şimşek',
        ),
      );
      await t.bekle();
      expect(d.sayfa(id)!.simge, 'simsek');
      await t.tapAt(const Offset(200, 40));
      await t.pumpAndSettle();
      await menu('Sabitle');
      expect(d.sayfa(id)!.sabit, isTrue);
      await menu('Kopyala');
      expect(d.sayfalar, hasLength(2));
      await menu('Taşı');
      await t.tap(dugme(RegExp('^Fizik, ')));
      await t.pumpAndSettle();
      await t.tap(dugme('Buraya taşı'));
      await t.bekle();
      expect(find.text('Kişisel › Fizik'), findsOneWidget);
      await menu('Sürüm geçmişi');
      await t.bekle();
      await t.tap(find.textContaining('ilk hal'));
      await t.bekle();
      await t.tap(find.text('Bu hale dön'));
      await t.bekle();
      await t.bekle();
      expect(belgeOzeti(t.editor.document), 'ilk hal');
      expect(d.sayfa(id)!.ozet, 'ilk hal');
      // Dönüşten sonra yazmak yeni yazıyı kaydeder, eskisini diriltmez.
      await t.imlec([0], 7);
      await t.editor.insertTextAtCurrentSelection('!');
      await t.pump(const Duration(milliseconds: 600));
      await t.bekle();
      expect(d.sayfa(id)!.ozet, 'ilk hal!');
    });

    testWidgets('küçük ekran, büyük yazı: paneller ve menü taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await ac(t, boyut: const Size(320, 568));
      for (final p in ['Ekle', 'Yazı boyu']) {
        await t.tap(dugme(p));
        t.klavye(0);
        await t.pumpAndSettle();
        await t.tap(dugme('Paneli kapat'));
        t.klavye(240);
        await t.pumpAndSettle();
      }
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });

    testWidgets('PDF bütün parçalarla ve emojiyle oluşur', (t) async {
      final d = (await t.runAsync(depoAc))!;
      final ad = (await t.runAsync(() => d.dosyalar.ekleBayt(png, 'png')))!;
      final tablo = tabloDugumu();
      tablo.children.first.children.first.updateAttributes({
        'delta': (Delta()..insert('hücre')).toJson(),
      });
      final belge = Document.blank()
        ..insert(
          [0],
          [
            headingNode(level: 1, text: 'Işık Ölçümü'),
            paragraphNode(
              delta: Delta()
                ..insert('kalın', attributes: {'bold': true})
                ..insert(' emoji 🧪 '),
            ),
            todoListNode(checked: true, text: 'bitti'),
            bulletedListNode(text: 'madde'),
            numberedListNode(delta: Delta()..insert('bir')),
            quoteNode(delta: Delta()..insert('alıntı')),
            dividerNode(),
            acKapaDugumu(yazi: Delta()..insert('aç'))
              ..insert(paragraphNode(text: 'iç')),
            formulDugumu(r'\frac{V}{R}'),
            resimDugumu(ad, en: 2, boy: 1),
            resimDugumu('yok.png', en: 2, boy: 1),
            tablo,
            for (var i = 0; i < 120; i++)
              paragraphNode(text: 'uzun satır $i ğüşıöç ' * 6),
          ],
        );
      final b = await t.runAsync(
        () => notPdf(baslik: 'Deneme 📚', belge: belge, depo: d),
      );
      expect(String.fromCharCodes(b!.take(5)), '%PDF-');
      Directory('test/ekran/cikti').createSync(recursive: true);
      File('test/ekran/cikti/ornek.pdf').writeAsBytesSync(b);
    });
  });
}

class _SahteSecici extends ImagePickerPlatform {
  _SahteSecici(this.liste);
  final List<String> Function() liste;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async => [for (final y in liste()) XFile(y)];
}

Future<void> baglantiyiAcDene(WidgetTester t, String adres) async {
  final c = t.element(find.byType(AppFlowyEditor));
  await t.runAsync(() async {
    // Gezinme beklenmez; sayfa açılınca ekran çizilir.
    // ignore: unawaited_futures
    baglantiyiAc(c, adres);
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await t.bekle();
}
