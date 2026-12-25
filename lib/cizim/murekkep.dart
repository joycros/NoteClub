import 'package:flutter/widgets.dart';

import '../dil/dil.dart';
import '../ortak/renkler.dart';

enum KagitRengi {
  koyu('Koyu', Color(0xFF1B1B1C), Color(0xFF363638), Color(0xFF77777B)),
  beyaz('Beyaz', Color(0xFFFBFBFA), Color(0xFFDFE4E8), Color(0xFF9AA0A6)),
  krem('Krem', Color(0xFFF5ECD9), Color(0xFFE3D8BE), Color(0xFFA99C7E));

  const KagitRengi(this._ad, this.zemin, this.ince, this.kalin);
  final String _ad;
  String get ad => _ad.tr;
  final Color zemin;

  /// Kâğıdın ince ve belirgin çizgileri.
  final Color ince;
  final Color kalin;

  bool get koyuMu => this == KagitRengi.koyu;
}

/// Çizimde renk sayı olarak saklanır: 0–7 uygulama renkleri, büyük sayılar
/// kullanıcının seçtiği özel renk (ARGB). Uygulama renkleri kâğıda göre ton
/// değiştirir; böylece koyu ve açık kâğıtta hep okunur.
abstract final class Murekkep {
  static const ana = 7;
  static List<String> get adlar => [
    'Mercan'.tr,
    'Sarı'.tr,
    'Limon'.tr,
    'Yeşil'.tr,
    'Turkuaz'.tr,
    'Mavi'.tr,
    'Lila'.tr,
    'Siyah beyaz'.tr,
  ];
  static const _sira = [
    VurguRenk.mercan,
    VurguRenk.sari,
    VurguRenk.limon,
    VurguRenk.yesil,
    VurguRenk.turkuaz,
    VurguRenk.mavi,
    VurguRenk.lila,
  ];

  static bool ozel(int r) => r > 0xFFFFFF;

  /// Panellerdeki renk yuvarlağı.
  static Color ornek(int r, {required bool koyu}) => ozel(r)
      ? Color(r)
      : r < _sira.length && r >= 0
      ? (koyu ? _sira[r].acikTon : _sira[r].koyuTon)
      : (koyu ? const Color(0xFFF2F2F2) : const Color(0xFF161616));

  static Color kagitta(int r, KagitRengi k) {
    if (!ozel(r)) return ornek(r, koyu: k.koyuMu);
    final c = Color(r);
    // Kâğıtla aynı koyulukta kalan özel renk görünmez olurdu.
    final a = c.computeLuminance() + .05, b = k.zemin.computeLuminance() + .05;
    if ((a > b ? a / b : b / a) > 1.5) return c;
    final h = HSLColor.fromColor(c);
    return h.withLightness(1 - h.lightness).toColor();
  }
}

/// Kâğıt koyu mu? Araçlardaki renkler temaya değil kâğıda göre görünür;
/// beyaz kâğıtta siyah çizen kalem beyaz gösterilmez.
class KagitTonu extends InheritedWidget {
  const KagitTonu({super.key, required this.koyu, required super.child});
  final bool koyu;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KagitTonu>()?.koyu ??
      context.renk.koyu;

  @override
  bool updateShouldNotify(KagitTonu eski) => eski.koyu != koyu;
}
