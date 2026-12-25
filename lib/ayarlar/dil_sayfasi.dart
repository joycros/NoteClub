import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../veri/depo.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import 'ayar_parcalari.dart';

/// Ayarlar satırında görünen kısa hali.
String dilYazisi(Depo d) =>
    (d.ayar('dil') ?? '').isEmpty ? 'Telefonun dili'.tr : Dil.simdi.ad;

/// Uygulamanın dili. Elle seçilen dil, telefonun dili değişse de kalır.
class DilSayfasi extends StatelessWidget {
  const DilSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.depo;
    final secili = d.ayar('dil') ?? '';
    Widget satir(String kod, String ad, [String? alt]) => Semantics(
      inMutuallyExclusiveGroup: true,
      checked: secili == kod,
      child: AyarSatiri(
        ad: ad,
        aciklama: alt,
        sag: SecimYuvarlagi(secili == kod, boyut: 24),
        onTap: () => d.ayarYaz('dil', kod),
      ),
    );
    // Türkçe ile İngilizce başta, diğerleri kendi adlarına göre sırada.
    final diller = [
      Dil.tr,
      Dil.en,
      ...[
        for (final x in Dil.values)
          if (x != Dil.tr && x != Dil.en) x,
      ]..sort((a, b) => a.ad.compareTo(b.ad)),
    ];
    return AltSayfa(
      baslik: 'Dil'.tr,
      children: [
        AyarKarti(
          cizgiBasi: 16,
          children: [satir('', 'Telefonun dili'.tr, Dil.telefonunki().ad)],
        ),
        AyarKarti(
          cizgiBasi: 16,
          children: [for (final x in diller) satir(x.kod, x.ad)],
        ),
      ],
    );
  }
}
