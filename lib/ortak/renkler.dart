import 'package:flutter/material.dart';

import '../dil/dil.dart';

/// Tarifteki sekiz uygulama rengi. Kayıtlarda [ad] saklanır, renk değeri değil.
enum VurguRenk {
  sari('sari', Color(0xFFFFC247), Color(0xFFDE9A12), Color(0xFFC98F1C)),
  mavi('mavi', Color(0xFF7FB2FF), Color(0xFF2B79EE), Color(0xFF4A80D6)),
  lila('lila', Color(0xFFC7A6FF), Color(0xFF8E55E8), Color(0xFF9470D6)),
  yesil('yesil', Color(0xFF7FD6A4), Color(0xFF2FA866), Color(0xFF4BA574)),
  mercan('mercan', Color(0xFFFF8E7A), Color(0xFFD9432B), Color(0xFFD0604C)),
  pembe('pembe', Color(0xFFFFA3C7), Color(0xFFF25F97), Color(0xFFD26F98)),
  turkuaz('turkuaz', Color(0xFF6FD3DB), Color(0xFF1C9BA6), Color(0xFF3E9FA8)),
  limon('limon', Color(0xFFD9E26A), Color(0xFF8E9A12), Color(0xFFA5AE3A));

  const VurguRenk(this.ad, this.acikTon, this.koyuTon, this.arka);

  final String ad;

  /// Ekran okuyucuya söylenen ad.
  String get okunus => switch (this) {
    sari => 'Sarı'.tr,
    mavi => 'Mavi'.tr,
    lila => 'Lila'.tr,
    yesil => 'Yeşil'.tr,
    mercan => 'Mercan'.tr,
    pembe => 'Pembe'.tr,
    turkuaz => 'Turkuaz'.tr,
    limon => 'Limon'.tr,
  };

  /// Koyu temada çizgi ve yazı, iki temada da dolgu rengi.
  final Color acikTon;

  /// Açık temada beyaz üstünde okunan ton.
  final Color koyuTon;

  /// Klasör simgesinin arka yüzü.
  final Color arka;

  static VurguRenk bul(String? ad, [VurguRenk yoksa = VurguRenk.sari]) {
    for (final r in values) {
      if (r.ad == ad) return r;
    }
    return yoksa;
  }
}

/// İki temanın renk takımı.
@immutable
class Renkler extends ThemeExtension<Renkler> {
  const Renkler({
    required this.koyu,
    required this.zemin,
    required this.kart,
    required this.dugme,
    required this.cip,
    required this.kareZemin,
    required this.yazi,
    required this.ikincil,
    required this.silik,
    required this.vurgu,
    required this.vurguUstu,
    required this.cam,
    required this.camKenar,
    required this.secili,
    required this.panel,
    required this.panelKutu,
    required this.panelSecili,
    required this.cizgi,
    required this.harfZemin,
    required this.harf,
    required this.sil,
    required this.yaziSecim,
    required this.baloncuk,
    required this.golge,
    required this.karartma,
  });

  final bool koyu;
  final Color zemin;
  final Color kart;
  final Color dugme;
  final Color cip;
  final Color kareZemin;
  final Color yazi;
  final Color ikincil;
  final Color silik;

  /// Seçili sekme ve + düğmesi: koyuda beyaz, açıkta siyah.
  final Color vurgu;
  final Color vurguUstu;
  final Color cam;
  final Color camKenar;
  final Color secili;
  final Color panel;
  final Color panelKutu;
  final Color panelSecili;
  final Color cizgi;
  final Color harfZemin;
  final Color harf;
  final Color sil;
  final Color yaziSecim;
  final Color baloncuk;
  final Color golge;
  final Color karartma;

  static const koyuTema = Renkler(
    koyu: true,
    zemin: Color(0xFF111111),
    kart: Color(0xFF1D1D1D),
    dugme: Color(0xFF2B2B2B),
    cip: Color(0xFF262626),
    kareZemin: Color(0xFF2C2C2C),
    yazi: Color(0xFFF2F2F3),
    ikincil: Color(0xFFA4A4A6),
    silik: Color(0xFF77777B),
    vurgu: Color(0xFFFFFFFF),
    vurguUstu: Color(0xFF0C0C0C),
    cam: Color(0xAD1B1B1C),
    camKenar: Color(0x24FFFFFF),
    secili: Color(0x26FFFFFF),
    panel: Color(0xFF1B1B1C),
    panelKutu: Color(0xFF2A2A2A),
    panelSecili: Color(0xFF414144),
    cizgi: Color(0xFF303032),
    harfZemin: Color(0xFF454547),
    harf: Color(0xFFDEDEE0),
    sil: Color(0xFFFF8E7A),
    yaziSecim: Color(0x994687D6),
    baloncuk: Color(0xFF3A3A3D),
    golge: Color(0x73000000),
    karartma: Color(0x73000000),
  );

  static const acikTema = Renkler(
    koyu: false,
    zemin: Color(0xFFF4F4F6),
    kart: Color(0xFFFFFFFF),
    dugme: Color(0xFFFEFEFE),
    cip: Color(0xFFEAEAEC),
    kareZemin: Color(0xFFEAEAEC),
    yazi: Color(0xFF161616),
    ikincil: Color(0xFF6C6C71),
    silik: Color(0xFF9B9BA0),
    vurgu: Color(0xFF161616),
    vurguUstu: Color(0xFFFFFFFF),
    cam: Color(0xC7FFFFFF),
    camKenar: Color(0x14000000),
    secili: Color(0x14000000),
    panel: Color(0xFFFEFEFE),
    panelKutu: Color(0xFFEAEAEC),
    panelSecili: Color(0xFFDEDEE2),
    cizgi: Color(0xFFE2E2E6),
    harfZemin: Color(0xFFEAEAEC),
    harf: Color(0xFF161616),
    sil: Color(0xFFD23B22),
    yaziSecim: Color(0x807FB2FF),
    baloncuk: Color(0xFFFFFFFF),
    golge: Color(0x26000000),
    karartma: Color(0x40000000),
  );

  /// Vurgu rengini bu temada okunacak tona çevirir.
  Color ton(VurguRenk r) => koyu ? r.acikTon : r.koyuTon;

  @override
  Renkler copyWith() => this;

  @override
  Renkler lerp(covariant Renkler? other, double t) =>
      t < .5 || other == null ? this : other;
}

extension RenkErisimi on BuildContext {
  Renkler get renk => Theme.of(this).extension<Renkler>()!;
}
