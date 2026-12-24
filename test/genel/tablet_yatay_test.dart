@Tags(['genel'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../yardimci.dart';
import 'gezgin.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  gez('yatay tablet', const Size(1280, 800), yazi: 1.3, tema: 'acik');
}
