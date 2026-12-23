@Tags(['ekran'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Future<void> ornekVeri(Depo d) async {
  await d.alanDuzenle(d.alan.id, ad: 'Kişisel', simge: null, renk: null);
  await d.alanEkle('Okul');
  final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
  final e = await d.klasorEkle('Elektronik I', renk: VurguRenk.mavi);
  await d.klasorEkle('Matematik', renk: VurguRenk.lila);
  final a = await d.sayfaEkle(
    SayfaTuru.not,
    klasorId: f.id,
    baslik: 'Elektrik ders notu',
  );
  await d.sayfaSabitle(a.id, true);
  await d.sayfaEkle(SayfaTuru.not, klasorId: e.id, baslik: 'Diyot');
  await d.sayfaEkle(SayfaTuru.not, baslik: 'Ders programı');
  await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Elektrik ders çizimi');
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v002 $tema', (t) async {
      final depo = (await t.runAsync(depoAc))!;
      await t.runAsync(() => depo.ayarYaz('tema', tema));
      await t.uygulamayiAc(depo);
      await t.cek('v002_bos_$tema');
      await t.runAsync(() => ornekVeri(depo));
      await t.pumpAndSettle();
      await t.cek('v002_ana_$tema');

      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.cek('v002_solmenu_$tema');
      await t.tap(find.text('Ana sayfayı özelleştir'));
      await t.pumpAndSettle();
      await t.cek('v002_ozellestir_$tema');
      await t.tap(find.text('Tamam'));
      await t.pumpAndSettle();

      await t.tap(dugme(RegExp('Çalışma alanı: ')));
      await t.pumpAndSettle();
      await t.cek('v002_alanlar_$tema');
      await t.tap(dugme('Okul alanını düzenle'));
      await t.pumpAndSettle();
      await t.cek('v002_alan_duzenle_$tema');
      await t.tapAt(const Offset(200, 60));
      await t.pumpAndSettle();

      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.cek('v002_ekle_$tema');
      await t.tap(dugme('Not'));
      await t.pumpAndSettle();
      await t.cek('v002_nereye_$tema');
      await t.tap(dugme('Kapat'));
      await t.pumpAndSettle();
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.cek('v002_kitaplik_$tema');
    });
  }
}
