import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../gorevler/gorev_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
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
    final renkler = context.depo.gunRenkleri(
      hafta,
      DateTime(hafta.year, hafta.month, hafta.day + 6),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: BuyukBaslik(
                  gunFarki(gun, bugun) == 0
                      ? 'Bugün'.tr
                      : gunler[gun.weekday - 1],
                  boyut: 34,
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                // Büyük yazıda tarih iki satıra iner, başlığa yer kalır.
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .48,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    uzunGun(gun),
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 15, color: r.ikincil),
                  ),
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
                    renkler:
                        renkler[DateTime(
                          hafta.year,
                          hafta.month,
                          hafta.day + i,
                        )] ??
                        const [],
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
        _Isler(gun),
        const SizedBox(height: 28),
      ],
    );
  }
}

class _Gun extends StatelessWidget {
  const _Gun({
    required this.gun,
    required this.renkler,
    required this.secili,
    required this.onTap,
  });
  final DateTime gun;
  final List<VurguRenk> renkler;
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
              // Çok dar ekranda sayı ikiye bölünmesin, küçülsün.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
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
              const SizedBox(height: 2),
              RenkNoktalari(renkler, koyuZemin: secili ? !r.koyu : r.koyu),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seçili günün işleri tek kartta.
class _Isler extends StatelessWidget {
  const _Isler(this.gun);
  final DateTime gun;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, l = context.depo.gununIsleri(gun);
    if (l.isEmpty) return BolumBos('Bu gün için görev yok'.tr);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: r.kart,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          for (final g in l)
            Row(
              children: [
                g.etkinlik ? EtkinlikIsareti(g) : GorevKutusu(g),
                Expanded(child: _satir(context, r, g)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _satir(BuildContext context, Renkler r, Gorev g) => Dokun(
    etiket: [
      g.ad,
      if (g.saat != null) saatYazisi(g.saat!),
      'düzenle'.tr,
    ].join(', '),
    kucul: .98,
    onTap: () => gorevAc(context, g),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(0, 6, 16, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                g.ad,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: gorevYazisi(r, g),
              ),
            ),
            if (g.saat != null && !g.bitti) ...[
              const SizedBox(width: 10),
              Text(
                saatYazisi(g.saat!),
                style: TextStyle(fontSize: 14.5, color: r.ikincil),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
