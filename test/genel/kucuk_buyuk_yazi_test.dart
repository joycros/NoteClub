@Tags(['genel'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../yardimci.dart';
import 'gezgin.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  gez('küçük telefon, %200 yazı', const Size(320, 568), yazi: 2, tema: 'acik');
}
