import 'package:flutter/material.dart';

import '../ana/kabuk.dart';
import '../gorevler/gorev_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'ay_izgarasi.dart';

class TakvimSayfasi extends StatefulWidget {
  const TakvimSayfasi({super.key});

  @override
  State<TakvimSayfasi> createState() => _TakvimSayfasiState();
}

class _TakvimSayfasiState extends State<TakvimSayfasi> {
  DateTime? _ay;

  void _degis(int n) => setState(() {
    final a = _ay ?? DateTime.now();
    _ay = DateTime(a.year, a.month + n);
  });

  void _bugun() {
    Kabuk.of(context).takvimGunu.value = null;
    setState(() => _ay = null);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, depo = context.depo, simdi = DateTime.now();
    final kabuk = Kabuk.of(context);
    return ValueListenableBuilder(
      valueListenable: kabuk.takvimGunu,
      builder: (context, secilen, _) {
        final gun = secilen ?? gunBasi(simdi);
        final ay = _ay ?? DateTime(gun.year, gun.month);
        final ilk = AyIzgarasi.ilkGun(ay);
        final isler = depo.gununIsleri(gun);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 18,
            16,
            altMenuBoslugu(context),
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Dokun(
                    etiket: '${aylar[ay.month - 1]} ${ay.year}, bugüne dön',
                    kucul: .99,
                    onTap: _bugun,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: BuyukBaslik('${aylar[ay.month - 1]} ${ay.year}'),
                    ),
                  ),
                ),
                AyOklari(degis: _degis),
              ],
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() > 150) _degis(v < 0 ? 1 : -1);
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 19, 10, 12),
                decoration: BoxDecoration(
                  color: r.kart,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.topCenter,
                  child: AyIzgarasi(
                    ay: ay,
                    secili: gun,
                    noktalar: depo.gunRenkleri(
                      ilk,
                      DateTime(ilk.year, ilk.month, ilk.day + 41),
                    ),
                    onSec: (g) {
                      kabuk.takvimGunu.value = gunFarki(g, simdi) == 0
                          ? null
                          : g;
                      setState(() => _ay = DateTime(g.year, g.month));
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 24, 5, 10),
              child: Semantics(
                header: true,
                child: Text(
                  isGunu(gun),
                  style: TextStyle(
                    fontFamily: baslikYazi,
                    fontWeight: FontWeight.w700,
                    fontSize: 21,
                    height: 1.25,
                    color: r.yazi,
                  ),
                ),
              ),
            ),
            if (isler.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: r.kart,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  'Bu gün için bir şey yok',
                  style: TextStyle(fontSize: 15, color: r.ikincil),
                ),
              ),
            for (final g in isler) _Is(g, key: ValueKey(g.id)),
          ],
        );
      },
    );
  }
}

class _Is extends StatelessWidget {
  const _Is(this.g, {super.key});
  final Gorev g;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, c = r.ton(g.renk);
    final tur = g.etkinlik ? 'Etkinlik' : 'Görev';
    final alt = g.bitti ? '$tur, bitti' : tur;
    return Dokun(
      etiket: [
        if (g.saat != null) saatYazisi(g.saat!),
        g.ad,
        alt,
        'düzenle',
      ].join(', '),
      kucul: .98,
      onTap: () => gorevAc(context, g),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: const BoxConstraints(minHeight: 74),
        decoration: BoxDecoration(
          color: r.kart,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: g.saat == null
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c,
                          ),
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          saatYazisi(g.saat!),
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: c,
                          ),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 12, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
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
                      style: TextStyle(fontSize: 13.5, color: r.ikincil),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
