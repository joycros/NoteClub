import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../gorevler/gorev_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';

/// Bir ayın günleri; hafta Pazartesi başlar, komşu ayların günleri soluktur.
class AyIzgarasi extends StatelessWidget {
  const AyIzgarasi({
    super.key,
    required this.ay,
    required this.secili,
    required this.onSec,
    this.noktalar = const {},
    this.satirBoyu = 57,
  });

  final DateTime ay;
  final DateTime secili;
  final ValueChanged<DateTime> onSec;
  final Map<DateTime, List<VurguRenk>> noktalar;
  final double satirBoyu;

  static DateTime ilkGun(DateTime ay) => haftaBasi(DateTime(ay.year, ay.month));

  static int haftaSayisi(DateTime ay) {
    final son = DateTime(ay.year, ay.month + 1, 0);
    return (gunFarki(ilkGun(ay), son) ~/ 7) + 1;
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, ilk = ilkGun(ay), bugun = DateTime.now();
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final g in kisaGunler)
                Expanded(
                  child: Text(
                    g,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: r.yazi.withValues(alpha: .7),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var h = 0; h < haftaSayisi(ay); h++)
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: _gun(
                      r,
                      DateTime(ilk.year, ilk.month, ilk.day + h * 7 + i),
                      bugun,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _gun(Renkler r, DateTime g, DateTime bugun) {
    final s = gunFarki(g, secili) == 0, bu = g.month == ay.month;
    final n = noktalar[g] ?? const [];
    return Dokun(
      etiket: n.isEmpty ? uzunGun(g) : '{0}, iş var'.trp([uzunGun(g)]),
      secili: s,
      onTap: () => onSec(g),
      child: SizedBox(
        height: satirBoyu,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 50,
            height: 52,
            decoration: BoxDecoration(
              color: s ? r.vurgu : r.vurgu.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(18),
              // Seçili değilse bugünün yeri ince çizgiyle bellidir.
              border: !s && gunFarki(g, bugun) == 0
                  ? Border.all(color: r.silik, width: 1.4)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 5),
                Text(
                  '${g.day}',
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: s ? FontWeight.w700 : FontWeight.w400,
                    color: s
                        ? r.vurguUstu
                        : bu
                        ? r.yazi
                        : r.silik,
                  ),
                ),
                const SizedBox(height: 2),
                RenkNoktalari(n, koyuZemin: s ? !r.koyu : r.koyu),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ay değiştiren iki ok.
class AyOklari extends StatelessWidget {
  const AyOklari({super.key, required this.degis});
  final ValueChanged<int> degis;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (ad, simge, n) in [
        ('Önceki ay'.tr, S.geriOk, -1),
        ('Sonraki ay'.tr, S.ileriOk, 1),
      ])
        Dokun(
          etiket: ad,
          onTap: () => degis(n),
          child: SizedBox(
            width: 46,
            height: 48,
            child: Center(
              child: Simge(simge, boyut: 26, renk: context.renk.yazi),
            ),
          ),
        ),
    ],
  );
}
