import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  setUpAll(yaziTipleriniYukle);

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
}
