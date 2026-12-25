import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kimlik.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/not_paylas.dart';
import 'package:noteclub/notlar/not_pdf.dart';
import 'package:noteclub/resim/resim_icerigi.dart';
import 'package:noteclub/ses/ses_icerigi.dart';
import 'package:noteclub/veri/ileri_uyum.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'senaryo.dart';

/// Daha yeni bir sürümün yazdığı not: tanınmayan bir parça, tanınan parçada
/// tanınmayan bir özellik.
String yeniNot() => jsonEncode({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {
              'insert': 'Üst satır',
              'attributes': {'yeni_bicim': 7},
            },
          ],
          'yeni_ozellik': 'dursun',
        },
      },
      {
        'type': 'anket',
        'data': {
          'soru': 'Çay mı kahve mi?',
          'secenekler': ['çay', 'kahve'],
        },
        'children': [
          {
            'type': 'anket_satiri',
            'data': {'oy': 3},
          },
        ],
      },
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': 'Alt satır'},
          ],
        },
      },
    ],
  },
});

const uyari = 'Bu parça daha yeni bir sürümden. Burada görünmez ama silinmez.';

Future<void> yabanciSayfaKoy(Directory k, String id, {String? klasorId}) async {
  final db = await databaseFactoryFfiNoIsolate.openDatabase(
    '${k.path}/noteclub.db',
    options: OpenDatabaseOptions(singleInstance: false),
  );
  final a = (await db.query('alanlar', limit: 1)).first['id'];
  await db.insert('sayfalar', {
    'id': id,
    'alan_id': a,
    'klasor_id': klasorId,
    'tur': 'pano',
    'baslik': 'Yeni tür sayfa',
    'icerik': '{"pano":[1,2,3]}',
    'ozet': '',
    'ek': '{"x":1}',
    'olusturma': 1,
    'degisme': 1,
  });
  await db.close();
}

