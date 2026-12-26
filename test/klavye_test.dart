import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/not_panelleri.dart';
import 'package:noteclub/notlar/not_seridi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/notlar/parcalar/tablo_parcasi.dart';

import 'yardimci.dart';

/// Gerçek telefon klavyesi gibi davranır: uygulama klavyeyi isteyince
/// yükselir, bırakınca iner; ekran boşluğunu kare kare değiştirir.
class SahteKlavye {
  SahteKlavye(this.t, this.acilis);

  final WidgetTester t;

  /// Açılırken art arda bildirilen yükseklikler.
  final List<double> acilis;

  static const inis = <double>[250, 180, 110, 50, 0];

  /// Android'in olağan klavyesi.
  static const olagan = <double>[20, 90, 170, 240, 280];

  /// Samsung: önce bir an son boyunu, sonra sıfırı söyler, sonra yükselir.
  static const samsungTam = <double>[280, 0, 0, 0, 40, 130, 210, 280];

  /// Samsung: yükselmeye başlar, bir an kapandı der, yeniden yükselir.
  static const samsungAz = <double>[30, 0, 0, 60, 150, 280];

  bool _istenen = false;
  final _sira = <double>[];
  int kapanma = 0;

  Future<void> kare([int kez = 1]) async {
    for (var i = 0; i < kez; i++) {
      final v = t.testTextInput.isVisible;
      if (v != _istenen) {
        _istenen = v;
        if (!v) kapanma++;
        _sira
          ..clear()
          ..addAll(v ? acilis : inis);
      }
      if (_sira.isNotEmpty) t.klavye(_sira.removeAt(0));
      await t.pump(const Duration(milliseconds: 33));
    }
  }

  /// Kullanıcı geri tuşuyla kapatır; uygulamaya yalnız boşluk değişir.
  Future<void> geriTusu() async {
    for (final h in inis) {
      t.klavye(h);
      await t.pump(const Duration(milliseconds: 33));
    }
  }
}

/// Klavyeyi yalnız uygulamanın istekleriyle açıp kapatır; [yutar] ise
/// Android gibi, inmekte olan klavye için gelen isteği dikkate almaz.
class IstekliKlavye {
  IstekliKlavye(this.t, {required this.yutar, this.inmez = 0});

  /// Bu kadar "kapan" isteği dikkate alınmaz.
  int inmez;

  final WidgetTester t;
  final bool yutar;
  static const tam = 280.0;

  double boy = 0;
  int _yon = 0;
  int _okunan = 0;

  void _istekler() {
    final l = t.testTextInput.log;
    if (_okunan > l.length) _okunan = 0;
    for (final c in l.skip(_okunan)) {
      if (c.method == 'TextInput.show' && (boy < tam || _yon < 0)) {
        if (_yon >= 0 || !yutar) _yon = 1;
      } else if (c.method == 'TextInput.hide') {
        if (boy == 0 && _yon <= 0) continue;
        inmez > 0 ? inmez-- : _yon = -1;
      }
    }
    _okunan = l.length;
  }

  Future<void> kare([int kez = 1]) async {
    for (var i = 0; i < kez; i++) {
      _istekler();
      if (_yon != 0) {
        boy = (boy + _yon * 70).clamp(0, tam);
        t.klavye(boy);
        if (boy == 0 || boy == tam) _yon = 0;
      }
      await t.pump(const Duration(milliseconds: 33));
    }
  }

