import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ayarlar/lisanslar.dart';
import '../notlar/not_sayfasi.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// v0.0.1'in ana ekranı: son değişen üstte, sade not listesi.
class NotListesi extends StatelessWidget {
  const NotListesi({super.key});

  Future<void> _yeni(BuildContext context) async {
    final gezgin = Navigator.of(context);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final s = await context.depoOku.sayfaEkle(SayfaTuru.not);
    await gezgin.push(NotSayfasi.yol(s.id, yeni: true));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final notlar = context.depo.sayfalar;
    final kenar = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, kenar.top + 14, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const Expanded(child: BuyukBaslik('Notlar')),
                        YuvarlakDugme(
                          simge: r.koyu ? S.ay : S.gunes,
                          etiket: r.koyu
                              ? 'Açık temaya geç'
                              : 'Koyu temaya geç',
                          onTap: () => context.depoOku.ayarYaz(
                            'tema',
                            r.koyu
                                ? TemaSecimi.acik.name
                                : TemaSecimi.koyu.name,
                          ),
                        ),
                        const SizedBox(width: 8),
                        YuvarlakDugme(
                          simge: S.ucNokta,
                          etiket: 'Lisanslar',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const LisanslarSayfasi(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (notlar.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 110),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Simge(S.notKagidi, boyut: 44, renk: r.silik),
                            const SizedBox(height: 14),
                            Text(
                              'Henüz not yok',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: r.yazi,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'İlk notun için + düğmesine dokun',
                              style: TextStyle(fontSize: 14, color: r.ikincil),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, kenar.bottom + 110),
                    sliver: SliverList.builder(
                      itemCount: notlar.length,
                      itemBuilder: (_, i) => _NotSatiri(notlar[i]),
                    ),
                  ),
              ],
            ),
            Positioned(
              right: 16,
              bottom: kenar.bottom + 20,
              child: Dokun(
                etiket: 'Yeni not',
                onTap: () => _yeni(context),
                child: Container(
                  width: 66,
                  height: 66,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: r.vurgu,
                    shape: BoxShape.circle,
                  ),
                  child: Simge(S.arti, boyut: 30, renk: r.vurguUstu),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotSatiri extends StatelessWidget {
  const _NotSatiri(this.not);
  final Sayfa not;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      onTap: () => Navigator.of(context).push(NotSayfasi.yol(not.id)),
      kucul: .985,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Center(
                child: Simge(S.notKagidi, boyut: 25, renk: r.ikincil),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    not.gorunenAd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: r.yazi,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    gunYazisi(not.degisme),
                    style: TextStyle(fontSize: 13.5, color: r.ikincil),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
