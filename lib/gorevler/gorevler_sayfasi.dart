import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'gorev_parcalari.dart';

class GorevlerSayfasi extends StatefulWidget {
  const GorevlerSayfasi({super.key});

  @override
  State<GorevlerSayfasi> createState() => _GorevlerSayfasiState();
}

class _GorevlerSayfasiState extends State<GorevlerSayfasi> {
  /// Eski bitenler liste uzamasın diye önce gizlidir.
  static const _ilkBiten = 10;
  bool _hepsi = false;

  Future<void> _temizle(int n) async {
    final evet = await onayla(
      context,
      baslik: 'Bitenler silinsin mi?'.tr,
      metin: '{0} biten görev kalıcı olarak silinir.'.trp([n]),
      evet: 'Sil'.tr,
    );
    if (evet && mounted) await context.depoOku.bitenleriSil();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, simdi = DateTime.now();
    final g = context.depo.gorevGruplari(simdi);
    final biten = _hepsi ? g.biten : g.biten.take(_ilkBiten).toList();
    final yatay = context.duzen == Duzen.yatay;
    final bos = g.bugun.isEmpty && g.yaklasan.isEmpty && g.biten.isEmpty;
    const baslik = [BuyukBaslik('Görevler'), SizedBox(height: 16)];
    final bugun = <Widget>[
      if (bos)
        Padding(
          padding: EdgeInsets.only(top: MediaQuery.sizeOf(context).height * .2),
          child: BosYazi(
            simge: S.gorevler,
            baslik: 'Henüz görev yok'.tr,
            alt: 'Eklemek için + düğmesine dokun'.tr,
          ),
        )
      else
        _Halka(kalan: g.bugun.length, tamam: g.tamam),
      if (g.bugun.isNotEmpty) _Grup('Bugün'.tr),
      for (final x in g.bugun)
        () {
          final gecti = gunFarki(x.gun, simdi) > 0;
          final alt = gorevAltYazisi(x, gunlu: gecti || x.saat == null);
          return GorevKarti(x, key: ValueKey(x.id), alt: alt, gecti: gecti);
        }(),
    ];
    final sonra = <Widget>[
      if (g.yaklasan.isNotEmpty) _Grup('Yaklaşan'.tr),
      for (final x in g.yaklasan)
        GorevKarti(x, key: ValueKey(x.id), alt: gorevAltYazisi(x)),
      if (g.biten.isNotEmpty)
        _Grup(
          'Biten'.tr,
          sag: Dokun(
            etiket: 'Bitenleri temizle'.tr,
            onTap: () => _temizle(g.biten.length),
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(
                  'Temizle'.tr,
                  style: TextStyle(fontSize: 14.5, color: r.ikincil),
                ),
              ),
            ),
          ),
        ),
      for (final x in biten)
        GorevKarti(x, key: ValueKey(x.id), alt: gorevAltYazisi(x)),
      if (biten.length < g.biten.length)
        Dokun(
          etiket: 'Hepsini göster'.tr,
          onTap: () => setState(() => _hepsi = true),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                'Hepsini göster ({0})'.trp([g.biten.length]),
                style: TextStyle(fontSize: 15, color: r.ikincil),
              ),
            ),
          ),
        ),
    ];
    final dolgu = EdgeInsetsDirectional.fromSTEB(
      16,
      MediaQuery.paddingOf(context).top + 18,
      yatay ? 24 : 16,
      altMenuBoslugu(context),
    );
    // Yatay tablet: solda bugün, sağda yaklaşan ve biten.
    if (yatay && !bos) {
      return ListView(
        padding: dolgu,
        children: [
          ...baslik,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: bugun)),
              const SizedBox(width: 28),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(0, -22),
                  child: Column(children: sonra),
                ),
              ),
            ],
          ),
        ],
      );
    }
    final parcalar = [...baslik, ...bugun, ...sonra];
    return Ortala(
      child: ListView.builder(
        padding: dolgu,
        itemCount: parcalar.length,
        itemBuilder: (_, i) => parcalar[i],
      ),
    );
  }
}

class _Grup extends StatelessWidget {
  const _Grup(this.ad, {this.sag});
  final String ad;
  final Widget? sag;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(5, 22, 5, 9),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              ad,
              style: TextStyle(
                fontFamily: baslikYazi,
                fontWeight: FontWeight.w700,
                fontSize: 21,
                height: 1.25,
                color: context.renk.yazi,
              ),
            ),
          ),
        ),
        ?sag,
      ],
    ),
  );
}

/// Bugünün tamamlanma halkası.
class _Halka extends StatelessWidget {
  const _Halka({required this.kalan, required this.tamam});
  final int kalan;
  final int tamam;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, toplam = kalan + tamam;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(21, 19, 18, 19),
      decoration: BoxDecoration(
        color: r.kart,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: toplam == 0 ? 0 : tamam / toplam),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CustomPaint(
              size: const Size.square(60),
              painter: _HalkaBoyaci(
                v,
                r.ton(VurguRenk.yesil),
                r.koyu ? const Color(0xFF3A3A3C) : const Color(0xFFE2E2E6),
              ),
            ),
          ),
          const SizedBox(width: 19),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  toplam == 0
                      ? 'Bugün görevin yok'.tr
                      : kalan == 0
                      ? 'Bugünkü görevler bitti'.tr
                      : 'Bugün {0} görevin var'.trp([kalan]),
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w600,
                    color: r.yazi,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  toplam == 0
                      ? 'Yaklaşanlar aşağıda'.tr
                      : '{0} / {1} tamamlandı'.trp([tamam, toplam]),
                  style: TextStyle(fontSize: 14, color: r.ikincil),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HalkaBoyaci extends CustomPainter {
  _HalkaBoyaci(this.oran, this.renk, this.zemin);
  final double oran;
  final Color renk;
  final Color zemin;

  @override
  void paint(Canvas t, Size b) {
    final r = (Offset.zero & b).deflate(4.5);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..color = zemin;
    t.drawOval(r, p);
    if (oran > 0) {
      t.drawArc(r, -math.pi / 2, 2 * math.pi * oran, false, p..color = renk);
    }
  }

  @override
  bool shouldRepaint(_HalkaBoyaci e) =>
      e.oran != oran || e.renk != renk || e.zemin != zemin;
}
