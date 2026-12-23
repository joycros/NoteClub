import 'package:flutter/material.dart';

import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/surum.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'ayar_parcalari.dart';
import 'lisanslar.dart';

class AyarlarSayfasi extends StatelessWidget {
  const AyarlarSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final koyu = context.renk.koyu;
    return AltSayfa(
      baslik: 'Ayarlar',
      children: [
        AyarKarti(
          baslik: 'Görünüm',
          children: [
            AyarSatiri(
              simge: S.ay,
              ad: 'Tema',
              sag: SecimHapi(
                genis: false,
                secenekler: {
                  for (final t in [TemaSecimi.koyu, TemaSecimi.acik]) t: t.ad,
                },
                secili: koyu ? TemaSecimi.koyu : TemaSecimi.acik,
                onSec: (t) => context.depoOku.ayarYaz('tema', t.name),
              ),
            ),
          ],
        ),
        AyarKarti(
          baslik: 'Hakkında',
          children: [
            const AyarSatiri(
              simge: S.bilgi,
              ad: 'Sürüm',
              deger: uygulamaSurumu,
            ),
            AyarSatiri(
              simge: S.notKagidi,
              ad: 'Lisanslar',
              ok: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LisanslarSayfasi(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
