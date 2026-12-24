import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../gorevler/gorev_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'ay_izgarasi.dart';
import 'ay_tablosu.dart';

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

  /// Tablette tek hafta da gösterilebilir.
  bool get _haftalik => context.depoOku.ayar('takvim') == 'hafta';
  DateTime? _hafta;

  void _haftaDegis(int n) => setState(() {
    final h = _hafta ?? haftaBasi(DateTime.now());
    _hafta = DateTime(h.year, h.month, h.day + n * 7);
  });

  void _bugun() {
    Kabuk.of(context).takvimGunu.value = null;
    setState(() => _ay = _hafta = null);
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
        if (context.duzen.tablet) return _tablet(gun, ay, isler);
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
                    etiket: '{0}, bugüne dön'.trp([ayYili(ay)]),
                    kucul: .99,
                    onTap: _bugun,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: BuyukBaslik(ayYili(ay)),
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
            if (isler.isEmpty) const _BosGun(),
            for (final g in isler) _Is(g, key: ValueKey(g.id)),
          ],
        );
      },
    );
  }

  Widget _tablet(DateTime gun, DateTime ay, List<Gorev> isler) {
    final r = context.renk, depo = context.depo, simdi = DateTime.now();
    final kabuk = Kabuk.of(context), yatay = context.duzen == Duzen.yatay;
    final haftalik = _haftalik;
    final hafta = haftalik ? _hafta ?? haftaBasi(gun) : null;
    // Hafta iki aya yayılırsa çoğunun olduğu ay yazılır.
    final ad = hafta == null
        ? ay
        : DateTime(hafta.year, hafta.month, hafta.day + 3);
    void kaydir(int n) => haftalik ? _haftaDegis(n) : _degis(n);
    final ust = MediaQuery.paddingOf(context).top;

    final baslik = Row(
      children: [
        Expanded(
          child: Semantics(
            onIncrease: () => kaydir(1),
            onDecrease: () => kaydir(-1),
            child: Dokun(
              etiket: '{0}, bugüne dön'.trp([ayYili(ad)]),
              kucul: .99,
              onTap: _bugun,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: BuyukBaslik(ayYili(ad)),
              ),
            ),
          ),
        ),
        for (final (ad, h) in [('Ay'.tr, false), ('Hafta'.tr, true)]) ...[
          const SizedBox(width: 8),
          Cip(
            ad,
            secili: haftalik == h,
            onTap: () {
              _ay = DateTime(gun.year, gun.month);
              _hafta = null;
              depo.ayarYaz('takvim', h ? 'hafta' : 'ay');
            },
          ),
        ],
      ],
    );
    final tablo = GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 150) kaydir(v < 0 ? 1 : -1);
      },
      child: AyTablosu(
        ay: ay,
        hafta: hafta,
        secili: gun,
        isler: depo.gununIsleri,
        onSec: (g) {
          kabuk.takvimGunu.value = gunFarki(g, simdi) == 0 ? null : g;
          setState(() {
            _ay = DateTime(g.year, g.month);
            _hafta = haftaBasi(g);
          });
        },
      ),
    );
    final yakin = gunFarki(simdi, gun).abs() < 2;
    final gunBasligi = Padding(
      padding: const EdgeInsets.fromLTRB(5, 0, 5, 12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                yakin ? isGunu(gun) : gunler[gun.weekday - 1],
                style: TextStyle(
                  fontFamily: baslikYazi,
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  height: 1.25,
                  color: r.yazi,
                ),
              ),
            ),
          ),
          Text(
            gunAyYazisi(gun),
            style: TextStyle(fontSize: 15.5, color: r.ikincil),
          ),
        ],
      ),
    );
    final liste = [
      if (isler.isEmpty) const _BosGun(),
      for (final g in isler) _Is(g, key: ValueKey(g.id)),
    ];

    if (yatay) {
      return Padding(
        padding: EdgeInsetsDirectional.fromSTEB(16, ust + 10, 24, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 7,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + 26,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 5),
                      child: baslik,
                    ),
                    const SizedBox(height: 14),
                    Expanded(child: tablo),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 3,
              child: ListView(
                padding: const EdgeInsets.only(top: 74, bottom: 28),
                children: [gunBasligi, ...liste],
              ),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(28, ust + 18, 28, altMenuBoslugu(context)),
      children: [
        baslik,
        const SizedBox(height: 14),
        SizedBox(
          height: MediaQuery.sizeOf(context).height * (haftalik ? .4 : .56),
          child: tablo,
        ),
        const SizedBox(height: 24),
        gunBasligi,
        ...liste,
      ],
    );
  }
}

/// Gün boşken.
class _BosGun extends StatelessWidget {
  const _BosGun();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.renk.kart,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      'Bu gün için bir şey yok'.tr,
      style: TextStyle(fontSize: 15, color: context.renk.ikincil),
    ),
  );
}

class _Is extends StatelessWidget {
  const _Is(this.g, {super.key});
  final Gorev g;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, c = r.ton(g.renk);
    final tur = g.etkinlik ? 'Etkinlik'.tr : 'Görev'.tr;
    final alt = g.bitti ? '{0}, bitti'.trp([tur]) : tur;
    return Dokun(
      etiket: [
        if (g.saat != null) saatYazisi(g.saat!),
        g.ad,
        alt,
        'düzenle'.tr,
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
                padding: const EdgeInsetsDirectional.only(start: 18),
                child: g.saat == null
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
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
                        alignment: AlignmentDirectional.centerStart,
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
                padding: const EdgeInsetsDirectional.fromSTEB(0, 12, 18, 12),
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
