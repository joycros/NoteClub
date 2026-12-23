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
}
