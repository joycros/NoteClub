import 'dart:math';

final _rasgele = Random.secure();

/// Zaman sıralı, çakışmayan kayıt kimliği (UUID v7 düzeni).
String yeniKimlik() {
  final ms = DateTime.now().millisecondsSinceEpoch;
  final b = List<int>.generate(16, (_) => _rasgele.nextInt(256));
  for (var i = 0; i < 6; i++) {
    b[i] = (ms ~/ pow(2, 8 * (5 - i))) & 0xff;
  }
  b[6] = (b[6] & 0x0f) | 0x70;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
