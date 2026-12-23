import 'package:flutter/material.dart';

import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_araclari.dart';
import 'cizim_simgeleri.dart';
import 'murekkep.dart';

/// Alttaki araç şeridi. İlk dokunuş aracı seçer, seçiliyken dokunmak
/// kutusunu açar.
class CizimSeridi extends StatelessWidget {
  const CizimSeridi({
    super.key,
    required this.araclar,
    required this.cetvel,
    required this.kilitli,
    required this.ekle,
    required this.arac,
    required this.cetvelDegis,
    required this.kilitDegis,
  });

  final AracAyarlari araclar;
  final bool cetvel;
  final bool kilitli;
  final VoidCallback ekle;
  final ValueChanged<Arac> arac;
  final VoidCallback cetvelDegis;
  final VoidCallback kilitDegis;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, a = araclar;
    Color c(int i) => Murekkep.ornek(i, koyu: r.koyu);

    Widget dugme(String ad, Widget simge, bool secili, VoidCallback f) => Dokun(
      etiket: ad,
      secili: secili,
      onTap: f,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: secili ? r.panelSecili : r.panelSecili.withValues(alpha: 0),
        ),
        child: simge,
      ),
    );
    Widget araci(Arac x, CizimSimgesi s, {Color? renk, Gradient? gecis}) =>
        dugme(
          x.ad,
          CizimSimge(s, yazi: r.yazi, renk: renk, gecis: gecis),
          a.arac == x,
          () => arac(x),
        );
    final l = [
      dugme('Ekle', Simge(S.arti, boyut: 24, renk: r.yazi), false, ekle),
      araci(Arac.kalem, CizimSimgesi.kalem, renk: c(a.kalem.renk)),
      araci(Arac.fosforlu, CizimSimgesi.fosforlu, renk: c(a.fosforlu.renk)),
      araci(Arac.silgi, CizimSimgesi.silgi),
      araci(Arac.sec, CizimSimgesi.kement),
      Container(width: 1, height: 24, color: r.panelSecili),
      araci(
        Arac.lazer,
        CizimSimgesi.lazer,
        renk: c(a.lazerRengi),
        gecis: a.gokkusagi ? gokkusagi : null,
      ),
      araci(Arac.stil, CizimSimgesi.stil, renk: c(a.stilRengi)),
      araci(Arac.sekil, CizimSimgesi.sekil),
      dugme(
        'Cetvel',
        CizimSimge(CizimSimgesi.cetvel, yazi: r.yazi),
        cetvel,
        cetvelDegis,
      ),
      dugme(
        kilitli ? 'Sayfanın kilidini aç' : 'Sayfayı kilitle',
        CizimSimge(CizimSimgesi.kilit, yazi: r.yazi),
        kilitli,
        kilitDegis,
      ),
    ];
    return Container(
      color: r.panel,
      height: 58,
      child: LayoutBuilder(
        builder: (_, k) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: k.maxWidth - 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, w) in l.indexed) ...[
                  if (i > 0) const SizedBox(width: 7),
                  w,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
