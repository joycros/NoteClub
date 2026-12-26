import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/parcalar/ac_kapa_parcasi.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

/// Klavyelerin Enter'ı gönderme biçimleri. Editör satırın önüne bir boşluk
/// koyar; klavye yazıyı onunla birlikte görür.
void main() {
  setUpAll(yaziTipleriniYukle);

  Node acKapa(String yazi, [List<Node> ic = const []]) => Node(
    type: AcKapa.tur,
    attributes: {
      blockComponentDelta: (Delta()..insert(yazi)).toJson(),
      AcKapa.kapali: true,
    },
    children: ic,
  );

  Future<Depo> ac(WidgetTester t, List<Node> l) async {
    final d = (await t.runAsync(depoAc))!;
    await t.runAsync(() async {
      final b = Document.blank()..insert([0], l);
      await d.sayfaEkle(SayfaTuru.not, baslik: 'Enter', icerik: belgeYaz(b));
    });
    await t.uygulamayiAc(d);
    await t.tap(find.text('Enter').first);
    await t.ilerle(6);
    return d;
  }

  Future<void> bitir(WidgetTester t, Depo d) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(d.kapat);
  }

  TextEditingValue klavye(WidgetTester t) =>
      TextEditingValue.fromJSON(t.testTextInput.editingState!);

  /// Klavye [yazi]yı bildirir; imleç [yer]de, [oneri] altı çizili sözcüktür.
  Future<void> bildir(
    WidgetTester t,
    String yazi, {
    int? yer,
    TextRange oneri = TextRange.empty,
  }) async {
    t.testTextInput.updateEditingValue(
      TextEditingValue(
        text: ' $yazi',
        selection: TextSelection.collapsed(offset: 1 + (yer ?? yazi.length)),
        composing: oneri.isValid
            ? TextRange(start: oneri.start + 1, end: oneri.end + 1)
            : oneri,
      ),
    );
    await t.pumpAndSettle();
  }

  List<(String, String)> satirlar(WidgetTester t) => [
    for (final n in t.editor.document.root.children)
      (n.type, n.delta?.toPlainText() ?? '-'),
  ];

  /// Sonra yazılanlar yeni satıra, doğru yere gider.
  Future<void> devam(WidgetTester t, List<int> yol, {String kalan = ''}) async {
    expect(t.editor.selection, Selection.collapsed(Position(path: yol)));
    expect(klavye(t).text, ' $kalan', reason: 'klavye eski satırda kaldı');
    expect(klavye(t).selection.baseOffset, 1);
    expect(klavye(t).composing, TextRange.empty);
    await bildir(
      t,
      'x$kalan',
      yer: 1,
      oneri: const TextRange(start: 0, end: 1),
    );
    await bildir(
      t,
      'xy$kalan',
      yer: 2,
      oneri: const TextRange(start: 0, end: 2),
    );
    expect(t.editor.getNodeAtPath(yol)!.delta!.toPlainText(), 'xy$kalan');
    expect(
      t.editor.selection,
      Selection.collapsed(Position(path: yol, offset: 2)),
    );
  }

  const p = ParagraphBlockKeys.type;

  testWidgets('Sözcük önerideyken gelen Enter yeni satır açar', (t) async {
    final d = await ac(t, [paragraphNode()]);
    await t.imlec([0]);
    await bildir(t, 'Bir', oneri: const TextRange(start: 0, end: 3));
    await bildir(t, 'Bir\n', oneri: const TextRange(start: 0, end: 3));
    expect(satirlar(t), [(p, 'Bir'), (p, '')]);
    await devam(t, [1]);
    await bitir(t, d);
  });

  testWidgets('Sözcükle birlikte gelen Enter yeni satır açar', (t) async {
    final d = await ac(t, [paragraphNode()]);
    await t.imlec([0]);
    await bildir(t, 'Bir\n');
    expect(satirlar(t), [(p, 'Bir'), (p, '')]);
    await devam(t, [1]);
    await bitir(t, d);
  });

  testWidgets('Sözcüğü düzelterek gelen Enter yeni satır açar', (t) async {
    final d = await ac(t, [paragraphNode()]);
    await t.imlec([0]);
    await bildir(t, 'iki brrinci', oneri: const TextRange(start: 4, end: 11));
    await bildir(t, 'iki birinci\n');
    expect(satirlar(t), [(p, 'iki birinci'), (p, '')]);
    await devam(t, [1]);
    await bitir(t, d);
  });

  testWidgets('Satırın ortasında öneri sürerken Enter satırı böler', (t) async {
    final d = await ac(t, [paragraphNode(text: 'Bir sonrası')]);
    await t.imlec([0], 3);
    await bildir(
      t,
      'Bire sonrası',
      yer: 4,
      oneri: const TextRange(start: 0, end: 4),
    );
    await bildir(
      t,
      'Bire\n sonrası',
      yer: 5,
      oneri: const TextRange(start: 0, end: 4),
    );
    expect(satirlar(t), [(p, 'Bire'), (p, ' sonrası')]);
    await devam(t, [1], kalan: ' sonrası');
    await bitir(t, d);
  });

  testWidgets('Kapalı aç kapada öneri sürerken Enter altına yenisini açar, '
      'içindeki karışmaz', (t) async {
    final d = await ac(t, [
      acKapa('', [paragraphNode(text: 'gizli')]),
    ]);
    await t.imlec([0]);
    await bildir(t, 'Konu', oneri: const TextRange(start: 0, end: 4));
    await bildir(t, 'Konu\n', oneri: const TextRange(start: 0, end: 4));
    expect(satirlar(t), [(AcKapa.tur, 'Konu'), (AcKapa.tur, '')]);
    expect(t.editor.getNodeAtPath([0, 0])!.delta!.toPlainText(), 'gizli');
    await devam(t, [1]);
    await bitir(t, d);
  });

  testWidgets('Düz Enter eskisi gibi çalışır', (t) async {
    final d = await ac(t, [paragraphNode(text: 'Bir')]);
    await t.imlec([0], 3);
    await bildir(t, 'Bir\n');
    expect(satirlar(t), [(p, 'Bir'), (p, '')]);
    await bitir(t, d);
  });

  testWidgets('Ekran klavyesiyle kapalı aç kapaya birleşen satırdan sonra '
      'yazılan doğru yere gider', (t) async {
    final d = await ac(t, [
      acKapa('Konu', [paragraphNode(text: 'gizli')]),
      paragraphNode(text: 'ek'),
    ]);
    await t.imlec([1]);
    t.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'ek',
        selection: TextSelection.collapsed(offset: 0),
      ),
    );
    await t.pumpAndSettle();
    expect(satirlar(t), [(AcKapa.tur, 'Konuek')]);
    expect(klavye(t).text, ' Konuek', reason: 'klavye eski satırda kaldı');
    await bildir(t, 'Konu-ek', yer: 5);
    expect(satirlar(t), [(AcKapa.tur, 'Konu-ek')]);
    expect(
      t.editor.selection,
      Selection.collapsed(Position(path: [0], offset: 5)),
    );
    await bitir(t, d);
  });
}
