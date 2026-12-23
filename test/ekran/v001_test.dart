@Tags(['ekran'])
library;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Document ornek() => Document.blank()
  ..insert(
    [0],
    [
      paragraphNode(
        text:
            'Bir düğüme giren akımların toplamı, çıkan akımların toplamına eşittir.',
      ),
      todoListNode(checked: true, text: 'Sayfa 42’deki soruları çöz'),
      todoListNode(checked: false, text: 'Formülleri ezberle'),
      headingNode(level: 2, text: 'Gerilim yasası'),
      paragraphNode(
        text:
            'Kapalı bir devrede gerilimlerin toplamı sıfırdır. Kaynak artı, dirençler eksi alınır.',
      ),
      bulletedListNode(
        text: 'Madde bir',
        children: [bulletedListNode(text: 'Alt madde')],
      ),
      numberedListNode(delta: Delta()..insert('Birinci')),
      numberedListNode(delta: Delta()..insert('İkinci')),
      quoteNode(delta: Delta()..insert('Alıntı satırı')),
    ],
  );

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v001 $tema', (t) async {
      final depo = (await t.runAsync(depoAc))!;
      await t.runAsync(() => depo.ayarYaz('tema', tema));
      await t.uygulamayiAc(depo);
      await t.cek('v001_bos_$tema');
      await t.runAsync(() async {
        for (final b in ['Alışveriş listesi', 'Kirchhoff yasaları']) {
          final s = await depo.sayfaEkle(SayfaTuru.not);
          final d = ornek();
          await depo.sayfaKaydet(
            s.id,
            baslik: b,
            icerik: belgeYaz(d),
            ozet: belgeOzeti(d),
          );
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      });
      await t.pumpAndSettle();
      await t.cek('v001_liste_$tema');
      await t.tap(find.text('Kirchhoff yasaları'));
      await t.pumpAndSettle();
      await t.bekle();
      await t.cek('v001_not_$tema');
      final e = t.widget<AppFlowyEditor>(find.byType(AppFlowyEditor));
      t.klavye(280);
      e.editorState.updateSelectionWithReason(
        Selection.single(path: [0], startOffset: 17, endOffset: 34),
        reason: SelectionUpdateReason.uiEvent,
      );
      await t.pumpAndSettle();
      await t.cek('v001_secim_$tema');
    });
  }
}
