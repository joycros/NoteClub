import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart' hide Path;
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_sayfalari.dart';
import 'package:noteclub/cizim/cizim_sayfasi.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/notlar/geri_alma.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_islemleri.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/notlar/klavye_olaylari.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/cizim_parcasi.dart';
import 'package:noteclub/ortak/simgeler.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show Database;

import '../cizim_test.dart' show cizgi, duz;
import '../yardimci.dart';
import 'not_senaryo_test.dart' show ed, metin;
import 'senaryo.dart';

/// Üstünde bir çizgi olan kâğıtlar; sıfır verilen kâğıt boştur.
CizimBelgesi belge(List<int> cizgiler, {List<Size>? boyutlar}) => CizimBelgesi([
  for (final (i, n) in cizgiler.indexed)
    CizimSayfa.yeni(const Kagit(), boyut: boyutlar?[i] ?? a4).degistir(
      ogeler: [
        for (var k = 0; k < n; k++)
          cizgi(duz(Offset(60, 40.0 + k * 30), Offset(300, 80.0 + k * 30))),
      ],
    ),
]);

Node cizimNotu(String id, {double? oran, String? aciklama, String? yan}) =>
    Node(
      type: CizimParcasi.tur,
      attributes: {
        CizimParcasi.cizim: id,
        CizimParcasi.oran: ?oran,
        CizimParcasi.aciklama: ?aciklama,
        if (yan != null) CizimParcasi.yan: {CizimParcasi.cizim: yan},
      },
    );

List<String> kimlikler(EditorState e) => [
  for (final n in cizimParcalari(e.document.root.children))
    for (final c in CizimParcasi.hepsi(n)) c.kimlik,
];

