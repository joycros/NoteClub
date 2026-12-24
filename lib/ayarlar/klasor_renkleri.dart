import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../veri/depo.dart';
import 'ayar_parcalari.dart';

Map<String, String> get _yeni => {
  'sirayla': 'Sırayla'.tr,
  'rastgele': 'Rastgele'.tr,
  'ayni': 'Hep aynı renk'.tr,
};

/// Ayarlar satırında görünen kısa hali.
String klasorRengiYazisi(Depo d) =>
    _yeni[d.ayar('klasor_rengi')] ?? 'Sırayla'.tr;

/// Yeni klasörün rengi nasıl seçilsin? Var olan klasörler değişmez.
class KlasorRenkleriSayfasi extends StatelessWidget {
  const KlasorRenkleriSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.depo, r = context.renk;
    Widget satir(String ad, bool secili, String anahtar, String deger) =>
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: secili,
          child: AyarSatiri(
            ad: ad,
            sag: SecimYuvarlagi(secili, boyut: 24),
            onTap: () => d.ayarYaz(anahtar, deger),
          ),
        );
    final yeni = d.ayar('klasor_rengi') ?? 'sirayla';
    final kendi = d.ayar('alt_klasor_rengi') == 'kendi';
    final renk = VurguRenk.bul(d.ayar('klasor_rengi_secilen'));
    return AltSayfa(
      baslik: 'Klasör renkleri'.tr,
      children: [
        AyarKarti(
          baslik: 'Yeni klasör'.tr,
          cizgiBasi: 16,
          children: [
            for (final MapEntry(:key, :value) in _yeni.entries)
              satir(value, yeni == key, 'klasor_rengi', key),
            if (yeni == 'ayni')
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final v in VurguRenk.values)
                      Dokun(
                        etiket: 'Renk: {0}'.trp([v.okunus]),
                        secili: v == renk,
                        onTap: () => d.ayarYaz('klasor_rengi_secilen', v.ad),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: v.acikTon,
                            border: Border.all(
                              width: 3,
                              strokeAlign: BorderSide.strokeAlignOutside,
                              color: v == renk
                                  ? r.yazi
                                  : r.yazi.withValues(alpha: 0),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        AyarKarti(
          baslik: 'Alt klasör'.tr,
          cizgiBasi: 16,
          children: [
            satir('Üst klasörün rengi'.tr, !kendi, 'alt_klasor_rengi', 'ust'),
            satir('Kendi rengi'.tr, kendi, 'alt_klasor_rengi', 'kendi'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Yalnız bundan sonra açtığın klasörleri etkiler. Bir klasörün '
                    'rengini tek tek değiştirmek için üstüne basılı tut, Diğer’e '
                    'dokun.'
                .tr,
            style: TextStyle(fontSize: 13.5, height: 1.45, color: r.ikincil),
          ),
        ),
      ],
    );
  }
}
