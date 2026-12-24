import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/parcalar.dart';
import 'package:noteclub/veri/modeller.dart';

import '../genel/gezgin.dart';
import '../yardimci.dart';
import 'kitaplik_senaryo_test.dart' show denetle;
import 'senaryo.dart';

/// Uygulamayı kurcalayan bir çocuk gibi rastgele dokunur.
Future<void> kurcala(
  WidgetTester t,
  int tohum,
  List<Size> boyutlar, {
  int adim = 60,
}) async {
  final r = math.Random(tohum);
  sahteler();
  final d = (await t.runAsync(() => doluDepo(r.nextBool() ? 'koyu' : 'acik')))!;
  final izler = <String>[], sorun = <String>[];
  final eski = FlutterError.onError;
  FlutterError.onError = (x) => sorun.add(
    '${x.exceptionAsString()}\n${x.stack.toString().split('\n').where((s) => s.contains('noteclub')).take(8).join('\n')}'
    '\nSON ADIMLAR: ${izler.skip(math.max(0, izler.length - 8)).join(' > ')}',
  );
  try {
    await t.uygulamayiAc(d, boyut: boyutlar.first, ust: 24, alt: 20);
    for (var i = 0; i < adim && sorun.isEmpty; i++) {
      final s = r.nextInt(20);
      if (s == 0 && boyutlar.length > 1) {
        izler.add('döndür');
        t.view.physicalSize = boyutlar[r.nextInt(boyutlar.length)] * 2;
      } else if (s <= 3) {
        izler.add('geri');
        await t.binding.handlePopRoute();
      } else if (s == 4) {
        final y = find.byType(EditableText).hitTestable();
        if (y.evaluate().isNotEmpty) {
          izler.add('yaz');
          await t.enterText(
            y.first,
            ['', 'a', 'Deneme $i', '🙂'][r.nextInt(4)],
          );
        }
      } else if (s == 5) {
        izler.add('kaydır');
        final b = t.view.physicalSize / 2;
        await t.flingFrom(
          Offset(
            b.width * r.nextDouble(),
            b.height * (.3 + r.nextDouble() * .5),
          ),
          Offset(r.nextInt(300) - 150, r.nextInt(600) - 300),
          900,
        );
      } else {
        final l = find
            .byWidgetPredicate((w) => w is Dokun && w.onTap != null)
            .hitTestable();
        final n = l.evaluate().length;
        if (n == 0) continue;
        final f = l.at(r.nextInt(n));
        final w = t.widget<Dokun>(f);
        final uzun = w.onLongPress != null && r.nextInt(3) == 0;
        izler.add('${uzun ? '~' : ''}${w.etiket ?? '(adsız)'}');
        uzun
            ? await t.longPress(f, warnIfMissed: false)
            : await t.tap(f, warnIfMissed: false);
      }
      await t.ilerle(r.nextInt(5) + 1);
      denetle(d);
    }
    await t.ilerle(4);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
    await t.ilerle(6);
  } finally {
    FlutterError.onError = eski;
  }
  expect(sorun, isEmpty);
  expect(d.alanlar, isNotEmpty);
  await t.runAsync(d.kapat);
}

void parmaklar(int bas, int son) {
  setUpAll(yaziTipleriniYukle);
  for (var i = bas; i <= son; i++) {
    final tablet = i.isEven;
    ekranda(
      'PR${'$i'.padLeft(2, '0')}',
      '${tablet ? 'Tablette' : 'Telefonda'} rastgele 60 dokunuş, uzun basma, '
          'yazma, kaydırma, geri${tablet ? ', döndürme' : ''} (dizi $i)',
      'Hiçbir adımda hata çıkmaz, taşma olmaz, kayıt bozulmaz',
      (t) => kurcala(
        t,
        i,
        tablet
            ? const [Size(1280, 800), Size(800, 1280), Size(500, 800)]
            : const [Size(411, 914)],
      ),
    );
  }
}