void main() {
  setUpAll(yaziTipleriniYukle);
  setUp(CizimSayfalari.unut);

  group('kayıt', () {
    senaryo(
      'NC01',
      'v1.0.5 ile eklenmiş, boyu yazılmamış çizimli not açılıp kaydedilir',
      'Çizim orta boyda görünür, kayıttaki notun tek harfi değişmez',
      () async {
        final eski = jsonEncode({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'cizim',
                'data': {'cizim': 'abc'},
              },
            ],
          },
        });
        final d = belgeOku(eski);
        expect(CizimParcasi.ilk(d.root.children.first).oran, .7);
        expect(CizimParcasi.hepsi(d.root.children.first), hasLength(1));
        expect(belgeYaz(d), eski);
      },
    );

    senaryo(
      'NC02',
      'Çizim parçasının alanları bozuktur: boy yerine yazı, sonsuz ya da eksi '
          'sayı, açıklama yerine sayı, yandaki çizim yerine yazı',
      'Not açılır, çizim görünür, boy 0,2 ile 1 arasında kalır',
      () async {
        for (final o in ['x', double.nan, double.infinity, -4, 0, 99, null]) {
          final n = Node(
            type: 'cizim',
            attributes: {'cizim': 'a', 'oran': ?o, 'aciklama': 7, 'yan': 'b'},
          );
          final c = CizimParcasi.hepsi(n).single;
          expect(c.oran, inInclusiveRange(.2, 1));
          expect(c.aciklama, isEmpty);
          expect(belgeOzeti(Document.blank()..insert([0], [n])), isEmpty);
        }
        for (final y in [
          <String, dynamic>{},
          {'cizim': 5},
          [1],
        ]) {
          final n = Node(type: 'cizim', attributes: {'cizim': 'a', 'yan': y});
          expect(CizimParcasi.hepsi(n), hasLength(1));
        }
        expect(CizimParcasi.kimlik(Node(type: 'cizim')), '');
      },
    );

    for (final (no, silinen, kalan) in [
      ('NC03', 'a', 'b'),
      ('NC04', 'b', 'a'),
    ]) {
      senaryo(
        no,
        'Yan yana iki çizimden ${silinen == 'a' ? 'ilki' : 'ikincisi'} '
            'kaldırılır, geri alınır, yinelenir, yine geri alınır',
        'Diğeri kendi boyu ve açıklamasıyla kalır; geri alınca ikisi de '
            'aynen döner',
        () async {
          final e = ed([
            Node(
              type: 'cizim',
              attributes: {
                'cizim': 'a',
                'oran': 1.0,
                'aciklama': 'ilk',
                'yan': {'cizim': 'b', 'oran': .45, 'ileride': 3},
              },
            ),
            paragraphNode(text: 'son'),
          ]);
          final once = belgeYaz(e.document);
          final t = e.transaction;
          cizimiCikar(t, e.document.root.children.first, silinen);
          await e.apply(t);
          final sonra = belgeYaz(e.document);
          final c = CizimParcasi.hepsi(e.document.root.children.first).single;
          expect(c.kimlik, kalan);
          expect(c.oran, kalan == 'a' ? 1.0 : .45);
          expect(c.aciklama, kalan == 'a' ? 'ilk' : '');
          if (kalan == 'b') expect(sonra, contains('ileride'));
          for (var i = 0; i < 3; i++) {
            e.undoManager.undo();
            await Future<void>.delayed(Duration.zero);
            expect(belgeYaz(e.document), once);
            e.yinele();
            await Future<void>.delayed(Duration.zero);
            expect(belgeYaz(e.document), sonra);
          }
        },
      );
    }

    for (var tohum = 1; tohum <= 6; tohum++) {
      senaryo(
        'NC${'${4 + tohum}'.padLeft(2, '0')}',
        'Notta karışık 150 çizim işi: ekle, yanına ekle, boy ve açıklama '
            'değiştir, çoğalt, kaldır, geri al, yinele (dizi $tohum)',
        'Not her adımda kaydedilip aynen açılır, satırda en çok iki çizim '
            'olur; hepsi geri alınınca ilk haline döner',
        () async {
          final r = math.Random(tohum);
          final e = ed([
            paragraphNode(text: 'bir'),
            cizimNotu('ilk'),
            acKapaDugumu(yazi: Delta()..insert('liste'))
              ..insert(cizimNotu('içteki', yan: 'içteki2')),
            paragraphNode(text: 'son'),
          ]);
          final bas = belgeYaz(e.document);
          for (var i = 0; i < 150; i++) {
            final l = cizimParcalari(e.document.root.children).toList();
            final n = l.isEmpty ? null : l[r.nextInt(l.length)];
            final adet = n == null ? 0 : CizimParcasi.hepsi(n).length;
            final sira = adet == 0 ? 0 : r.nextInt(adet);
            final t = e.transaction;
            switch (n == null ? 0 : r.nextInt(9)) {
              case 0:
                t.insertNode([r.nextInt(2)], cizimDugumu('y$i'));
              case 1 when adet == 1:
                t.updateNode(n!, {
                  'yan': {'cizim': 'z$i', 'oran': .7},
                });
              case 2:
                t.updateNode(
                  n!,
                  cizimiDegistir(n, sira, {
                    'oran': [.45, .7, 1.0][i % 3],
                  }),
                );
              case 3 || 4:
                t.updateNode(
                  n!,
                  cizimiDegistir(n, sira, {
                    'aciklama': r.nextBool() ? 'açıklama $i' : null,
                  }),
                );
              case 5:
                cizimiCikar(t, n!, CizimParcasi.hepsi(n)[sira].kimlik);
              case 6:
                t.insertNode(n!.path.next, cizimDugumu('k$i'));
              case 7:
                e.undoManager.undo();
              case 8:
                e.yinele();
            }
            if (t.operations.isNotEmpty) await e.apply(t);
            await Future<void>.delayed(Duration.zero);
            final y = belgeYaz(e.document);
            expect(belgeYaz(belgeOku(y)), y);
            final k = kimlikler(e);
            expect(k.toSet().length, k.length, reason: '$i');
            expect(k, isNot(contains('')));
          }
          for (var i = 0; i < 400; i++) {
            e.undoManager.undo();
          }
          expect(belgeYaz(e.document), bas);
        },
      );
    }

    senaryo(
      'NC11',
      'Açıklamadaki bir kelime aranır, not yazı olarak paylaşılır',
      'Not bulunur; yan yana iki çizim iki satır olarak yazılır',
      () async {
        final e = ed([
          paragraphNode(text: 'Konu'),
          Node(
            type: 'cizim',
            attributes: {
              'cizim': 'a',
              'aciklama': 'Eğik düzlem',
              'yan': {'cizim': 'b', 'aciklama': 'Kuvvetler'},
            },
          ),
          cizimNotu('c'),
        ]);
        expect(
          metin(e),
          'Konu\n[Çizim] Eğik düzlem\n[Çizim] Kuvvetler\n[Çizim]',
        );
        final d = await depoAc();
        await d.sayfaEkle(
          SayfaTuru.not,
          baslik: 'F',
          icerik: belgeYaz(e.document),
          ozet: belgeOzeti(e.document),
        );
        expect(d.ara('kuvvetler').sayfalar, hasLength(1));
        expect(d.ara('egik duzlem').sayfalar, hasLength(1));
        await d.kapat();
      },
    );

    senaryo(
      'NC12',
      'Yan yana çizimi olan not kopyalanır, kopyadaki ikinci çizim değişir; '
          'sonra çizimin kendisi çoğaltılıp değiştirilir',
      'Her kopyanın çizgileri ayrıdır, özgün çizimler hiç değişmez',
      () async {
        final d = await depoAc();
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'N');
        await cizimYaz(d, s.id, 'asil-1', belge([1]));
        await cizimYaz(d, s.id, 'asil-2', belge([2]));
        await d.sayfaKaydet(
          s.id,
          icerik: belgeYaz(
            Document.blank()..insert([0], [cizimNotu('asil-1', yan: 'asil-2')]),
          ),
        );
        final k = (await d.kopyala(Secim(sayfalar: {s.id}))).sayfalar.single;
        final n = belgeOku(await d.icerikOku(k)).root.children.first;
        final [a, b] = CizimParcasi.hepsi(n);
        expect(
          {a.kimlik, b.kimlik}.intersection({'asil-1', 'asil-2'}),
          isEmpty,
        );
        expect(
          (await cizimKagitlari(d, b.kimlik))!.single.ogeler,
          hasLength(2),
        );
        await cizimYaz(d, k, b.kimlik, belge([5]));
        await d.cizimCogalt('asil-2', 'cift', sayfaId: s.id);
        expect((await cizimKagitlari(d, 'cift'))!.single.ogeler, hasLength(2));
        await cizimYaz(d, s.id, 'cift', belge([7]));
        expect(
          (await cizimKagitlari(d, 'asil-2'))!.single.ogeler,
          hasLength(2),
        );
        // Kaydı olmayan (hiç çizilmemiş) çizim de çoğaltılabilir.
        await d.cizimCogalt('yok', 'yok2', sayfaId: s.id);
        expect(await cizimKagitlari(d, 'yok2'), isNull);
        await d.kapat();
      },
    );

    senaryo(
      'NC13',
      'Notta yan yana duran çizimler bir aydır değişmemiştir; günlük temizlik '
          'çalışır, sonra ikincisi nottan kaldırılıp temizlik yine çalışır',
      'Nottayken ikisi de durur; kaldırılan yalnız geçmişte de kalmayınca '
          'silinir',
      () async {
        final d = await depoAc();
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'N');
        await cizimYaz(d, s.id, 'eski-1', belge([1]));
        await cizimYaz(d, s.id, 'eski-2', belge([1]));
        Future<void> yaz(Node n) => d.sayfaKaydet(
          s.id,
          icerik: belgeYaz(Document.blank()..insert([0], [n])),
        );
        Future<void> temizle() async {
          final db = await databaseFactoryFfiNoIsolate.openDatabase(
            d.yol,
            options: OpenDatabaseOptions(singleInstance: false),
          );
          await db.update('cizimler', {'degisme': 5});
          await db.close();
          await d.ayarYaz('temizlik', '');
          await d.dosyalariTemizle();
        }

        await yaz(cizimNotu('eski-1', yan: 'eski-2'));
        await temizle();
        expect(await d.cizimOku('eski-1'), isNotNull);
        expect(await d.cizimOku('eski-2'), isNotNull);
        await yaz(cizimNotu('eski-1'));
        await d.gecmisiTemizle(s.id);
        await temizle();
        expect(await d.cizimOku('eski-1'), isNotNull);
        expect(await d.cizimOku('eski-2'), isNull);
        await d.kapat();
      },
    );

    senaryo(
      'NC14',
      'Tek, yan yana, çok kâğıtlı, çok uzun, çok yassı ve kaydı kaybolmuş '
          'çizimler olan not PDF yapılır, A4, mektup ve küçük kâğıda basılır',
      'PDF hep oluşur; bütün kâğıtlar içindedir, sığmayan küçülür',
      () async {
        final d = await depoAc();
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'N');
        await cizimYaz(d, s.id, 'tek', belge([1]));
        await cizimYaz(d, s.id, 'cok', belge([1, 1, 1, 0]));
        await cizimYaz(
          d,
          s.id,
          'uzun',
          belge([1, 1], boyutlar: const [Size(420, 8000), Size(420, 30)]),
        );
        Document not(List<Node> l) => Document.blank()..insert([0], l);
        int resim(List<int> b) =>
            RegExp(r'/Subtype\s*/Image\b').allMatches(latin1.decode(b)).length;
        Future<List<int>> yap(List<Node> l, [bool baski = false]) =>
            notPdf(baslik: 'N', belge: not(l), depo: d, baski: baski);
        final bos = resim(await yap([paragraphNode(text: 'a')]));
        final tek = resim(await yap([cizimNotu('tek')])) - bos;
        expect(tek, greaterThan(0));
        final hepsi = [
          cizimNotu('tek', oran: 1, aciklama: 'Şekil 1 ' * 20),
          cizimNotu('cok', oran: .45, yan: 'uzun', aciklama: 'رسم'),
          cizimNotu('uzun', oran: 1),
          cizimNotu('kayip', yan: 'tek'),
          cizimNotu('kayip', aciklama: 'kayıp'),
          acKapaDugumu(kapali: true)..insert(cizimNotu('cok')),
        ];
        for (final baski in [false, true]) {
          final b = await yap(hepsi, baski);
          expect(latin1.decode(b.sublist(0, 5)), '%PDF-');
          // 1 + (3 + 2) + 2 + 1 + 3 kâğıt, bir de Arapça açıklamanın resmi.
          expect(resim(b) - bos, greaterThanOrEqualTo(12 * tek));
        }
        await d.kapat();
      },
    );

    senaryo(
      'NC15',
      'Aç kapanın içine yeni çizim eklenir ama hiçbir şey çizilmeden dönülür',
      'Boş çizim aç kapanın içinden de kalkar, diğerleri durur',
      () async {
        final e = ed([
          acKapaDugumu(yazi: Delta()..insert('L'))
            ..insert(cizimNotu('a'))
            ..insert(cizimNotu('b', yan: 'c')),
          cizimNotu('d'),
        ]);
        await bosCizimiCikar(e, 'a');
        await bosCizimiCikar(e, 'b');
        await bosCizimiCikar(e, 'olmayan');
        expect(kimlikler(e), ['c', 'd']);
        e.dispose();
        await bosCizimiCikar(e, 'd');
      },
    );
  });

  group('ekran', () {
    late Depo d;
    late String id;

    Future<void> ac(
      WidgetTester t,
      List<Node> parcalar, {
      Map<String, CizimBelgesi> cizimler = const {},
      Size boyut = telefon,
      String tema = 'koyu',
      String dil = 'tr',
    }) async {
      Dil.simdi = Dil.values.byName(dil);
      addTearDown(() => Dil.simdi = Dil.tr);
      d = (await t.runAsync(() async {
        final d = await depoAc();
        await d.ayarYaz('tema', tema);
        await d.ayarYaz('dil', dil);
        final s = await d.sayfaEkle(SayfaTuru.not, baslik: 'Deneme notu');
        id = s.id;
        for (final MapEntry(:key, :value) in cizimler.entries) {
          await cizimYaz(d, id, key, value);
        }
        final b = Document.blank()..insert([0], parcalar);
        await d.sayfaKaydet(id, icerik: belgeYaz(b), ozet: belgeOzeti(b));
        return d;
      }))!;
      await t.uygulamayiAc(d, boyut: boyut);
      await t.tap(find.text('Deneme notu').first);
      await t.ilerle(8);
    }

    Future<void> bitir(WidgetTester t) async {
      await t.pump(const Duration(seconds: 3));
      await t.bekle();
      await t.pumpWidget(const Placeholder());
      await t.bekle();
      await t.runAsync(d.kapat);
    }

    Finder kutu(String id) =>
        find.byWidgetPredicate((w) => w is CizimSayfalari && w.cizimId == id);
    Size boy(WidgetTester t, String id) => t.getSize(
      find.descendant(of: kutu(id), matching: find.byType(Container)).first,
    );
    Future<void> menu(WidgetTester t, String id) async {
      await t.longPress(kutu(id));
      await t.pumpAndSettle();
    }

    Future<void> geri(WidgetTester t) async {
      await t.binding.handlePopRoute();
      await t.ilerle(8);
    }

    Node ilk(WidgetTester t) =>
        cizimParcalari(t.editor.document.root.children).first;
    Future<String> kayitli(WidgetTester t) async {
      await t.pump(const Duration(seconds: 1));
      await t.ilerle(3);
      return (await t.runAsync(() => d.icerikOku(id)))!;
    }

    ekranda(
      'NC16',
      'Alt yarısı boş bir çizim notta görünür; menüden Küçük, Tam, Orta '
          'seçilir',
      'Kâğıdın tamamı görünür (en ile boy A4 oranında); eni yazının yüzde '
          '45, 100 ve 70’i olur, seçim kaydedilir',
      (t) async {
        await ac(
          t,
          [cizimNotu('a')],
          cizimler: {
            'a': belge([1]),
          },
        );
        const yazi = 390.0 - 44;
        void bak(double oran) {
          final b = boy(t, 'a');
          expect(b.width, closeTo(yazi * oran, .5));
          expect(b.height, closeTo(b.width * 594 / 420, .5));
          expect(t.getCenter(kutu('a')).dx, closeTo(195, .5));
        }

        bak(.7);
        await menu(t, 'a');
        for (final (ad, oran) in [('Küçük', .45), ('Tam', 1.0), ('Orta', .7)]) {
          await t.tap(dugme(ad));
          await t.pumpAndSettle();
          bak(oran);
        }
        await t.tap(dugme('Tam'));
        await t.pumpAndSettle();
        await geri(t);
        expect(await kayitli(t), contains('"oran":1.0'));
        await t.tap(dugme('Geri al'));
        await t.pumpAndSettle();
        bak(.7);
        await bitir(t);
      },
    );

    ekranda(
      'NC17',
      'Üç kâğıtlı çizim notta yana kaydırılır, not aşağı yukarı kaydırılır, '
          'kutuya dokunulur',
      'Yana kaydırınca kâğıt değişir, not kaymaz; dikey kaydırınca not kayar. '
          'Kutu ekrandan çıkıp dönünce aynı kâğıtta kalır, dokununca tam '
          'ekran açılır',
      (t) async {
        await ac(
          t,
          [
            cizimNotu('a'),
            for (var i = 0; i < 60; i++) paragraphNode(text: 'satır $i'),
          ],
          cizimler: {
            'a': belge([1, 2, 3]),
          },
        );
        expect(find.text('1 / 3'), findsOneWidget);
        final once = t.getTopLeft(kutu('a'));
        await t.drag(kutu('a'), const Offset(-200, 6));
        await t.ilerle(6);
        expect(find.text('2 / 3'), findsOneWidget);
        expect(t.getTopLeft(kutu('a')), once);
        await t.drag(kutu('a'), const Offset(4, -150));
        await t.ilerle(6);
        expect(find.text('2 / 3'), findsOneWidget);
        expect(t.getTopLeft(kutu('a')).dy, lessThan(once.dy - 80));
        for (var i = 0; i < 4; i++) {
          await t.dragFrom(const Offset(195, 700), const Offset(0, -500));
          await t.ilerle(3);
        }
        expect(kutu('a'), findsNothing);
        for (var i = 0; i < 5; i++) {
          await t.dragFrom(const Offset(195, 250), const Offset(0, 500));
          await t.ilerle(3);
        }
        expect(t.getTopLeft(kutu('a')).dy, closeTo(once.dy, 1));
        expect(find.text('2 / 3'), findsOneWidget);
        // Son kâğıttan sonra kaydırınca bir şey olmaz.
        for (var i = 0; i < 3; i++) {
          await t.drag(kutu('a'), const Offset(-200, 0));
          await t.ilerle(4);
        }
        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.byType(CizimSayfasi), findsNothing);
        await t.tap(kutu('a'));
        await t.ilerle(8);
        expect(find.byType(CizimSayfasi), findsOneWidget);
        await geri(t);
        expect(find.text('3 / 3'), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'NC18',
      'Yanına çizim ekle’ye basılır, hiçbir şey çizilmeden dönülür; sonra '
          'yeniden basılıp çizilir',
      'Boş kalan yanına konmaz; çizilince ikisi eşit enle yan yana durur',
      (t) async {
        await ac(
          t,
          [cizimNotu('a', oran: 1)],
          cizimler: {
            'a': belge([1]),
          },
        );
        await menu(t, 'a');
        await t.tap(dugme('Yanına çizim ekle'));
        await t.ilerle(10);
        expect(find.byType(CizimSayfasi), findsOneWidget);
        await geri(t);
        expect(CizimParcasi.hepsi(ilk(t)), hasLength(1));
        expect(boy(t, 'a').width, closeTo(346, .5));
        await menu(t, 'a');
        await t.tap(dugme('Yanına çizim ekle'));
        await t.ilerle(10);
        final orta = t.getCenter(find.byType(CizimAlani));
        final g = await t.startGesture(orta);
        for (var i = 0; i < 10; i++) {
          await g.moveBy(const Offset(8, 5));
        }
        await g.up();
        await t.ilerle(4);
        await geri(t);
        final l = CizimParcasi.hepsi(ilk(t));
        expect(l, hasLength(2));
        final sol = t.getRect(kutu('a')), sag = t.getRect(kutu(l[1].kimlik));
        expect(sol.width, closeTo(168, .5));
        expect(sag.width, sol.width);
        expect(sag.top, sol.top);
        expect(sag.left - sol.right, closeTo(10, .5));
        expect(await kayitli(t), contains(l[1].kimlik));
        await bitir(t);
      },
    );

    ekranda(
      'NC19',
      'Yan yana duran çizimlerden sağdakine basılı tutulup kaldırılır',
      'Menüde Boyut ve Yanına ekle yoktur; soldaki kendi boyuna döner, Geri '
          'al ikisini de getirir',
      (t) async {
        await ac(
          t,
          [cizimNotu('a', oran: .45, yan: 'b')],
          cizimler: {
            'a': belge([1]),
            'b': belge([1]),
          },
        );
        await menu(t, 'b');
        expect(dugme('Orta'), findsNothing);
        expect(dugme('Yanına çizim ekle'), findsNothing);
        await t.tap(dugme('Çizimi kaldır'));
        await t.ilerle(6);
        expect(kutu('b'), findsNothing);
        expect(boy(t, 'a').width, closeTo(346 * .45, .5));
        await t.tap(dugme('Geri al'));
        await t.ilerle(6);
        expect(kutu('b'), findsOneWidget);
        await menu(t, 'a');
        await t.tap(dugme('Çizimi kaldır'));
        await t.ilerle(6);
        expect(kutu('a'), findsNothing);
        expect(boy(t, 'b').width, closeTo(346 * .7, .5));
        await bitir(t);
      },
    );

    ekranda(
      'NC20',
      'Sağdaki çizime açıklama yazılır, açıklamaya dokunulup değiştirilir, '
          'sonra bütünüyle silinir',
      'Açıklama kutunun altında ortada görünür; boşken yer kaplamaz',
      (t) async {
        await ac(
          t,
          [cizimNotu('a', yan: 'b')],
          cizimler: {
            'a': belge([1]),
            'b': belge([1]),
          },
        );
        final once = t.getRect(kutu('b'));
        Future<void> yaz(String s) async {
          await t.enterText(find.byType(TextField).last, s);
          await t.tap(dugme('Kaydet'));
          await t.ilerle(6);
        }

        await menu(t, 'b');
        await t.tap(dugme('Açıklama yaz'));
        await t.pumpAndSettle();
        await yaz('  Şekil 2: Kalemler ');
        final y = find.text('Şekil 2: Kalemler');
        expect(y, findsOneWidget);
        expect(t.getCenter(y).dx, closeTo(once.center.dx, 1));
        expect(t.getTopLeft(y).dy, greaterThan(once.bottom));
        await t.tap(y);
        await t.pumpAndSettle();
        await yaz('Şekil 3');
        expect(CizimParcasi.hepsi(ilk(t))[1].aciklama, 'Şekil 3');
        expect(CizimParcasi.hepsi(ilk(t))[0].aciklama, '');
        await menu(t, 'b');
        await t.tap(dugme('Açıklamayı değiştir'));
        await t.pumpAndSettle();
        await yaz('   ');
        expect(find.text('Şekil 3'), findsNothing);
        expect(await kayitli(t), isNot(contains('aciklama')));
        await bitir(t);
      },
    );

    ekranda(
      'NC21',
      'Açıklamalı çizim çoğaltılır, kopyaya çizilir',
      'Kopya hemen altına, aynı boy ve açıklamayla gelir; özgün değişmez',
      (t) async {
        await ac(
          t,
          [
            cizimNotu('a', oran: .45, aciklama: 'Şekil'),
            paragraphNode(text: 'alt'),
          ],
          cizimler: {
            'a': belge([1]),
          },
        );
        await menu(t, 'a');
        await t.tap(dugme('Çoğalt'));
        await t.ilerle(8);
        final l = cizimParcalari(t.editor.document.root.children).toList();
        expect(l, hasLength(2));
        final k = CizimParcasi.ilk(l[1]);
        expect((k.oran, k.aciklama), (.45, 'Şekil'));
        expect(l[1].path, [1]);
        await t.tap(kutu(k.kimlik));
        await t.ilerle(8);
        await t.aracSec('Tükenmez kalem').onError((_, _) async {});
        await geri(t);
        await t.runAsync(() => cizimYaz(d, id, k.kimlik, belge([4])));
        final asil = await t.runAsync(() => cizimKagitlari(d, 'a'));
        expect(asil!.single.ogeler, hasLength(1));
        await bitir(t);
      },
    );

    ekranda(
      'NC22',
      'Çizimin ikinci kâğıdına kaydırılıp Resim olarak paylaş’a basılır',
      'Paylaşılan resim ikinci kâğıttır, adı açıklamadan gelir',
      (t) async {
        final paylasilan = <String>[];
        final m = t.binding.defaultBinaryMessenger;
        final gecici = geciciKlasor();
        m
          ..setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => gecici.path,
          )
          ..setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/share'),
            (c) async {
              paylasilan.addAll(
                ((c.arguments as Map)['paths'] as List).cast<String>(),
              );
              return 'ok';
            },
          );
        await ac(
          t,
          [cizimNotu('a', aciklama: 'Şekil 1: Kuvvet')],
          cizimler: {
            'a': belge([1, 1], boyutlar: const [a4, Size(420, 210)]),
          },
        );
        await t.drag(kutu('a'), const Offset(-200, 0));
        await t.ilerle(6);
        // Kâğıtların boyu farklı: kutu yenisinin boyunu alır.
        expect(boy(t, 'a').height, closeTo(346 * .7 / 2, .5));
        await menu(t, 'a');
        await t.tap(dugme('Resim olarak paylaş'));
        await t.ilerle(20);
        expect(paylasilan.single, endsWith('Şekil 1 Kuvvet.png'));
        final b = File(paylasilan.single).readAsBytesSync();
        final v = ByteData.sublistView(b);
        expect((v.getUint32(16), v.getUint32(20)), (1820, 910));
        await bitir(t);
      },
    );

    ekranda(
      'NC23',
      'Kaydı kaybolmuş, içi silinmiş ve sonunda boş kâğıt kalan çizimler olan '
          'not açılır',
      'Kayıp olan “Boş çizim” der; içi silinen boş kâğıdıyla durur; sondaki '
          'boş kâğıt sayılmaz',
      (t) async {
        await ac(
          t,
          [
            cizimNotu('kayip', oran: .45),
            cizimNotu('bos', oran: .45),
            cizimNotu('sonu', oran: .45),
          ],
          cizimler: {
            'bos': belge([0, 0]),
            'sonu': belge([1, 0, 0]),
          },
        );
        expect(boy(t, 'kayip').height, closeTo(110, 4));
        final b = boy(t, 'bos');
        expect(b.height, closeTo(b.width * 594 / 420, .5));
        expect(find.text('Boş çizim'), findsNWidgets(2));
        expect(find.textContaining(' / '), findsNothing);
        await t.tap(kutu('kayip'));
        await t.ilerle(8);
        expect(find.byType(CizimSayfasi), findsOneWidget);
        await geri(t);
        await bitir(t);
      },
    );

    ekranda(
      'NC24',
      'İlk kâğıdı boş bırakılmış, 40 kâğıtlı çizim notta görünür, ekran '
          'okuyucuyla kâğıt değiştirilir',
      'Dolu olan ilk kâğıt gelir, noktalar taşmaz; okuyucu kaçıncı kâğıtta '
          'olduğunu söyler',
      (t) async {
        final s = t.ensureSemantics();
        await ac(
          t,
          [cizimNotu('a', oran: .45, aciklama: 'Defter')],
          cizimler: {
            'a': belge([0, 0, for (var i = 0; i < 38; i++) 1]),
          },
        );
        expect(find.text('3 / 40'), findsOneWidget);
        final n = t.getSemantics(find.bySemanticsLabel('Çizim, Defter'));
        expect(n.value, '3 / 40');
        expect(n.increasedValue, '4 / 40');
        t.semantics.performAction(
          find.semantics.byLabel('Çizim, Defter'),
          SemanticsAction.increase,
        );
        await t.ilerle(6);
        expect(find.text('4 / 40'), findsOneWidget);
        expect(t.takeException(), isNull);
        s.dispose();
        await bitir(t);
      },
    );

    ekranda(
      'NC25',
      'Çizime tam ekranda yeni kâğıtlar eklenip nota dönülür, sonra kâğıtlar '
          'silinir',
      'Noktalar hemen yenilenir; olmayan kâğıtta kalınmaz',
      (t) async {
        await ac(
          t,
          [cizimNotu('a')],
          cizimler: {
            'a': belge([1]),
          },
        );
        expect(find.textContaining(' / '), findsNothing);
        await t.runAsync(() => cizimYaz(d, id, 'a', belge([1, 1, 1])));
        await t.ilerle(6);
        expect(find.text('1 / 3'), findsOneWidget);
        await t.drag(kutu('a'), const Offset(-220, 0));
        await t.ilerle(4);
        await t.drag(kutu('a'), const Offset(-220, 0));
        await t.ilerle(4);
        expect(find.text('3 / 3'), findsOneWidget);
        await t.runAsync(() => cizimYaz(d, id, 'a', belge([1, 1])));
        await t.ilerle(6);
        expect(find.text('2 / 2'), findsOneWidget);
        await t.runAsync(() => cizimYaz(d, id, 'a', belge([1])));
        await t.ilerle(6);
        expect(find.textContaining(' / '), findsNothing);
        expect(t.takeException(), isNull);
        await bitir(t);
      },
    );

    ekranda(
      'NC26',
      'Yan yana çizimi olan notun eski haline sürüm geçmişinden bakılır',
      'İkisi de görünür ama açılmaz, menüsü çıkmaz',
      (t) async {
        await ac(
          t,
          [cizimNotu('a', yan: 'b', aciklama: 'Eski')],
          cizimler: {
            'a': belge([1, 1]),
            'b': belge([1]),
          },
        );
        await t.runAsync(
          () => d.sayfaKaydet(id, icerik: belgeYaz(belgeOku('yeni'))),
        );
        await t.tap(dugme('Menü').last);
        await t.pumpAndSettle();
        await t.tap(dugme('Sürüm geçmişi'));
        await t.ilerle(6);
        await t.tap(dugme(RegExp('Bugün, ')).first);
        await t.ilerle(8);
        expect(kutu('b').hitTestable(), findsOneWidget);
        await t.tap(kutu('b').hitTestable());
        await t.longPress(kutu('a').hitTestable(), warnIfMissed: false);
        await t.tap(find.text('Eski').hitTestable());
        await t.ilerle(6);
        expect(find.byType(CizimSayfasi), findsNothing);
        expect(dugme('Çizimi kaldır'), findsNothing);
        await t.drag(kutu('a').hitTestable(), const Offset(-120, 0));
        await t.ilerle(4);
        expect(find.text('2 / 2'), findsOneWidget);
        await bitir(t);
      },
    );

    ekranda(
      'NC27',
      'İçinde 40 çizim olan not baştan sona hızlı kaydırılır',
      'Hata çıkmaz, geri dönünce ilk çizim aynı yerdedir (not zıplamaz)',
      (t) async {
        await ac(
          t,
          [
            for (var i = 0; i < 20; i++) ...[
              cizimNotu('c$i', yan: i.isEven ? 'y$i' : null),
              paragraphNode(text: 'satır $i'),
            ],
          ],
          cizimler: {
            for (var i = 0; i < 20; i++) ...{
              'c$i': belge([1, 1]),
              'y$i': belge([2]),
            },
          },
        );
        final yer = t.getTopLeft(kutu('c0'));
        for (var i = 0; i < 12; i++) {
          await t.flingFrom(
            const Offset(195, 700),
            const Offset(0, -600),
            3000,
          );
          await t.ilerle(2);
        }
        expect(find.textContaining('satır 19', findRichText: true), findsOne);
        for (var i = 0; i < 14; i++) {
          await t.flingFrom(const Offset(195, 200), const Offset(0, 600), 3000);
          await t.ilerle(2);
        }
        await t.pumpAndSettle();
        expect(t.getTopLeft(kutu('c0')).dy, closeTo(yer.dy, 1));
        expect(t.takeException(), isNull);
        await bitir(t);
      },
    );

    ekranda(
      'NC32',
      'Telefonda yer kalmamışken çizim çoğaltılmak istenir, yer açılınca '
          'yeniden denenir',
      '“Kaydedilemedi” denir, notta ve kayıtta yarım kopya kalmaz; yer '
          'açılınca çoğalır',
      (t) async {
        await ac(
          t,
          [cizimNotu('a')],
          cizimler: {
            'a': belge([1]),
          },
        );
        late Database db;
        await t.runAsync(() async {
          db = await databaseFactoryFfiNoIsolate.openDatabase(
            d.yol,
            options: OpenDatabaseOptions(singleInstance: false),
          );
          await db.execute(
            'CREATE TRIGGER dolu BEFORE INSERT ON kagitlar '
            "BEGIN SELECT RAISE(FAIL, 'database or disk is full'); END",
          );
        });
        await menu(t, 'a');
        await t.tap(dugme('Çoğalt'));
        await t.ilerle(6);
        expect(find.textContaining('Kaydedilemedi'), findsOneWidget);
        expect(kimlikler(t.editor), ['a']);
        await t.runAsync(() async {
          expect(await db.query('cizimler'), hasLength(1));
          await db.execute('DROP TRIGGER dolu');
          await db.close();
        });
        await t.pump(const Duration(seconds: 8));
        await t.pumpAndSettle();
        await menu(t, 'a');
        await t.tap(dugme('Çoğalt'));
        await t.ilerle(6);
        expect(kimlikler(t.editor), hasLength(2));
        await bitir(t);
      },
    );

    for (final (i, (dil, tema, boyut)) in [
      ('ar', 'acik', telefon),
      ('ur', 'koyu', const Size(800, 1280)),
      ('de', 'acik', const Size(1280, 800)),
    ].indexed) {
      ekranda(
        'NC${28 + i}',
        '${Dil.values.byName(dil).ad} dilinde ${boyut.width.round()} '
            'birimlik ekranda yan yana iki çizim ve menü açılır',
        'Yazı yönüne göre sıralanır, taşma olmaz, menü o dildedir',
        (t) async {
          await ac(
            t,
            [cizimNotu('a', yan: 'b', aciklama: 'رسم Şekil'), cizimNotu('c')],
            cizimler: {
              'a': belge([1, 1]),
              'b': belge([1]),
              'c': belge([1]),
            },
            boyut: boyut,
            tema: tema,
            dil: dil,
          );
          final a = t.getCenter(kutu('a')).dx, b = t.getCenter(kutu('b')).dx;
          expect(a > b, Dil.simdi.sagdan);
          final en = boy(t, 'a').width * .8;
          await t.drag(kutu('a'), Offset(Dil.simdi.sagdan ? en : -en, 0));
          await t.ilerle(6);
          expect(find.text('2 / 2'), findsOneWidget);
          await Scrollable.ensureVisible(t.element(kutu('c')), alignment: .3);
          await t.pumpAndSettle();
          await menu(t, 'c');
          expect(dugme(Dil.simdi.metinler['Yanına çizim ekle']!), findsOne);
          expect(dugme(Dil.simdi.metinler['Tam@boyut']!), findsOne);
          expect(t.takeException(), isNull);
          await geri(t);
          await bitir(t);
        },
      );
    }

    ekranda(
      'NC31',
      'Menü açıkken çizim başka yerden silinir, sonra menüden boy ve '
          'açıklama seçilir',
      'Hata çıkmaz, başka bir parça değişmez',
      (t) async {
        await ac(
          t,
          [cizimNotu('a'), paragraphNode(text: 'kalan')],
          cizimler: {
            'a': belge([1]),
          },
        );
        await menu(t, 'a');
        final e = t.editor;
        await e.apply(e.transaction..deleteNode(ilk(t)));
        await t.pump();
        final once = belgeYaz(e.document);
        await t.tap(dugme('Küçük'), warnIfMissed: false);
        await t.pumpAndSettle();
        await t.tap(dugme('Çizimi kaldır'));
        await t.ilerle(6);
        expect(belgeYaz(e.document), once);
        expect(t.takeException(), isNull);
        await bitir(t);
      },
    );
  });

  group('aç kapa', () {
    List<(String, bool)> satirlar(EditorState e) => [
      for (final n in e.document.root.children)
        (n.delta!.toPlainText(), n.type == AcKapa.tur && AcKapa.kapaliMi(n)),
    ];
    Node kapali(String s, [List<Node> ic = const []]) => ic.fold(
      acKapaDugumu(yazi: Delta()..insert(s), kapali: true),
      (n, x) => n..insert(x),
    );
    void koy(EditorState e, Path p, [int yer = 0]) =>
        e.selection = Selection.collapsed(Position(path: p, offset: yer));

    senaryo(
      'YA01',
      '+ menüsünden aç kapa eklenir; altında satırları olan bir maddeden ve '
          'zaten açık duran bir aç kapadan yapılır',
      'Yenisi kapalı gelir; altı dolu olan açık kalır, var olan değişmez',
      () async {
        final e = ed([
          paragraphNode(text: 'yeni'),
          bulletedListNode(text: 'dolu')..insert(paragraphNode(text: 'iç')),
          acKapaDugumu(yazi: Delta()..insert('açık')),
        ]);
        for (var i = 0; i < 3; i++) {
          koy(e, [i]);
          await e.acKapaEkle();
        }
        expect(satirlar(e), [('yeni', true), ('dolu', false), ('açık', false)]);
        expect(
          {for (final n in e.document.root.children) n.type},
          {AcKapa.tur},
        );
      },
    );

    senaryo(
      'YA02',
      'Kapalı ve içi dolu listenin başlığında Enter’a sonda, ortada ve en '
          'başta basılır',
      'Sonda boş, ortada kalan yazıyla yeni kapalı liste altına gelir; başta '
          'boş liste üstüne gelir, başlık içindekilerden ayrılmaz',
      () async {
        for (final (yer, beklenen, imlec, dolu) in [
          (4, ['Konu', ''], [1], 0),
          (2, ['Ko', 'nu'], [1], 0),
          (0, ['', 'Konu'], [1], 1),
        ]) {
          final e = ed([
            kapali('Konu', [paragraphNode(text: 'iç')]),
          ]);
          koy(e, [0], yer);
          expect(await notYeniSatir.execute(e), isTrue);
          expect(satirlar(e), [for (final s in beklenen) (s, true)]);
          expect(e.selection!.start.path, imlec);
          expect(e.document.root.children[dolu].children, hasLength(1));
          e.undoManager.undo();
          await Future<void>.delayed(Duration.zero);
          expect(satirlar(e), [('Konu', true)]);
        }
      },
    );

    senaryo(
      'YA03',
      'Kapalı, içi dolu listenin altındaki satırın başında silme tuşuna '
          'basılır (yazılı, boş, altında satırları olan; iç içe iki kapalı '
          'liste)',
      'Yazı gizli satıra değil görünen başlığa eklenir, imleç görünür yerde '
          'kalır, içindekiler değişmez',
      () async {
        for (final (satir, baslik) in [
          (paragraphNode(text: ' ek'), 'Konu ek'),
          (paragraphNode(), 'Konu'),
          (
            paragraphNode(text: '!')..insert(paragraphNode(text: 'alt')),
            'Konu!',
          ),
        ]) {
          final ic = [
            kapali('içteki', [paragraphNode(text: 'en iç')]),
          ];
          final e = ed([kapali('Konu', ic), satir]);
          final once = belgeYaz(e.document);
          koy(e, [1]);
          expect(await AcKapaSilme().interceptDelete(_silme, e), isTrue);
          await Future<void>.delayed(Duration.zero);
          final n = e.document.root.children.first;
          expect(n.delta!.toPlainText(), baslik);
          expect(e.selection!.start, Position(path: [0], offset: 4));
          expect(metin(e), contains('en iç'));
          if (baslik.endsWith('!')) expect(satirlar(e).last.$1, 'alt');
          e.undoManager.undo();
          await Future<void>.delayed(Duration.zero);
          expect(belgeYaz(e.document), once);
        }
      },
    );

    senaryo(
      'YA04',
      'Silme tuşuna açık listenin, tablonun, çizimin altında; satırın '
          'ortasında; listenin içinde ve madde satırında basılır',
      'Bunlarda silme eskisi gibi çalışır',
      () async {
        for (final (l, yer, imlec) in [
          (
            [
              acKapaDugumu(yazi: Delta()..insert('açık'))
                ..insert(paragraphNode(text: 'iç')),
              paragraphNode(text: 'x'),
            ],
            [1],
            0,
          ),
          ([kapali('boş'), paragraphNode(text: 'x')], [1], 0),
          (
            [
              kapali('a', [paragraphNode(text: 'iç')]),
              paragraphNode(text: 'xy'),
            ],
            [1],
            1,
          ),
          (
            [
              kapali('a', [paragraphNode(text: 'iç')]),
              bulletedListNode(text: 'm'),
            ],
            [1],
            0,
          ),
          (
            [
              acKapaDugumu(yazi: Delta()..insert('d'))
                ..insert(paragraphNode(text: '1'))
                ..insert(paragraphNode(text: '2')),
            ],
            [0, 1],
            0,
          ),
          ([paragraphNode(text: 'ilk')], [0], 0),
        ]) {
          final e = ed(l);
          final once = belgeYaz(e.document);
          koy(e, yer, imlec);
          expect(await AcKapaSilme().interceptDelete(_silme, e), isFalse);
          expect(belgeYaz(e.document), once);
        }
      },
    );

    senaryo(
      'YA05',
      'İçine dokunulup hiçbir şey yazılmamış liste ile yazı, resim ya da alt '
          'liste olanlar yan yana',
      'Yalnız boş satır varsa ok gri kalır, bir şey varsa beyazdır',
      () async {
        expect(AcKapa.bosMu(kapali('a')), isTrue);
        expect(AcKapa.bosMu(kapali('a', [paragraphNode()])), isTrue);
        for (final n in [
          paragraphNode(text: 'x'),
          bulletedListNode(),
          cizimNotu('a'),
          paragraphNode()..insert(paragraphNode(text: 'y')),
        ]) {
          expect(AcKapa.bosMu(kapali('a', [n])), isFalse);
        }
      },
    );

    ekranda(
      'YA06',
      'Notta + menüsünden aç kapa eklenir, ad yazılır, Enter’a iki kez '
          'basılır, oka dokunulup içine yazılır, yazı silinir',
      'Kapalı ve gri “Aç kapa” ile gelir; Enter altına yenisini açar, boşken '
          'düz satıra döner; ok aşağı döner, yazınca beyazlaşır, silinince '
          'yine grileşir',
      (t) async {
        final d = (await t.runAsync(depoAc))!;
        await t.uygulamayiAc(d);
        await t.yeniNot();
        await t.imlec([0]);
        await t.tap(dugme('Ekle').last);
        t.klavye(0);
        await t.pumpAndSettle();
        await t.ensureVisible(dugme('Aç kapa listesi').last);
        await t.pumpAndSettle();
        await t.tap(dugme('Aç kapa listesi').last);
        t.klavye(280);
        await t.pumpAndSettle();
        final e = t.editor;
        Node n(int i) => e.document.root.children[i];
        expect(AcKapa.kapaliMi(n(0)), isTrue);
        expect(find.text('Aç kapa', findRichText: true), findsOneWidget);
        await e.insertTextAtCurrentSelection('Elektrik alanı');
        await t.pumpAndSettle();
        expect(find.text('Aç kapa', findRichText: true), findsNothing);
        await notYeniSatir.execute(e);
        await t.pumpAndSettle();
        expect(satirlar(e), [('Elektrik alanı', true), ('', true)]);
        await notYeniSatir.execute(e);
        await t.pumpAndSettle();
        expect(n(1).type, ParagraphBlockKeys.type);

        Color ok() => t
            .widget<Simge>(
              find.byWidgetPredicate((w) => w is Simge && w.veri == S.ucgen),
            )
            .renk!;
        final gri = ok();
        await t.tap(
          find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label == 'Aç',
          ),
        );
        await t.pumpAndSettle();
        expect(AcKapa.kapaliMi(n(0)), isFalse);
        expect(find.text(AcKapa.bosYazisi), findsOneWidget);
        expect(ok(), gri);
        await t.tap(find.text(AcKapa.bosYazisi));
        await t.pumpAndSettle();
        expect(e.selection!.start.path, [0, 0]);
        expect(ok(), gri);
        await e.insertTextAtCurrentSelection('kuvvet');
        await t.pumpAndSettle();
        expect(ok(), isNot(gri));
        await e.deleteSelection(
          Selection.single(path: [0, 0], startOffset: 0, endOffset: 6),
        );
        await t.pumpAndSettle();
        expect(ok(), gri);
        await t.pump(const Duration(seconds: 1));
        await t.bekle(200);
        await t.pumpWidget(const SizedBox());
        await t.bekle();
        await t.runAsync(d.kapat);
      },
    );

    for (final (no, tus) in [('YA07', true), ('YA08', false)]) {
      ekranda(
        no,
        'Kapalı ve dolu listenin altındaki satırın başında '
            '${tus ? 'bağlı klavyenin' : 'ekran klavyesinin'} silme tuşuna '
            'basılır',
        'Satır başlığa eklenir, gizli satır değişmez',
        (t) async {
          final d = (await t.runAsync(depoAc))!;
          await t.runAsync(() async {
            final b = Document.blank()
              ..insert(
                [0],
                [
                  kapali('Konu', [paragraphNode(text: 'gizli')]),
                  paragraphNode(text: 'ek'),
                ],
              );
            await d.sayfaEkle(
              SayfaTuru.not,
              baslik: 'Silme',
              icerik: belgeYaz(b),
            );
          });
          await t.uygulamayiAc(d);
          await t.tap(find.text('Silme').first);
          await t.ilerle(6);
          await t.imlec([1]);
          if (tus) {
            await t.sendKeyEvent(LogicalKeyboardKey.backspace);
          } else {
            // Editör satırın önüne bir boşluk koyar; klavye onu siler.
            final v = TextEditingValue.fromJSON(t.testTextInput.editingState!);
            t.testTextInput.updateEditingValue(
              TextEditingValue(
                text: v.text.substring(1),
                selection: const TextSelection.collapsed(offset: 0),
              ),
            );
          }
          await t.pumpAndSettle();
          expect(metin(t.editor), '▸ Konuek\n  gizli');
          await t.pump(const Duration(seconds: 1));
          await t.bekle(200);
          await t.pumpWidget(const SizedBox());
          await t.bekle();
          await t.runAsync(d.kapat);
        },
      );
    }
  });
}

const _silme = TextEditingDeltaDeletion(
  oldText: ' ',
  deletedRange: TextRange(start: 0, end: 1),
  selection: TextSelection.collapsed(offset: 0),
  composing: TextRange.empty,
);
