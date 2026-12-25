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
    this.oku,
    this.okuma = false,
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

  /// PDF'te okumaya döndürür; yalnız PDF'te vardır.
  final VoidCallback? oku;

  /// PDF okunuyor, elde araç yok.
  final bool okuma;

  /// Tablette yüzen hap biçimi.
  final bool hap;
  static const hapBoyu = 55.0;
  static double hapEni({required bool pdf}) => pdf ? 641 : 590;

  /// Hapta aracın orta noktası; kutusu onun yanında açılır.
  static double aracYeri(
    AracAyarlari a, {
    required bool ekle,
    required bool pdf,
  }) {
    if (ekle) return 34;
    final i = seritteki(a).indexWhere((x) => x.arac == a.arac);
    return 85 + 51.0 * ((i < 0 ? 0 : i) + (pdf ? 1 : 0));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, a = araclar;
    final kagitKoyu = KagitTonu.of(context);
    Color c(int i) => Murekkep.ornek(i, koyu: kagitKoyu);

    Widget dugme(String ad, Widget simge, bool secili, VoidCallback f) => Dokun(
      etiket: ad,
      secili: secili,
      onTap: f,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: secili ? r.panelSecili : r.panelSecili.withValues(alpha: 0),
        ),
        child: simge,
      ),
    );
    Widget araci(SeritAraci x) {
      final simge = CizimSimge(
        x.simge,
        yazi: r.yazi,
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
        SeritAraci.cetvel => dugme(x.ad, simge, cetvel, cetvelDegis),
        SeritAraci.kilit => dugme(
          kilitli ? 'Sayfanın kilidini aç'.tr : 'Sayfayı kilitle'.tr,
          simge,
          kilitli,
          kilitDegis,
        ),
        _ => dugme(
          x.ad,
          simge,
          !okuma && a.arac == x.arac,
          () => arac(x.arac!),
        ),
      };
    }

    final l = [
      dugme('Ekle'.tr, Simge(S.arti, boyut: 24, renk: r.yazi), false, ekle),
      if (oku case final f?)
        dugme('Okuma hali'.tr, Simge(S.oku, boyut: 24, renk: r.yazi), okuma, f),
      for (final x in seritteki(a)) araci(x),
    ];
    final son = [
      Container(width: 1, height: 24, color: r.panelSecili),
      dugme(
        'Araç şeridini düzenle'.tr,
        Simge(S.seritDuzeni, boyut: 22, renk: r.yazi),
        false,
        duzenle,
      ),
    ];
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
                  for (final (i, w) in [...l, ...son].indexed) ...[
                    if (i > 0) const SizedBox(width: 9),
                    w,
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      color: r.panel,
      height: 58,
      child: LayoutBuilder(
        builder: (_, k) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: k.maxWidth - 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, w) in [...l, ...son].indexed) ...[
                  if (i > 0) const SizedBox(width: 7),
                  w,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
