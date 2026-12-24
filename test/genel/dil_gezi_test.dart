@Tags(['genel'])
library;

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../yardimci.dart';
import 'gezgin.dart';

/// Yazıları en uzun dillerde bütün ekranlar. Başka diller için:
/// DILLER=es,pl flutter test test/genel/dil_gezi_test.dart
void main() {
  setUpAll(yaziTipleriniYukle);
  for (final d in (Platform.environment['DILLER'] ?? 'de,hu').split(',')) {
    gez('$d, küçük telefon', const Size(360, 720), yazi: 1.15, dil: d);
  }
}
