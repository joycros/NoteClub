import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_araclari.dart';
import 'cizim_simgeleri.dart';
import 'murekkep.dart';
import 'serit_duzeni.dart';

/// Alttaki araç şeridi. İlk dokunuş aracı seçer, seçiliyken dokunmak
/// kutusunu açar.
class CizimSeridi extends StatelessWidget {
  const CizimSeridi({
    super.key,
    required this.araclar,
    required this.cetvel,
    required this.kilitli,
    required this.ekle,
    required this.arac,
    required this.cetvelDegis,
    required this.kilitDegis,
    required this.duzenle,
    required this.gez,
    required this.gezinme,
    required this.okuma,
    this.hap = false,
  });

  final AracAyarlari araclar;
  final bool cetvel;
  final bool kilitli;
  final VoidCallback ekle;
  final ValueChanged<Arac> arac;
  final VoidCallback cetvelDegis;
  final VoidCallback kilitDegis;
  final VoidCallback duzenle;

  final VoidCallback gez;

  /// Gezinme açık: ekran kalemi de çizmez, sayfa yalnız kayar ve büyür.
  final bool gezinme;

  /// Elde araç yok, sayfaya bakılıyor.
  final bool okuma;

  /// Tablette yüzen hap biçimi.
  final bool hap;
  static const hapBoyu = 55.0;
  static const hapEni = 641.0;
  static const yukseklik = 50.0;

  /// Hapta aracın orta noktası; kutusu onun yanında açılır.
  static double aracYeri(AracAyarlari a, {required bool ekle}) {
    if (ekle) return 34;
    final i = seritteki(a).indexWhere((x) => x.arac == a.arac);
    return 136 + 51.0 * (i < 0 ? 0 : i);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, a = araclar;
    final kagitKoyu = KagitTonu.of(context);
    Color c(int i) => Murekkep.ornek(i, koyu: kagitKoyu);

    Color yazi(bool secili) => r.yazi.withValues(alpha: secili ? 1 : .85);

    /// Not şeridindeki tuşlar gibi: seçilince arkasına köşeleri yumuşak kare
    /// gelir.
    Widget dugme(String ad, Widget simge, bool secili, VoidCallback f) => Dokun(
      etiket: ad,
      secili: secili,
      onTap: f,
      child: SizedBox(
        width: hap ? 42 : 44,
        height: hap ? 42 : yukseklik,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: hap ? 38 : 36,
            height: hap ? 38 : 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: secili
                  ? r.panelSecili
                  : r.panelSecili.withValues(alpha: 0),
            ),
            child: simge,
          ),
        ),
      ),
    );
    Widget araci(SeritAraci x) {
      final secili = switch (x) {
        SeritAraci.cetvel => cetvel,
        SeritAraci.kilit => kilitli,
        _ => !okuma && a.arac == x.arac,
      };
      final simge = CizimSimge(
        x.simge,
        yazi: yazi(secili),
        zemin: secili ? r.panelSecili : r.panel,
        renk: switch (x) {
          SeritAraci.kalem => c(a.kalem.renk),
          SeritAraci.fosforlu => c(a.fosforlu.renk),
          SeritAraci.lazer => c(a.lazerRengi),
          SeritAraci.stil => c(a.stilRengi),
          _ => null,
        },
        gecis: x == SeritAraci.lazer && a.gokkusagi ? gokkusagi : null,
      );
      return switch (x) {
        SeritAraci.cetvel => dugme(x.ad, simge, secili, cetvelDegis),
        SeritAraci.kilit => dugme(
          kilitli ? 'Sayfanın kilidini aç'.tr : 'Sayfayı kilitle'.tr,
          simge,
          secili,
          kilitDegis,
        ),
        _ => dugme(x.ad, simge, secili, () => arac(x.arac!)),
      };
    }

    final l = [
      dugme('Ekle'.tr, Simge(S.arti, renk: yazi(false)), false, ekle),
      dugme('Gezinme'.tr, Simge(S.el, renk: yazi(gezinme)), gezinme, gez),
      for (final x in seritteki(a)) araci(x),
    ];
    final duzen = dugme(
      'Araç şeridini düzenle'.tr,
      Simge(S.seritDuzeni, renk: yazi(false)),
      false,
      duzenle,
    );
    if (hap) {
      return Cam(
        kose: hapBoyu / 2,
        golge: true,
        // Koyu temada beyaz PDF'in üstünde seçili araç seçilebilsin.
        renk: r.koyu ? const Color(0xE61B1B1C) : null,
        child: SizedBox(
          height: hapBoyu,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(hapBoyu / 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                children: [
                  for (final (i, w) in [
                    ...l,
                    Container(width: 1, height: 24, color: r.panelSecili),
                    duzen,
                  ].indexed) ...[if (i > 0) const SizedBox(width: 9), w],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      height: yukseklik,
      decoration: BoxDecoration(
        color: r.panel,
        border: Border(top: BorderSide(color: r.cizgi)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Row(
          children: [
            ...l,
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              color: r.panelSecili,
            ),
            duzen,
          ],
        ),
      ),
    );
  }
}
