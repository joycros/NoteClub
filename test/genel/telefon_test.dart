@Tags(['genel'])
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../yardimci.dart';
import 'gezgin.dart';

void main() {
  setUpAll(yaziTipleriniYukle);
  gez('telefon', const Size(411, 914));
}
