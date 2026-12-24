import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'gorev_penceresi.dart';

/// Görevin renkli kutusu; dokununca biter ya da geri açılır.
class GorevKutusu extends StatelessWidget {
  const GorevKutusu(this.g, {super.key});
  final Gorev g;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, c = r.ton(g.renk);
    return Dokun(
      etiket: g.bitti
          ? '{0}, bitti. Geri aç'.trp([g.ad])
          : '{0}, bitir'.trp([g.ad]),
      secili: g.bitti,
      onTap: () => context.depoOku.gorevTamamla(g.id, !g.bitti),
      child: SizedBox(
        width: 58,
        height: 56,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: g.bitti ? c : c.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: c, width: 2.4),
            ),
            child: g.bitti
                ? Center(
                    child: Simge(
                      S.tik,
                      boyut: 19,
                      kalinlik: 2.6,
                      renk: r.koyu ? const Color(0xFF161616) : Colors.white,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Etkinliğin kutu yerine takvim simgesi.
class EtkinlikIsareti extends StatelessWidget {
  const EtkinlikIsareti(this.g, {super.key});
  final Gorev g;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 58,
    height: 56,
    child: Center(
      child: Simge(S.takvim, boyut: 25, renk: context.renk.ton(g.renk)),
    ),
  );
}

TextStyle gorevYazisi(Renkler r, Gorev g, {double boyut = 16.5}) => TextStyle(
  fontSize: boyut,
  height: 1.3,
  color: g.bitti ? r.silik : r.yazi,
  decoration: g.bitti ? TextDecoration.lineThrough : null,
  decorationColor: r.silik,
);

void gorevAc(BuildContext context, Gorev g) =>
    Kabuk.of(context).pencereAc(GorevPenceresi(gorev: g, etkinlik: g.etkinlik));

/// Görevler sayfasındaki kart.
class GorevKarti extends StatelessWidget {
  const GorevKarti(this.g, {super.key, required this.alt, this.gecti = false});
  final Gorev g;
  final String alt;

  /// Günü geçmiş, bitmemiş.
  final bool gecti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: r.kart,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          GorevKutusu(g),
          Expanded(
            child: Dokun(
              etiket: '{0}, {1}, düzenle'.trp([g.ad, alt]),
              kucul: .98,
              onTap: () => gorevAc(context, g),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 70),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 11, 18, 11),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.ad,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: gorevYazisi(r, g),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        alt,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: gecti ? r.sil : r.ikincil,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gün altındaki renkli noktalar.
class RenkNoktalari extends StatelessWidget {
  const RenkNoktalari(this.renkler, {super.key, this.koyuZemin});
  final List<VurguRenk> renkler;

  /// Seçili gün zemini temanın tersidir; nokta tonu ona göre seçilir.
  final bool? koyuZemin;

  @override
  Widget build(BuildContext context) {
    final koyu = koyuZemin ?? context.renk.koyu;
    return SizedBox(
      height: 7,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final c in renkler)
            Container(
              width: 6.4,
              height: 6.4,
              margin: const EdgeInsets.symmetric(horizontal: 1.6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: koyu ? c.acikTon : c.koyuTon,
              ),
            ),
        ],
      ),
    );
  }
}

String gorevAltYazisi(Gorev g, {bool gunlu = true}) => [
  if (gunlu) isGunu(g.gun),
  if (g.saat != null) saatYazisi(g.saat!),
].join(', ');
