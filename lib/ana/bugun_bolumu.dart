import 'package:flutter/material.dart';

import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import 'ana_sayfa.dart';

/// Hafta şeridi ve seçilen günün görevleri.
class BugunBolumu extends StatefulWidget {
  const BugunBolumu({super.key});

  @override
  State<BugunBolumu> createState() => _BugunBolumuState();
}

class _BugunBolumuState extends State<BugunBolumu> {
  DateTime? _secilen;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final bugun = gunBasi(DateTime.now());
    final gun = _secilen ?? bugun;
    final hafta = haftaBasi(bugun);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: BuyukBaslik(
                  gunFarki(gun, bugun) == 0 ? 'Bugün' : gunler[gun.weekday - 1],
                  boyut: 34,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  uzunGun(gun),
                  style: TextStyle(fontSize: 15, color: r.ikincil),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _Gun(
                    gun: DateTime(hafta.year, hafta.month, hafta.day + i),
                    secili: gunFarki(hafta, gun) == i,
                    onTap: () => setState(() {
                      final g = DateTime(
                        hafta.year,
                        hafta.month,
                        hafta.day + i,
                      );
                      _secilen = gunFarki(g, bugun) == 0 ? null : g;
                    }),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        const BolumBos('Bu gün için görev yok'),
        const SizedBox(height: 28),
      ],
    );
  }
}

class _Gun extends StatelessWidget {
  const _Gun({required this.gun, required this.secili, required this.onTap});
  final DateTime gun;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final c = secili ? r.vurguUstu : r.yazi;
    return Dokun(
      etiket: uzunGun(gun),
      secili: secili,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 78,
        decoration: BoxDecoration(
          color: secili ? r.vurgu : r.kart,
          borderRadius: BorderRadius.circular(24),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Column(
            children: [
              const SizedBox(height: 9),
              Text(
                kisaGunler[gun.weekday - 1],
                style: TextStyle(
                  fontSize: 12.5,
                  color: secili ? c : r.yazi.withValues(alpha: .75),
                ),
              ),
              Text(
                '${gun.day}',
                style: TextStyle(
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
