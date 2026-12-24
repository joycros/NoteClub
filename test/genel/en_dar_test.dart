@Tags(['genel'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../yardimci.dart';
import 'gezgin.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  gez(
    'katlanan dış ekran, %200 yazı',
    const Size(280, 653),
    yazi: 2,
    tema: 'acik',
  );
}
