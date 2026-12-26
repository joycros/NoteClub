import 'dart:convert';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/murekkep.dart';
import 'package:noteclub/notlar/not_sayfasi.dart';
import 'package:noteclub/ornek/ornek_cizimi.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/uygulama.dart';
import 'package:noteclub/veri/depo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

export 'package:noteclub/veri/depo.dart';
export 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show OpenDatabaseOptions, databaseFactoryFfiNoIsolate;

const telefon = Size(390, 844);

Future<void> yaziTipleriniYukle() async {
  Future<void> yukle(String aile, List<String> dosyalar) async {
    final l = FontLoader(aile);
    for (final d in dosyalar) {
      final b = File('assets/fonts/$d.ttf').readAsBytesSync();
      l.addFont(Future.value(ByteData.sublistView(b)));
    }
    await l.load();
  }

  await yukle('Baloo2', ['Baloo2-600', 'Baloo2-700']);
  await yukle('Inter', [
    'Inter-400',
    'Inter-500',
    'Inter-600',
    'Inter-700',
    'InterItalic-400',
    'InterItalic-700',
  ]);
}

/// Her denemeye kendi boş klasörü.
Directory geciciKlasor() {
  final k = Directory.systemTemp.createTempSync('noteclub_');
  addTearDown(() {
    if (k.existsSync()) k.deleteSync(recursive: true);
  });
  return k;
}

File geciciDosya([String ad = 'a.png']) => File('${geciciKlasor().path}/$ad');

Future<Depo> depoAc([Directory? klasor]) {
  sqfliteFfiInit();
  return Depo.ac(
    databaseFactoryFfiNoIsolate,
    '${(klasor ?? geciciKlasor()).path}/noteclub.db',
  );
}

/// Çizimi, çizim sayfasının yazdığı gibi bütünüyle yazar.
Future<void> cizimYaz(Depo d, String sayfaId, String id, CizimBelgesi b) =>
    d.cizimKaydet(
      id,
      sayfaId: sayfaId,
      yapi: b.yapi(),
      degisen: {for (final x in b.sayfalar) x.id: ogeleriYaz(x.ogeler)},
      kalan: [for (final x in b.sayfalar) x.id],
    );

/// Örnek notlardaki hazır çizimler.
OrnekCizimi ornekCizer({bool koyu = true}) {
  final m =
      jsonDecode(File('assets/ornek/el_yazisi.json').readAsStringSync()) as Map;
  return OrnekCizimi({
    for (final k in ['ortak', 'tr'])
      for (final e in (m[k] as Map).entries)
        e.key as String: [
          for (final s in e.value as List) (s as List).cast<num>(),
        ],
  }, koyu ? KagitRengi.koyu : KagitRengi.beyaz);
}

/// Etiketiyle düğme bulur.
Finder dugme(Pattern etiket) => find.byWidgetPredicate(
  (w) =>
      w is Dokun &&
      (etiket is String
          ? w.etiket == etiket
          : (w.etiket ?? '').contains(etiket)),
);

extension Kolaylik on WidgetTester {
  /// Uygulamayı verilen ekran boyutunda, çentikli bir telefon gibi açar.
  Future<void> uygulamayiAc(
    Depo depo, {
    Size boyut = telefon,
    double oran = 2,
    double ust = 40,
    double alt = 0,
  }) async {
    view.devicePixelRatio = oran;
    view.physicalSize = boyut * oran;
    view.padding = FakeViewPadding(top: ust * oran, bottom: alt * oran);
    view.viewPadding = FakeViewPadding(top: ust * oran, bottom: alt * oran);
    addTearDown(view.reset);
    await pumpWidget(NoteclubUygulamasi(depo: depo));
    await pumpAndSettle();
  }

  /// Saniye sayan ekranda durulması beklenmez.
  Future<void> uygulamayiAcBeklemeden(Depo depo) async {
    await pumpWidget(NoteclubUygulamasi(depo: depo));
    await pump(const Duration(milliseconds: 300));
  }

  Future<void> basligaYaz(String metin) async {
    await enterText(
      find
          .descendant(
            of: find.byType(NotSayfasi).last,
            matching: find.byType(EditableText),
          )
          .first,
      metin,
    );
    await pump();
  }

  /// + menüsünden yeni not açar; [klasor] verilirse önce ona girer.
  Future<void> yeniNot([String? klasor]) async {
    await tap(dugme('Ekle'));
    await pumpAndSettle();
    await tap(dugme('Not'));
    await pumpAndSettle();
    if (klasor != null) {
      await tap(dugme(RegExp('^$klasor, ')));
      await pumpAndSettle();
    }
    await tap(dugme('Buraya ekle'));
    await bekle();
    await bekle();
  }

  /// Çizimde aracı seçer; şerit gerekirse yana kayar.
  Future<void> aracSec(String ad) async {
    if (dugme(ad).hitTestable().evaluate().isEmpty) {
      await ensureVisible(dugme(ad));
      await pumpAndSettle();
    }
    await tap(dugme(ad));
    await pumpAndSettle();
  }

  /// "Silinsin mi?" sorusuna Sil der.
  Future<void> silmeyiOnayla() async {
    await ilerle(3);
    expect(find.textContaining('silinsin mi?'), findsOneWidget);
    await tap(dugme('Sil').last);
  }

  void klavye(double yukseklik) {
    view.viewInsets = FakeViewPadding(
      bottom: yukseklik * view.devicePixelRatio,
    );
  }

  /// Gerçek zamanda çalışan kayıt işlerinin bitmesini bekler.
  Future<void> bekle([int ms = 60]) async {
    await runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await pumpAndSettle();
  }

  /// Kayıt sürerken ekran hep yenilenir; durulması beklenmez.
  Future<void> ilerle([int kez = 6]) async {
    for (var i = 0; i < kez; i++) {
      await runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await pump(const Duration(milliseconds: 130));
    }
  }

  /// Aranan şey görünene kadar bekler.
  Future<void> gorun(Finder f, [int enCok = 80]) async {
    for (var i = 0; i < enCok && f.evaluate().isEmpty; i++) {
      await ilerle(1);
    }
    expect(f, findsWidgets);
  }

  EditorState get editor =>
      widget<AppFlowyEditor>(find.byType(AppFlowyEditor)).editorState;

  /// İmleci koyar ve klavyeyi açılmış gibi gösterir.
  Future<void> imlec(Path yol, [int yer = 0, int? son]) async {
    klavye(280);
    editor.updateSelectionWithReason(
      son == null
          ? Selection.collapsed(Position(path: yol, offset: yer))
          : Selection.single(path: yol, startOffset: yer, endOffset: son),
      reason: SelectionUpdateReason.uiEvent,
    );
    await pumpAndSettle();
  }

  Future<void> cek(String ad) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('cikti/$ad.png'),
    );
  }
}
