import 'package:flutter/material.dart';

import '../kitaplik/kitaplik_parcalari.dart';
import '../ortak/parcalar.dart';
import '../ortak/simgeler.dart';

/// Takvim sekmesi. İçeriği v0.0.6'da gelecek.
class TakvimSayfasi extends StatelessWidget {
  const TakvimSayfasi({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      MediaQuery.paddingOf(context).top + 18,
      20,
      110,
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BuyukBaslik('Takvim'),
        Expanded(
          child: Center(
            child: BosYazi(
              simge: S.takvim,
              baslik: 'Takvim yakında',
              alt: 'Bu bölüm sonraki sürümlerde açılacak',
            ),
          ),
        ),
      ],
    ),
  );
}