  /// Sistem klavyeyi kendisi indirir, uygulamaya yalnız boyu bildirilir.
  void geriTusu() => _yon = -1;
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final yutar in [false, true]) {
    final ne = yutar ? 'telefon isteği yutar' : 'telefon isteği alır';
    for (final yer in ['aynı yer', 'başka yer', 'başlık']) {
      testWidgets('Klavye inerken dokununca geri gelir ($yer, $ne)', (t) async {
        final d = (await t.runAsync(depoAc))!;
        await t.uygulamayiAc(d);
        await t.yeniNot();
        final e = t.editor;
        await e.apply(
          e.transaction..insertNodes(
            [0],
            [
              paragraphNode(text: 'Birinci satır'),
              paragraphNode(text: 'İkinci satır'),
            ],
          ),
        );
        e.selection = null;
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        final k = IstekliKlavye(t, yutar: yutar);
        await k.kare(2);
        final ilk = yer == 'başlık'
            ? find.byType(EditableText).last
            : find.textContaining('İkinci satır', findRichText: true);
        // Geri tuşundan sonraki her karede bir kez; 4. karede kapanmıştır.
        for (var n = 0; n < 10; n++) {
          await t.tap(ilk);
          await k.kare(30);
          expect(k.boy, IstekliKlavye.tam, reason: '$n: ilk dokunuş');
          k.geriTusu();
          await k.kare(n);
          yer == 'başka yer'
              ? await t.tapAt(t.getTopLeft(ilk) + const Offset(4, 12))
              : await t.tap(ilk);
          await k.kare(60);
          expect(k.boy, IstekliKlavye.tam, reason: '$n. karede dokununca');
          if (yer != 'başlık') expect(e.selection, isNotNull);
          // Bir daha dokunulmazsa kapalı kalır.
          k.geriTusu();
          await k.kare(120);
          expect(k.boy, 0.0, reason: '$n: klavye kendiliğinden geldi');
          expect(find.byType(NotSeridi), findsNothing);
        }
        await t.pumpWidget(const SizedBox());
        await t.runAsync(d.kapat);
      });
    }
  }

  testWidgets('Öneri satırı kapanınca dokunup geri tuşuna basınca klavye '
      'kapalı kalır', (t) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await t.yeniNot();
    await t.enterText(find.byType(EditableText).last, 'Optik');
    await t.imlec([0]);
    final k = IstekliKlavye(t, yutar: true);
    await k.kare(30);
    // Klavyenin boyu biraz kısalır ama klavye açık durur.
    t.klavye(k.boy = 240);
    await k.kare(30);
    await t.imlec([0]);
    await k.kare(10);
    k.geriTusu();
    await k.kare(120);
    expect(k.boy, 0);
    expect(t.editor.selection, isNull);
    await t.pumpWidget(const SizedBox());
    await t.runAsync(d.kapat);
  });

  Future<EditorState> ac(WidgetTester t, List<Node> parcalar) async {
    final d = (await t.runAsync(depoAc))!;
    await t.uygulamayiAc(d);
    await t.yeniNot();
    // Not ilk açıldığında klavye istenmiş olabilir; temiz başlansın.
    final e = t.editor;
    if (parcalar.isNotEmpty) {
      final s = e.transaction
        ..insertNodes([0], parcalar)
        ..deleteNode(e.document.root.children.first);
      await e.apply(s);
    }
    e.selection = null;
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    return e;
  }

  void acikMi(WidgetTester t, EditorState e, String neden) {
    expect(e.selection, isNotNull, reason: '$neden: imleç kayboldu');
    expect(t.testTextInput.isVisible, isTrue, reason: '$neden: klavye kapandı');
    expect(find.byType(NotSeridi), findsOneWidget, reason: neden);
  }

  const klavyeler = {
    'olağan': SahteKlavye.olagan,
    'Samsung, önce tam boy': SahteKlavye.samsungTam,
    'Samsung, önce az': SahteKlavye.samsungAz,
  };

  final notlar = <String, List<Node> Function()>{
    'boş not': () => [],
    'kısa not': () => [
      paragraphNode(text: 'Bir satır'),
      paragraphNode(text: 'İkinci satır'),
    ],
    'aç kapayla biten not': () => [
      paragraphNode(text: 'Üst'),
      Node(
        type: AcKapa.tur,
        attributes: {'delta': (Delta()..insert('Liste')).toJson()},
      ),
    ],
    'tabloyla biten not': () => [
      paragraphNode(text: 'Üst'),
      tabloDugumu(satir: 2),
    ],
  };

  for (final MapEntry(key: kad, value: acilis) in klavyeler.entries) {
    for (final MapEntry(key: nad, value: not) in notlar.entries) {
      testWidgets('Boşluğa dokununca klavye açık kalır ($kad, $nad)', (
        t,
      ) async {
        final e = await ac(t, not());
        final k = SahteKlavye(t, acilis);
        for (final y in [330.0, 480.0, 640.0, 800.0]) {
          await t.tapAt(Offset(200, y));
          await k.kare(60);
          acikMi(t, e, '$nad, $y');
          // Klavye açıkken aynı yere yeniden dokunulur.
          await t.tapAt(Offset(200, y.clamp(0, 480)));
          await k.kare(60);
          acikMi(t, e, '$nad, $y ikinci');
          expect(k.kapanma, 0, reason: '$nad, $y: klavye açılıp kapandı');
          // Geri tuşuyla kapatınca gerçekten kapanır.
          await k.geriTusu();
          await k.kare(40);
          expect(e.selection, isNull, reason: 'geri tuşu');
          k.kapanma = 0;
        }
        final sayi = e.document.root.children.length;
        expect(sayi, lessThanOrEqualTo((not().length) + 2));
      });
    }

    testWidgets('Arka arkaya hızlı dokununca klavye sonunda açıktır ($kad)', (
      t,
    ) async {
      final e = await ac(t, []);
      final k = SahteKlavye(t, acilis);
      for (var i = 0; i < 14; i++) {
        await t.tapAt(Offset(200, const [330.0, 500.0, 700.0, 810.0][i % 4]));
        await k.kare(const [2, 5, 9, 13][i % 4]);
      }
      await k.kare(60);
      acikMi(t, e, 'hızlı');
      expect(k.kapanma, 0);
    });

    testWidgets('Klavye inerken dokununca yeniden açılır ($kad)', (t) async {
      final e = await ac(t, [paragraphNode(text: 'Yazı')]);
      final k = SahteKlavye(t, acilis);
      await t.tapAt(const Offset(200, 500));
      await k.kare(40);
      acikMi(t, e, 'ilk');
      for (var n = 1; n < 5; n++) {
        for (final h in SahteKlavye.inis.take(n)) {
          t.klavye(h);
          await t.pump(const Duration(milliseconds: 33));
        }
        await t.tapAt(const Offset(200, 500));
        // Sistem inişi bitirir, sonra istek üzerine yeniden yükseltir.
        for (final h in [...SahteKlavye.inis.skip(n), ...acilis]) {
          t.klavye(h);
          await t.pump(const Duration(milliseconds: 33));
        }
        await k.kare(50);
        acikMi(t, e, '$n. karede');
      }
    });

    testWidgets('Başlıktan yazıya geçince klavye açık kalır ($kad)', (t) async {
      final e = await ac(t, []);
      final k = SahteKlavye(t, acilis);
      await t.tap(find.byType(TextField).first);
      await k.kare(40);
      expect(t.testTextInput.isVisible, isTrue);
      await t.tapAt(const Offset(200, 420));
      await k.kare(60);
      acikMi(t, e, 'başlıktan');
    });

    testWidgets('Yeni notun başlığı ilk açılışta odakta kalır ($kad)', (
      t,
    ) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d);
      await t.yeniNot();
      final k = SahteKlavye(t, acilis);
      await k.kare(60);
      expect(t.testTextInput.isVisible, isTrue);
      expect(k.kapanma, 0);
      await k.geriTusu();
      await k.kare(60);
      expect(
        FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()),
      );
      expect(t.testTextInput.isVisible, isFalse);
    });
  }

  for (final baslikta in [true, false]) {
    testWidgets('Bağlı klavyede yazınca ekrandaki klavye iner, imleç kalır '
        '(${baslikta ? 'başlık' : 'yazı'})', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: const Size(1280, 800));
      await t.yeniNot();
      final k = SahteKlavye(t, SahteKlavye.olagan);
      await k.kare(40);
      if (!baslikta) {
        await t.tapAt(const Offset(500, 420));
        await k.kare(60);
      }
      // İlk harfle birlikte Android ekrandaki klavyeyi kendisi indirir.
      await t.sendKeyDownEvent(LogicalKeyboardKey.keyK, character: 'k');
      await t.sendKeyUpEvent(LogicalKeyboardKey.keyK);
      await k.geriTusu();
      await k.kare(80);
      expect(t.testTextInput.hasAnyClients, isTrue, reason: 'imleç kayboldu');
      expect(k.kapanma, 0);
      if (!baslikta) expect(t.editor.selection, isNotNull);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
    });
  }

  // Kutu açılırken klavye daha yoldadır ve "kapan" istekleri yutulur.
  for (final ad in ['Ekle', 'Yazı boyu']) {
    for (final (inmez, kutuKalir) in [(0, true), (2, true), (99, false)]) {
      testWidgets('$ad kutusu klavyenin altında kalmaz '
          '($inmez istek yutulur)', (t) async {
        await ac(t, notlar['kısa not']!());
        final k = IstekliKlavye(t, yutar: true, inmez: inmez);
        await k.kare(2);
        await t.tap(find.textContaining('İkinci satır', findRichText: true));
        await k.kare(2);
        await t.tap(dugme(ad).last);
        // İstek yoldayken klavye yine de yükselir.
        k._yon = 1;
        await k.kare(150);
        final kutu = find.byType(ad == 'Ekle' ? EklePaneli : YaziPaneli);
        expect(kutu, kutuKalir ? findsOne : findsNothing);
        expect(k.boy, kutuKalir ? 0.0 : IstekliKlavye.tam);
        if (kutuKalir) return;
        // Klavye kaldıysa yazıya bağlıdır.
        expect(t.testTextInput.hasAnyClients, isTrue);
        expect(find.byType(NotSeridi), findsOne);
      });
    }

    testWidgets('$ad açılıp klavye inerken yazıya dokununca klavye gelir', (
      t,
    ) async {
      await ac(t, notlar['kısa not']!());
      for (var n = 0; n < 8; n++) {
        final k = IstekliKlavye(t, yutar: n.isEven);
        await k.kare(2);
        final yazi = find.textContaining('İkinci satır', findRichText: true);
        await t.tap(yazi);
        await k.kare(40);
        expect(k.boy, IstekliKlavye.tam);
        await t.tap(dugme(ad).last);
        await k.kare(n ~/ 2 + 1);
        await t.tap(yazi);
        await k.kare(80);
        expect(k.boy, IstekliKlavye.tam, reason: '$n');
        expect(
          find.byType(ad == 'Ekle' ? EklePaneli : YaziPaneli),
          findsNothing,
        );
        k.geriTusu();
        await k.kare(120);
        expect(k.boy, 0.0);
      }
    });
  }

  // Android'de editör, imleç tutamacını 3 saniye sonra aynı seçimi yeniden
  // bildirerek gizler. O sırada klavye çağrılırsa açık kutu kendiliğinden
  // kapanır. Denemede masaüstü editörü çalıştığı için bildirim elle yapılır.
  Future<void> tutamacGizlen(WidgetTester t) async {
    final e = t.editor;
    unawaited(
      e.updateSelectionWithReason(
        e.selection,
        reason: SelectionUpdateReason.transaction,
      ),
    );
    await t.pumpAndSettle();
  }

  for (final ad in ['Ekle', 'Yazı boyu']) {
    testWidgets('Yazıya dokunup $ad açılınca kutu açık kalır', (t) async {
      await ac(t, notlar['kısa not']!());
      await t.imlec([1], 3);
      await t.pumpAndSettle(const Duration(milliseconds: 200));
      expect(t.testTextInput.isVisible, isTrue);
      await t.tap(dugme(ad).last);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isFalse);
      await tutamacGizlen(t);
      expect(t.testTextInput.isVisible, isFalse, reason: 'klavye çağrıldı');
      expect(find.byType(ad == 'Ekle' ? EklePaneli : YaziPaneli), findsOne);
      // Yazıya yeniden dokununca klavye gelir.
      await t.imlec([0], 1);
      await t.pumpAndSettle();
      expect(t.testTextInput.isVisible, isTrue);
    });
  }

  for (final ad in ['Ekle', 'Yazı boyu']) {
    testWidgets('Yavaş telefonda klavye $ad kutusundan sonra gelirse geri '
        'gider', (t) async {
      await ac(t, notlar['kısa not']!());
      unawaited(
        t.editor.updateSelectionWithReason(
          Selection.collapsed(Position(path: [1], offset: 3)),
          reason: SelectionUpdateReason.uiEvent,
        ),
      );
      await t.pumpAndSettle();
      await t.tap(dugme(ad).last);
      await t.pump(const Duration(milliseconds: 50));
      t.testTextInput.log.clear();
      for (final h in [60.0, 180.0, 280.0]) {
        t.klavye(h);
        await t.pump(const Duration(milliseconds: 16));
      }
      final kutu = find.byType(ad == 'Ekle' ? EklePaneli : YaziPaneli);
      expect(kutu, findsOne);
      expect(
        t.testTextInput.log.map((c) => c.method),
        contains('TextInput.hide'),
      );
      t.klavye(0);
      await t.pumpAndSettle();
      expect(kutu, findsOne);
      // Yazıya dokununca klavye yine gelir, kutu yerini bırakır.
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await t.imlec([0], 1);
      await t.pumpAndSettle();
      expect(kutu, findsNothing);
      expect(t.testTextInput.isVisible, isTrue);
    });
  }

  for (final boyut in const [Size(1280, 800), Size(800, 1280)]) {
    testWidgets('Tablette klavyesiz açılan + kutusu durur, kapanınca klavye '
        'çıkmaz (${boyut.width.round()})', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: boyut);
      await t.yeniNot();
      t.editor.selection = null;
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle').last);
      await t.pumpAndSettle();
      await tutamacGizlen(t);
      expect(find.byType(EklePaneli), findsOne);
      expect(t.testTextInput.isVisible, isFalse);
      await t.tap(dugme('Ekle').last);
      await t.pumpAndSettle();
      expect(find.byType(EklePaneli), findsNothing);
      await tutamacGizlen(t);
      expect(t.testTextInput.isVisible, isFalse, reason: 'klavye çağrıldı');
      // Bu engel yalnız o bildirim içindir, sonrakine kalmaz.
      expect(t.editor.selectionExtraInfo, isNull);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
    });
  }

  // Yavaş tablette klavye daha inerken kutudan seçilir.
  for (final yutar in [false, true]) {
    testWidgets('Klavye inerken + kutusundan seçilince klavye geri gelir, '
        'imleç kaybolmaz (${yutar ? 'telefon isteği yutar' : 'telefon '
                  'isteği alır'})', (t) async {
      final e = await ac(t, notlar['kısa not']!());
      final k = IstekliKlavye(t, yutar: yutar);
      await k.kare(2);
      for (var n = 1; n < 9; n++) {
        await t.tap(find.textContaining('İkinci satır', findRichText: true));
        await k.kare(40);
        expect(k.boy, IstekliKlavye.tam);
        await t.tap(dugme('Ekle').last);
        await k.kare(n);
        await t.tap(find.text(n.isEven ? 'Maddeli liste' : 'Aç kapa listesi'));
        await k.kare(120);
        expect(find.byType(EklePaneli), findsNothing);
        expect(e.selection, isNotNull, reason: '$n: imleç kayboldu');
        expect(k.boy, IstekliKlavye.tam, reason: '$n: klavye gelmedi');
        k.geriTusu();
        await k.kare(120);
        expect(k.boy, 0.0, reason: '$n: klavye kapanmadı');
      }
    });
  }

  // Tablette klavye inince kutu yüzen şeridin üstüne geçer; oradan seçince de
  // klavye geri gelmeli.
  for (final boyut in const [Size(1280, 800), Size(800, 1280)]) {
    testWidgets('Tablette yazarken + kutusundan seçilince klavye geri gelir '
        '(${boyut.width.round()})', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: boyut);
      await t.yeniNot();
      final e = t.editor;
      final k = IstekliKlavye(t, yutar: true);
      await k.kare(30);
      for (final tur in ['Aç kapa listesi', 'Başlık 1', 'Yapılacak']) {
        await t.imlec([0]);
        await k.kare(40);
        expect(k.boy, IstekliKlavye.tam);
        await t.tap(dugme('Ekle').last);
        await k.kare(60);
        expect(k.boy, 0.0);
        await t.tap(find.text(tur));
        await k.kare(120);
        expect(find.byType(EklePaneli), findsNothing);
        expect(e.selection, isNotNull, reason: '$tur: imleç kayboldu');
        expect(k.boy, IstekliKlavye.tam, reason: '$tur: klavye gelmedi');
        expect(e.selectionExtraInfo, isNull);
        k.geriTusu();
        await k.kare(120);
        expect(k.boy, 0.0);
      }
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
    });
  }

  for (final boyut in const [Size(400, 860), Size(1280, 800)]) {
    testWidgets('Yazıdan başlığa dokununca imleç '
        'yalnız başlıkta kalır (${boyut.width.round()})', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.uygulamayiAc(d, boyut: boyut);
      await t.yeniNot();
      await t.enterText(find.byType(EditableText).last, 'Optik');
      await t.pumpAndSettle();
      await t.imlec([0]);
      await t.pumpAndSettle(const Duration(milliseconds: 200));
      expect(find.byType(NotSeridi), findsOne);
      await t.tap(find.byType(EditableText).last);
      await t.pumpAndSettle(const Duration(milliseconds: 200));
      // Yazının araçları gider; kalsa + kutusu klavyenin altında açılırdı.
      expect(t.editor.selection, isNull);
      expect(find.byType(NotSeridi), findsNothing);
      expect(t.testTextInput.isVisible, isTrue);
      await t.enterText(find.byType(EditableText).last, 'Optik 2');
      await t.pumpAndSettle();
      expect(t.editor.document.root.children.first.delta!.isEmpty, isTrue);
      await t.pumpWidget(const SizedBox());
      await t.runAsync(d.kapat);
    });
  }

  // Parmak değer, klavye o sırada inmeye başlar, sonra parmak kalkar.
  for (final yutar in [false, true]) {
    testWidgets('Dokunuşun ortasında inmeye başlayan klavye geri gelir '
        '(${yutar ? 'telefon isteği yutar' : 'telefon isteği alır'})', (
      t,
    ) async {
      final e = await ac(t, notlar['kısa not']!());
      final k = IstekliKlavye(t, yutar: yutar);
      await k.kare(2);
      final yazi = find.textContaining('İkinci satır', findRichText: true);
      for (var n = 0; n < 6; n++) {
        await t.tap(yazi);
        await k.kare(40);
        expect(k.boy, IstekliKlavye.tam);
        final parmak = await t.startGesture(t.getCenter(yazi));
        k.geriTusu();
        await k.kare(n);
        await parmak.up();
        await k.kare(80);
        expect(k.boy, IstekliKlavye.tam, reason: '$n');
        expect(e.selection, isNotNull);
        k.geriTusu();
        await k.kare(120);
        expect(k.boy, 0.0);
      }
    });
  }

  testWidgets('Tutamaç gizlendikten sonra yazılan yazı kaybolmaz', (t) async {
    final e = await ac(t, notlar['kısa not']!());
    final k = SahteKlavye(t, SahteKlavye.olagan);
    await t.tap(find.textContaining('İkinci satır', findRichText: true));
    await k.kare(60);
    await tutamacGizlen(t);
    var v = TextEditingValue.fromJSON(t.testTextInput.editingState!);
    for (final h in ['a', 'b', 'c']) {
      final son = v.selection.baseOffset;
      v = TextEditingValue(
        text: v.text.replaceRange(son, son, h),
        selection: TextSelection.collapsed(offset: son + 1),
      );
      t.testTextInput.updateEditingValue(v);
      await k.kare(10);
    }
    expect(e.document.root.children.last.delta!.toPlainText(), contains('abc'));
    expect(t.testTextInput.isVisible, isTrue);
  });
}
