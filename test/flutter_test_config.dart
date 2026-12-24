import 'dart:async';
import 'dart:ui';

import 'package:noteclub/dil/dil.dart';

/// Denemelerde telefonun dili Türkçedir; dil denemeleri bunu değiştirir.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Dil.telefonDili = () => const Locale('tr');
  await testMain();
}
