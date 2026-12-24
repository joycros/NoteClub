import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../cizim/cizim_onizleme.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../resim/resim_onizleme.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kitaplik_parcalari.dart';

/// "Kutular" görünümünde bir sayfa: üstte küçük önizleme, altta ad ve tarih.
class SayfaKutusu extends StatelessWidget {
  const SayfaKutusu(
    this.sayfa, {
    super.key,
    required this.onTap,
    required this.onBasili,
    this.secimde = false,
    this.secili = false,
  });

  final Sayfa sayfa;
  final VoidCallback onTap;
  final VoidCallback onBasili;
  final bool secimde;
  final bool secili;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final v = secilenSimgeler[sayfa.simge];
    return Dokun(
      onTap: onTap,
      onLongPress: onBasili,
      secili: secimde ? secili : null,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: r.kart,
          borderRadius: BorderRadius.circular(22),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            width: 1.6,
            color: secili ? r.vurgu : r.vurgu.withValues(alpha: 0),
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _onizleme(r, context.depo.sayfaKilitli(sayfa))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sayfa.gorunenAd,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                                color: r.yazi,
                              ),
                            ),
                            Text(
                              sayfaAltYazisi(sayfa),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: r.ikincil,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Simge(
                        v ?? turSimgesi(sayfa.tur),
                        boyut: 20,
                        renk: v == null
                            ? r.ikincil
                            : sayfa.renk == null
                            ? r.yazi
                            : r.ton(VurguRenk.bul(sayfa.renk)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (secimde)
              PositionedDirectional(
                end: 10,
                top: 10,
                child: SecimYuvarlagi(secili, boyut: 24),
              ),
          ],
        ),
      ),
    );
  }

  /// Kilitli sayfanın içeriği önizlemede görünmez.
  Widget _onizleme(Renkler r, bool kilitli) => Container(
    margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
    padding: sayfa.tur == SayfaTuru.not
        ? const EdgeInsets.fromLTRB(11, 10, 11, 0)
        : EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: r.koyu ? const Color(0xFF262626) : const Color(0xFFF1F1F3),
      borderRadius: BorderRadius.circular(17),
    ),
    child: kilitli
        ? Center(
            child: Semantics(
              label: 'Kilitli'.tr,
              child: Simge(S.kilit, boyut: 34, renk: r.silik),
            ),
          )
        : sayfa.tur == SayfaTuru.not && sayfa.ozet.isNotEmpty
        ? ClipRect(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Text(
                sayfa.ozet.length > 400
                    ? sayfa.ozet.substring(0, 400)
                    : sayfa.ozet,
                maxLines: 9,
                overflow: TextOverflow.fade,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.45,
                  color: r.yazi.withValues(alpha: .7),
                ),
              ),
            ),
          )
        : sayfa.tur == SayfaTuru.cizim || sayfa.tur == SayfaTuru.pdf
        ? Padding(
            padding: const EdgeInsets.only(bottom: 1),
            child: CizimOnizleme(
              cizimId: sayfa.id,
              kutu: true,
              yoksa: _simge(r),
            ),
          )
        : sayfa.tur == SayfaTuru.resim
        ? ResimOnizleme(sayfa, yoksa: _simge(r))
        : _simge(r),
  );

  Widget _simge(Renkler r) =>
      Center(child: Simge(turSimgesi(sayfa.tur), boyut: 36, renk: r.silik));
}
