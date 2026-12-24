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
    this.hap = false,
  });

  final AracAyarlari araclar;
  final bool cetvel;
  final bool kilitli;
  final VoidCallback ekle;
  final ValueChanged<Arac> arac;
  final VoidCallback cetvelDegis;
  final VoidCallback kilitDegis;

  /// Tablette yüzen hap biçimi.
  final bool hap;
  static const hapBoyu = 55.0;
  static const hapEni = 560.0;

  /// Hapta aracın orta noktası; kutusu onun yanında açılır.
  static double aracYeri(Arac? a) => switch (a) {
    null => 34,
    Arac.kalem => 85,
    Arac.fosforlu => 136,
    Arac.silgi => 187,
    Arac.sec => 238,
    Arac.lazer => 321,
    Arac.stil => 372,
    Arac.sekil => 423,
  };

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
    if (hap) {
      return Cam(
        kose: hapBoyu / 2,
        golge: true,
        child: SizedBox(
          height: hapBoyu,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(hapBoyu / 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                children: [
                  for (final (i, w) in l.indexed) ...[
                    if (i > 0) const SizedBox(width: 9),
                    if (i == 5)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: w,
                      )
                    else
                      w,
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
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
