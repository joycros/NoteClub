@Tags(['ekran'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/kitaplik/kitaplik_ayari.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

Future<void> ornekKitaplik(Depo d) async {
  await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
  final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
  await d.klasorEkle('Elektronik I', renk: VurguRenk.mavi);
  await d.klasorEkle('Matematik', renk: VurguRenk.lila);
  final e = await d.klasorEkle('Elektrik', renk: VurguRenk.sari, ustId: f.id);
  for (final (t, ad, s, r) in [
    (SayfaTuru.resim, 'Tahta fotoğrafları', null, null),
    (SayfaTuru.pdf, 'Elektrik föyü', null, null),
    (SayfaTuru.ses, 'Elektrik ders kaydı', null, null),
    (SayfaTuru.cizim, 'Soru çözümleri', 'dalga', 'mavi'),
    (SayfaTuru.not, 'Formüller', 'sigma', 'pembe'),
    (SayfaTuru.cizim, 'Elektrik ders çizimi', null, null),
    (SayfaTuru.not, 'Elektrik ders notu', 'simsek', 'sari'),
  ]) {
    final p = await d.sayfaEkle(t, klasorId: e.id, baslik: ad);
    if (s != null) await d.sayfaSimge(p.id, s, r);
    if (t == SayfaTuru.not) {
      await d.sayfaKaydet(
        p.id,
        ozet:
            'Ohm yasası gerilim ile akım arasındaki ilişkiyi anlatır.\n'
            'Direnç arttıkça akım azalır. V = I · R',
      );
    }
  }
  await d.sayfaEkle(SayfaTuru.not, baslik: 'Ders programı');
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v003 $tema', (t) async {
      final d = (await t.runAsync(depoAc))!;
      await t.runAsync(() => d.ayarYaz('tema', tema));
      await t.runAsync(() => ornekKitaplik(d));
      await t.uygulamayiAc(d);
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.cek('v003_ekle_$tema');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(dugme('Kitaplık'));
      await t.pumpAndSettle();
      await t.cek('v003_kitaplik_$tema');
      await t.longPress(find.text('Elektronik I'));
      await t.pumpAndSettle();
      await t.tap(dugme('Diğer'));
      await t.pumpAndSettle();
      await t.cek('v003_diger_$tema');
      await t.tap(find.text('Klasörü düzenle'));
      await t.pumpAndSettle();
      await t.cek('v003_klasor_duzenle_$tema');
      await t.tapAt(const Offset(200, 60));
      await t.pumpAndSettle();
      await t.tap(find.text('Fizik'));
      await t.pumpAndSettle();
      await t.tap(find.text('Elektrik'));
      await t.pumpAndSettle();
      await t.cek('v003_klasor_$tema');
      await t.tap(dugme('Kitaplık menüsü'));
      await t.pumpAndSettle();
      await t.cek('v003_menu_$tema');
      await t.tapAt(const Offset(200, 800));
      await t.pumpAndSettle();
      await t.longPress(find.text('Elektrik ders çizimi'));
      await t.pumpAndSettle();
      await t.tap(find.text('Formüller'));
      await t.pumpAndSettle();
      await t.cek('v003_secim_$tema');
      await t.tap(dugme('Taşı'));
      await t.pumpAndSettle();
      await t.cek('v003_tasi_$tema');
      await t.tapAt(const Offset(200, 60));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.silmeyiOnayla();
      await t.bekle();
      await t.cek('v003_silindi_$tema');
      await t.runAsync(() => d.gorunumYaz(Gorunum.kutular));
      await t.pumpAndSettle(const Duration(seconds: 1));
      await t.cek('v003_kutular_$tema');
      await t.runAsync(() => d.gorunumYaz(Gorunum.liste));
      await t.tap(dugme('Ara'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'elektrik');
      await t.pumpAndSettle();
      await t.cek('v003_arama_$tema');
      await t.enterText(find.byType(TextField), 'akım');
      await t.pumpAndSettle();
      await t.cek('v003_arama2_$tema');
      await t.tap(dugme('Geri'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ana sayfa'));
      await t.pumpAndSettle();
      await t.tap(dugme('Menü'));
      await t.pumpAndSettle();
      await t.tap(find.text('Çöp kutusu'));
      await t.pumpAndSettle();
      await t.cek('v003_cop_$tema');
    });
  }
}
