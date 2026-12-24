import 'package:flutter_test/flutter_test.dart';

/// Kurgusal senaryo: ne yapılır, ne beklenir. Adlar `SENARYOLAR.md` listesine
/// olduğu gibi yazılır (`araclar/senaryo_listesi.py`).
void senaryo(
  String no,
  String yapilan,
  String beklenen,
  Future<void> Function() f,
) => test('[$no] $yapilan => $beklenen', f);

/// Ekranda, dokunarak denenen senaryo.
void ekranda(
  String no,
  String yapilan,
  String beklenen,
  Future<void> Function(WidgetTester t) f,
) => testWidgets('[$no] $yapilan => $beklenen', f);
