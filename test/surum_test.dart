import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/surum.dart';

void main() {
  test('ekrandaki sürüm pubspec ile aynı', () {
    final p = File('pubspec.yaml').readAsStringSync();
    expect(
      p,
      contains(RegExp('^version: $uygulamaSurumu\\+', multiLine: true)),
    );
  });

  test('geliştirici adı her yerde yalnız Zencros', () {
    expect(gelistirici, 'Zencros');
    for (final d in [
      File('README.md'),
      ...Directory('lib').listSync(recursive: true).whereType<File>(),
      ...Directory('android/app/src')
          .listSync(recursive: true)
          .where((d) => d.path.endsWith('.xml') || d.path.endsWith('.kt')),
    ]) {
      expect(
        (d as File).readAsStringSync(),
        isNot(contains('Zencros Labs')),
        reason: d.path,
      );
    }
  });
}
