@Tags(['ekran'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_boyaci.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/ornek/ornekler.dart';

import '../yardimci.dart';

/// Örneklerin görünüşü; resimler ORNEK_CIKTI klasörüne yazılır.
void main() {
  setUpAll(yaziTipleriniYukle);
  final yer = Platform.environment['ORNEK_CIKTI'] ?? '/tmp/ornek';
  final diller = (Platform.environment['ORNEK_DIL'] ?? 'tr').split(',');

  for (final kod in diller) {
    for (final tema in ['koyu', 'acik']) {
      testWidgets('örnekler $kod $tema', (t) async {
        Directory(yer).createSync(recursive: true);
        Dil.simdi = Dil.values.byName(kod);
        addTearDown(() => Dil.simdi = Dil.tr);
        final d = (await t.runAsync(() async {
          final d = await depoAc();
          await d.ayarYaz('tema', tema);
          await d.ayarYaz('dil', kod);
          await ornekleriEkle(d);
          return d;
        }))!;
        Future<void> kaydet(ui.Image i, String ad) async {
          final b = await i.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$yer/${kod}_${tema}_$ad.png',
          ).writeAsBytesSync(b!.buffer.asUint8List());
        }

        Future<void> cek(String ad, double boy) => t.runAsync(() async {
          final v = RendererBinding.instance.renderViews.first;
          final l = v.debugLayer! as OffsetLayer;
          await kaydet(await l.toImage(Rect.fromLTWH(0, 0, 390, boy)), ad);
        });

        final cizim = d.sayfalar.last;
        await t.runAsync(() async {
          final k = (await d.cizimOku(cizim.id))!;
          final b = CizimBelgesi.oku(k.yapi, k.kagitlar, yoksa: const Kagit());
          final r = ResimBellegi(d.dosyalar);
          for (final (i, s) in b.sayfalar.indexed) {
            await kaydet(await kagitResmi(s, r, en: 840), 'cizim${i + 1}');
          }
          r.dispose();
        });
        await t.uygulamayiAc(d, oran: 1);
        await t.bekle(300);
        await cek('ana', 844);
        await t.pumpWidget(const SizedBox());
        for (final s in d.sayfalar.take(4).toList()) {
          await t.uygulamayiAc(d, boyut: const Size(390, 2600), oran: 1);
          await t.tap(dugme('Kitaplık'.tr));
          await t.pumpAndSettle();
          await t.tap(find.text('Örnekler'.tr).hitTestable().first);
          await t.pumpAndSettle();
          await t.tap(find.text(s.baslik).hitTestable().last);
          await t.bekle(300);
          await t.bekle(300);
          await cek('not${d.sayfalar.indexWhere((x) => x.id == s.id)}', 2600);
          await t.pumpWidget(const SizedBox());
          await t.bekle();
        }
      });
    }
  }
}
