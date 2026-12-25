import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/kimlik.dart';

/// Çatallarken unutulan bir yer kalırsa burada görünür.
void main() {
  final ozellik = {
    for (final s in File('android/kimlik.properties').readAsLinesSync())
      if (!s.startsWith('#') && s.contains('='))
        s.substring(0, s.indexOf('=')).trim(): s
            .substring(s.indexOf('=') + 1)
            .trim(),
  };

  test('ekrandaki sürüm pubspec ile aynı', () {
    final p = File('pubspec.yaml').readAsStringSync();
    expect(
      p,
      contains(RegExp('^version: $uygulamaSurumu\\+', multiLine: true)),
    );
  });

  test('ad Android tarafında da aynı', () {
    expect(ozellik['ad'], uygulamaAdi);
  });

  test('uygulama kimliği geçerli bir paket adı', () {
    expect(
      ozellik['kimlik'],
      matches(RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$')),
    );
  });

  test('imza parmak izi boş ya da 32 çift', () {
    expect(
      ozellik['imza'],
      matches(RegExp(r'^$|^([0-9A-F]{2}:){31}[0-9A-F]{2}$')),
    );
  });

  test('site adresi boş ya da başında https olmadan yazılı', () {
    expect(webSitesi, isNot(contains('://')));
    expect(webSitesi, isNot(contains(' ')));
  });

  test('çevirilerde ve kodda ad elle yazılmamış', () {
    // Ana uygulamanın adı; çatalda da buradan kalan yer aranır.
    const anaAd = 'NoteClub';
    final gel = RegExp('\\b${RegExp.escape(gelistirici)}\\b');
    for (final d in Dil.values) {
      for (final s in [...d.metinler.keys, ...d.metinler.values]) {
        expect(s, isNot(contains(anaAd)), reason: '${d.name}: $s');
      }
    }
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || f.path.endsWith('kimlik.dart')) continue;
      final kod = f
          .readAsLinesSync()
          .where((s) => !s.trimLeft().startsWith('//'))
          .join('\n');
      expect(kod, isNot(contains("'$anaAd")), reason: f.path);
      expect(kod, isNot(contains(gel)), reason: f.path);
    }
  });
}
