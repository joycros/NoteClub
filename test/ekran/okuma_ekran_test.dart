@Tags(['ekran'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/pdf/pdf_ekle.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';

import '../sahte.dart';
import '../yardimci.dart';
import 'v007_test.dart' show yaz;

/// PDF okuma hali: sayfa tutamağı, okuma düğmesi, kilit.
void main() {
  setUpAll(yaziTipleriniYukle);

  for (final (ekran, boyut) in const [
    ('telefon', telefon),
    ('dik_tablet', Size(800, 1280)),
    ('kucuk_dik_tablet', Size(600, 960)),
    ('yatay_tablet', Size(1280, 800)),
  ]) {
    for (final tema in ['koyu', 'acik']) {
      testWidgets('okuma $ekran $tema', (t) async {
        PdfMotoru.ornek = SahtePdf()
          ..sayfalar = List.filled(120, const Size(595, 842))
          ..ressam = (c, b, i) {
            yaz(c, 'Bölüm ${i + 1}', const Offset(44, 60), 34, true);
            for (var k = 0; k < 5; k++) {
              yaz(
                c,
                'Bir dirençten geçen akım, uçlarındaki gerilimle doğru '
                'orantılıdır. V = I × R',
                Offset(44, 130 + k * 130),
                21,
              );
            }
          };
        late String id;
        final d = (await t.runAsync(() async {
          final d = await depoAc();
          await d.ayarYaz('tema', tema);
          id = (await pdfSayfasiYap(
            d,
            File('${geciciKlasor().path}/a.pdf')..writeAsBytesSync([1, 2, 3]),
            baslik: 'Fizik kitabı',
          )).id;
          return d;
        }))!;
        await t.uygulamayiAc(d, boyut: boyut);
        sayfaAc(Kabuk.anahtar.currentContext!, id).ignore();
        await t.bekle();
        await t.gorun(find.byType(CizimAlani));
        await t.bekle(300);
        await t.cek('okuma_${ekran}_${tema}_1_acilis');
        final g = t.widget<CizimAlani>(find.byType(CizimAlani)).denetim.gorunum;
        g.oranaGit(.4);
        await t.bekle(300);
        g.kaydir(const Offset(0, -10));
        await t.pump(const Duration(milliseconds: 200));
        await t.cek('okuma_${ekran}_${tema}_2_kayarken');
        await t.pump(const Duration(seconds: 3));
        await t.aracSec('Kalem');
        await t.aracSec('Kalem');
        await t.pump(const Duration(seconds: 3));
        await t.cek('okuma_${ekran}_${tema}_3_kalem');
        await t.aracSec('Kalem');
        await t.aracSec('Sayfayı kilitle');
        await t.cek('okuma_${ekran}_${tema}_4_kilit');
        await t.pump(const Duration(seconds: 3));
        await t.pumpWidget(const Placeholder());
        await t.bekle();
        await t.runAsync(d.kapat);
      });
    }
  }
}
