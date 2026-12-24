import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import 'kayit_denetimi.dart';

/// Kayıt sürerken ana sayfalarda alt menünün üstünde duran küçük hap;
/// dokununca kaydın sayfasına döner.
class KayitHapi extends StatelessWidget {
  const KayitHapi({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: KayitDenetimi.ornek,
    builder: (context, _) {
      final k = KayitDenetimi.ornek, r = context.renk;
      if (!k.suruyor || k.sayfaId == null) return const SizedBox.shrink();
      return Dokun(
        etiket:
            '${k.duraklatildi ? 'Ses kaydı durakladı'.tr : 'Ses kaydı sürüyor'.tr}, '
            '${sureYazisi(k.sure)}, ${'sayfasını aç'.tr}',
        onTap: () => sayfaAc(context, k.sayfaId!),
        child: Cam(
          kose: 22,
          golge: true,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 16),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: k.duraklatildi ? r.silik : r.ton(VurguRenk.mercan),
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  '${k.duraklatildi ? 'Durakladı'.tr : 'Kaydediliyor'.tr}  '
                  '${sureYazisi(k.sure)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: r.yazi,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 18),
              ],
            ),
          ),
        ),
      );
    },
  );
}
