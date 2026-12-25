import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/parcalar.dart';

import 'yardimci.dart';

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final (metin, en, satir) in [
    ('Etkinlik', 90.0, 1),
    ('Bugün', 60.0, 1),
    ('Kaldığın yer', 120.0, 2),
  ]) {
    testWidgets('"$metin" çok büyük yazıda sözcük ortasından bölünmez', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Center(
              child: SizedBox(
                width: en,
                child: SiganYazi(
                  metin,
                  const TextStyle(fontFamily: 'Inter', fontSize: 19),
                ),
              ),
            ),
          ),
        ),
      );
      final p = t.renderObject<RenderParagraph>(find.byType(RichText));
      final y = {
        for (final b in p.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: metin.length),
        ))
          b.top.round(),
      };
      expect(y.length, satir);
      expect(t.takeException(), isNull);
    });
  }
}