void main() {
  setUpAll(yaziTipleriniYukle);

  ekranda(
    'IU01',
    'Daha yeni bir sürümde yazılmış, bilinmeyen parçası olan not açılır, '
        'altına yazılır, kapatılır',
    'Parçanın yerinde kısa bir açıklama durur; kayıtta parça, içi ve '
        'bilinmeyen biçimler aynen kalır',
    (t) async {
      final d = (await t.runAsync(depoAc))!;
      final s = (await t.runAsync(
        () => d.sayfaEkle(SayfaTuru.not, baslik: 'Yeni', icerik: yeniNot()),
      ))!;
      await t.uygulamayiAc(d);
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.tap(find.text('Yeni').last);
      await t.bekle();
      expect(find.text(uyari), findsOneWidget);
      await t.imlec([2], 9);
      await t.editor.insertTextAtCurrentSelection(' daha');
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.bekle(200);
      final o = jsonDecode((await t.runAsync(() => d.icerikOku(s.id)))!) as Map;
      final c = (o['document'] as Map)['children'] as List;
      final eski = ((jsonDecode(yeniNot()) as Map)['document'] as Map);
      expect(c[1], (eski['children'] as List)[1]);
      expect(
        (c[0] as Map)['data'],
        ((eski['children'] as List)[0] as Map)['data'],
      );
      expect(jsonEncode(c[2]), contains('Alt satır daha'));
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    'IU02',
    'Bilinmeyen parçası olan not düz yazı ve PDF olarak paylaşılır',
    'Çökmez; tanınan satırların hepsi çıkar',
    () async {
      final b = belgeOku(yeniNot());
      expect(belgeMetni(b), contains('Üst satır'));
      expect(belgeMetni(b), contains('Alt satır'));
      expect(belgeOzeti(b), 'Üst satır\nAlt satır');
      final d = await depoAc();
      final p = await notPdf(depo: d, baslik: 'Yeni', belge: b);
      expect(p.length, greaterThan(1000));
      await d.kapat();
    },
  );

  ekranda(
    'IU03',
    'Daha yeni sürümün bilinmeyen sayfa türüne listeden dokunulur',
    'Sayfa açılmaz, kısa bir açıklama çıkar, içeriği değişmez',
    (t) async {
      final k = geciciKlasor();
      final d = (await t.runAsync(() async {
        await (await depoAc(k)).kapat();
        await yabanciSayfaKoy(k, 'p1');
        return depoAc(k);
      }))!;
      expect(d.sayfa('p1')!.yabanci, isTrue);
      await t.uygulamayiAc(d);
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.tap(find.text('Yeni tür sayfa').last);
      await t.bekle();
      expect(find.textContaining('daha yeni bir $uygulamaAdi'), findsOneWidget);
      expect(find.byType(EditableText), findsNothing);
      expect(await t.runAsync(() => d.icerikOku('p1')), '{"pano":[1,2,3]}');
      await t.pump(const Duration(seconds: 10));
      await t.pumpAndSettle();
      await t.runAsync(d.kapat);
    },
  );

  senaryo(
    'IU04',
    'Bilinmeyen türdeki sayfa kopyalanır, klasöre taşınır, çöpe atılıp geri '
        'getirilir, uygulama kapanıp açılır',
    'Türü ve içeriği her adımda aynı kalır',
    () async {
      final k = geciciKlasor();
      await (await depoAc(k)).kapat();
      await yabanciSayfaKoy(k, 'p1');
      var d = await depoAc(k);
      final f = await d.klasorEkle('F');
      final y = await d.kopyala(const Secim(sayfalar: {'p1'}));
      await d.tasi(y, klasorId: f.id);
      await d.sil(y);
      await d.geriGetir(y);
      await d.kapat();
      d = await depoAc(k);
      for (final id in ['p1', y.sayfalar.first]) {
        expect(d.sayfa(id)!.yabanci, isTrue);
        expect(await d.icerikOku(id), '{"pano":[1,2,3]}');
      }
      expect(d.sayfa(y.sayfalar.first)!.klasorId, f.id);
      await d.kapat();
    },
  );

  senaryo(
    'IU05',
    'Yeni sürümün resim sayfasında burada bir açıklama yazılır, bir resim '
        'silinir',
    'Kalan resmin ve sayfanın bilinmeyen bilgileri durur, silineninki gider',
    () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(
        SayfaTuru.resim,
        icerik: jsonEncode({
          'v': 3,
          'duzen': 'mozaik',
          'resimler': [
            for (final i in ['a', 'b'])
              {'id': i, 'dosya': '$i.jpg', 'en': 4, 'boy': 3, 'filtre': i},
          ],
        }),
      );
      final r = await d.resimOku(s.id);
      await d.resimYaz(s.id, r.aciklamaYaz('a', 'deniz').sil('b'));
      final o = jsonDecode(await d.icerikOku(s.id)) as Map;
      expect(o['duzen'], 'mozaik');
      expect(o['resimler'], hasLength(1));
      expect((o['resimler'] as List).first, containsPair('filtre', 'a'));
      expect((o['resimler'] as List).first, containsPair('aciklama', 'deniz'));
      await d.kapat();
    },
  );

  senaryo(
    'IU06',
    'Yeni sürümün ses sayfasına burada not ve işaret eklenir',
    'Sayfanın ve eski notun bilinmeyen bilgileri durur',
    () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(
        SayfaTuru.ses,
        icerik: jsonEncode({
          'v': 2,
          'dosya': 'a.m4a',
          'sure': 60000,
          'dokum': 'konuşma yazısı',
          'notlar': [
            {'id': 'n1', 'an': 5, 'metin': 'ilk', 'renk': 'mavi'},
          ],
        }),
      );
      await d.sesDegistir(
        s.id,
        (i) => i
            .notEkle(SesNotu.yeni(const Duration(seconds: 9), 'iki'))
            .isaretle(const Duration(seconds: 3)),
      );
      final o = jsonDecode(await d.icerikOku(s.id)) as Map;
      expect(o['dokum'], 'konuşma yazısı');
      expect(o['notlar'], hasLength(2));
      expect((o['notlar'] as List).first, containsPair('renk', 'mavi'));
      expect(o['isaretler'], [3000]);
      await d.kapat();
    },
  );

  senaryo(
    'IU07',
    'Yeni sürümün kâğıt deseni ve sayfa bilgisi olan çizimine burada bir '
        'çizgi eklenir',
    'Desen burada düz görünür ama kayıtta adı ve diğer bilgiler durur',
    () async {
      final d = await depoAc();
      final s = await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Ç');
      final yapi =
          jsonDecode(CizimBelgesi([CizimSayfa(id: 'a')]).yapi())
              as Map<String, Object?>;
      final ilk = (yapi['sayfalar']! as List).first as Map<String, Object?>;
      (ilk['k']! as Map)['d'] = 'altigen';
      ilk['katmanlar'] = 2;
      yapi['tema'] = 'defter';
      await d.cizimKaydet(
        s.id,
        sayfaId: s.id,
        yapi: jsonEncode(yapi),
        degisen: {'a': Uint8List(0)},
        kalan: ['a'],
      );
      final k = (await d.cizimOku(s.id))!;
      final b = CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit());
      expect(b.sayfalar.first.kagit.desen, KagitDeseni.duz);
      await d.cizimKaydet(
        s.id,
        sayfaId: s.id,
        yapi: b.yapi(),
        degisen: {'a': ogeleriYaz(b.sayfalar.first.ogeler)},
        kalan: ['a'],
      );
      final o = jsonDecode((await d.cizimOku(s.id))!.yapi) as Map;
      expect(o['tema'], 'defter');
      final y = (o['sayfalar'] as List).first as Map;
      expect(y['katmanlar'], 2);
      expect((y['k'] as Map)['d'], 'altigen');
      await d.kapat();
    },
  );

  senaryo(
    'IU08',
    'Bilinmeyen desenli kâğıda burada başka desen seçilir',
    'Yeni seçim geçerli olur, eski ad geri gelmez',
    () async {
      expect(
        jsonDecode(
          bilinmeyeniKoru(
            '{"sayfalar":[{"id":"a","k":{"d":"altigen"}}]}',
            '{"sayfalar":[{"id":"a","k":{"d":"kareli"}}]}',
          ),
        ),
        {
          'sayfalar': [
            {
              'id': 'a',
              'k': {'d': 'kareli'},
            },
          ],
        },
      );
    },
  );

  senaryo(
    'IU09',
    'Kayıt bozuksa ya da bilinen bir bilgi burada kaldırıldıysa kaydedilir',
    'Yeni kayıt olduğu gibi yazılır, kaldırılan bilgi geri gelmez',
    () async {
      expect(bilinmeyeniKoru('{bozuk', '{"v":1}'), '{"v":1}');
      expect(bilinmeyeniKoru(null, '{"v":1}'), '{"v":1}');
      expect(bilinmeyeniKoru('{"v":1,"ham":"x"}', '{"v":1}'), '{"v":1}');
      expect(ekiKoru({'ham': 'x', 'yeni': 1}, {'sure': 2}), {
        'yeni': 1,
        'sure': 2,
      });
    },
  );
}
