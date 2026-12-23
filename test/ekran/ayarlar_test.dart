@Tags(['ekran'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ayarlar/lisanslar.dart';

import '../yardimci.dart';

void main() {
  setUpAll(() async {
    await yaziTipleriniYukle();
    yaziTipiLisanslariniEkle();
  });

  for (final tema in ['koyu', 'acik']) {
    testWidgets('ayarlar $tema', (t) async {
      final depo = (await t.runAsync(depoAc))!;
      await t.runAsync(() => depo.ayarYaz('tema', tema));
      await t.uygulamayiAc(depo);
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ayarlar'));
      await t.pumpAndSettle();
      await t.cek('ayarlar_$tema');
      await t.tap(dugme(RegExp('^Lisanslar')));
      await t.bekle(700);
      await t.bekle(200);
      await t.cek('lisanslar_$tema');
    });
  }
}
