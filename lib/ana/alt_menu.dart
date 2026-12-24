import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'kabuk.dart';

/// Hap biçimli buzlu cam menü ve sağındaki yuvarlak + düğmesi.
class AltMenu extends StatelessWidget {
  const AltMenu({
    super.key,
    required this.sekme,
    required this.onSekme,
    required this.acik,
    required this.onArti,
    this.dikey = false,
  });

  final Sekme sekme;
  final ValueChanged<Sekme> onSekme;

  /// + penceresi açıkken düğme X olur.
  final bool acik;
  final VoidCallback onArti;

  /// Yatay tabletin solunda duran biçim.
  final bool dikey;

  static const _sekmeler = [
    (Sekme.ana, S.ev, 'Ana sayfa'),
    (Sekme.kitaplik, S.kitaplik, 'Kitaplık'),
    (Sekme.gorevler, S.gorevler, 'Görevler'),
    (Sekme.takvim, S.takvim, 'Takvim'),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final sekmeler = [
      for (final (s, simge, ad) in _sekmeler)
        if (dikey)
          SizedBox(height: 69, child: _sekmeDugmesi(r, s, simge, ad.tr))
        else
          Expanded(child: _sekmeDugmesi(r, s, simge, ad.tr)),
    ];
    if (dikey) {
      return SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Cam(
              kose: 33,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: sekmeler,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _arti(r),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              Expanded(
                child: Cam(
                  kose: 33,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Row(children: sekmeler),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _arti(r),
            ],
          ),
        ),
      ),
    );
  }

  Widget _arti(Renkler r) => GecisteSol(
    child: Dokun(
      etiket: acik ? 'Kapat'.tr : 'Ekle'.tr,
      onTap: onArti,
      child: Container(
        width: 66,
        height: 66,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: r.vurgu, shape: BoxShape.circle),
        child: AnimatedRotation(
          turns: acik ? .125 : 0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: Simge(S.arti, boyut: 31, renk: r.vurguUstu),
        ),
      ),
    ),
  );

  Widget _sekmeDugmesi(Renkler r, Sekme s, SimgeVeri simge, String ad) {
    final secili = s == sekme;
    return Dokun(
      etiket: ad,
      secili: secili,
      onTap: () => onSekme(s),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: secili ? r.secili : r.secili.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(27),
          border: Border.all(
            color: secili
                ? r.yazi.withValues(alpha: .28)
                : r.yazi.withValues(alpha: 0),
          ),
        ),
        child: Simge(
          simge,
          boyut: 26,
          dolu: secili,
          renk: secili ? r.vurgu : r.yazi.withValues(alpha: .8),
        ),
      ),
    );
  }
}
