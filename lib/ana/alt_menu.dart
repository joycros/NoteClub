import 'package:flutter/material.dart';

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
  });

  final Sekme sekme;
  final ValueChanged<Sekme> onSekme;

  /// + penceresi açıkken düğme X olur.
  final bool acik;
  final VoidCallback onArti;

  static const _sekmeler = [
    (Sekme.ana, S.ev, 'Ana sayfa'),
    (Sekme.kitaplik, S.kitaplik, 'Kitaplık'),
    (Sekme.gorevler, S.gorevler, 'Görevler'),
    (Sekme.takvim, S.takvim, 'Takvim'),
  ];

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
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
                    child: Row(
                      children: [
                        for (final (s, simge, ad) in _sekmeler)
                          Expanded(child: _sekmeDugmesi(r, s, simge, ad)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Dokun(
                etiket: acik ? 'Kapat' : 'Ekle',
                onTap: onArti,
                child: Container(
                  width: 66,
                  height: 66,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: r.vurgu,
                    shape: BoxShape.circle,
                  ),
                  child: AnimatedRotation(
                    turns: acik ? .125 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Simge(S.arti, boyut: 31, renk: r.vurguUstu),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
