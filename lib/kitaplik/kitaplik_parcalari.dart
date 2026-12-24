import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'klasor_simgesi.dart';

SimgeVeri turSimgesi(SayfaTuru t) => switch (t) {
  SayfaTuru.not => S.notKagidi,
  SayfaTuru.cizim => S.cizim,
  SayfaTuru.ses => S.ses,
  SayfaTuru.resim => S.resim,
  SayfaTuru.pdf => S.pdf,
};

/// Satırın solundaki işaret: simge seçilmemişse ince gri tür simgesi,
/// seçilmişse gri kare içinde simge ve sağ altında küçük tür simgesi.
class SayfaIsareti extends StatelessWidget {
  const SayfaIsareti(this.sayfa, {super.key});
  final Sayfa sayfa;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final v = secilenSimgeler[sayfa.simge];
    if (v == null) {
      return SizedBox.square(
        dimension: 46,
        child: Center(
          child: Simge(turSimgesi(sayfa.tur), boyut: 25, renk: r.ikincil),
        ),
      );
    }
    final c = sayfa.renk == null ? r.yazi : r.ton(VurguRenk.bul(sayfa.renk));
    return SizedBox.square(
      dimension: 46,
      child: CustomPaint(
        painter: _KareBoyaci(r.kareZemin),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(child: Simge(v, boyut: 24, renk: c)),
            PositionedDirectional(
              end: -7,
              bottom: -5,
              child: Simge(turSimgesi(sayfa.tur), boyut: 18, renk: r.yazi),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sağ alt köşesinde küçük simgeye yer açılmış yuvarlak kare.
class _KareBoyaci extends CustomPainter {
  _KareBoyaci(this.renk);
  final Color renk;

  @override
  void paint(Canvas canvas, Size size) {
    final kare = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
      );
    final oyuk = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width - 15, size.height - 17, 30, 30),
          const Radius.circular(8),
        ),
      );
    canvas.drawPath(
      Path.combine(PathOperation.difference, kare, oyuk),
      Paint()..color = renk,
    );
  }

  @override
  bool shouldRepaint(_KareBoyaci e) => e.renk != renk;
}

/// Satırın altındaki küçük yazı: tarih, ses ve PDF'te ek bilgi.
String sayfaAltYazisi(Sayfa s) {
  final ek = switch (s.tur) {
    SayfaTuru.ses =>
      s.ek['sure'] is int
          ? sureYazisi(Duration(milliseconds: s.ek['sure']! as int))
          : null,
    SayfaTuru.pdf =>
      s.ek['sayfa'] is int ? '{0} sayfa'.trp([s.ek['sayfa']]) : null,
    SayfaTuru.resim =>
      s.ek['adet'] is int ? '{0} resim'.trp([s.ek['adet']]) : null,
    _ => null,
  };
  return [gunYazisi(s.degisme), ?ek].join(', ');
}

/// Kitaplıktaki kutusuz sayfa satırı.
class SayfaSatiri extends StatelessWidget {
  const SayfaSatiri(
    this.sayfa, {
    super.key,
    required this.onTap,
    this.onBasili,
    this.secimde = false,
    this.secili = false,
    this.altYazi,
    this.acik = false,
  });
  final Sayfa sayfa;
  final VoidCallback onTap;
  final VoidCallback? onBasili;

  /// Seçim açıkken sağda yuvarlak görünür.
  final bool secimde;
  final bool secili;

  /// Tarih yerine gösterilecek yazı (aramada bulunan satır gibi).
  final InlineSpan? altYazi;

  /// Yandaki bölmede açık duran sayfa.
  final bool acik;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      onTap: onTap,
      onLongPress: onBasili,
      secili: secimde ? secili : (acik ? true : null),
      kucul: .985,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        decoration: BoxDecoration(
          color: secili || acik ? r.kart : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              SayfaIsareti(sayfa),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sayfa.gorunenAd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: r.yazi,
                      ),
                    ),
                    Text.rich(
                      altYazi ?? TextSpan(text: sayfaAltYazisi(sayfa)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: r.ikincil,
                      ),
                    ),
                  ],
                ),
              ),
              if (context.depo.sayfaKilitli(sayfa))
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10),
                  child: KilitIsareti(boyut: 18),
                ),
              if (secimde)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10),
                  child: SecimYuvarlagi(secili),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Klasör kartı: solda klasör, sağda ad ve sayfa sayısı.
class KlasorKarti extends StatelessWidget {
  const KlasorKarti(
    this.klasor, {
    super.key,
    required this.onTap,
    this.onBasili,
    this.secimde = false,
    this.secili = false,
  });
  final Klasor klasor;
  final VoidCallback onTap;
  final VoidCallback? onBasili;
  final bool secimde;
  final bool secili;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      onTap: onTap,
      onLongPress: onBasili,
      secili: secimde ? secili : null,
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: r.kart,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            width: 1.6,
            color: secili ? r.vurgu : r.vurgu.withValues(alpha: 0),
          ),
        ),
        child: Row(
          children: [
            KlasorSimgesi(klasor.renk),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    klasor.ad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: r.yazi,
                    ),
                  ),
                  Text(
                    '{0} sayfa'.trp([
                      context.depo.klasorSayfaSayisi(klasor.id),
                    ]),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: r.ikincil,
                    ),
                  ),
                ],
              ),
            ),
            if (klasor.kilitli)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 6),
                child: KilitIsareti(),
              ),
            if (secimde)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 6),
                child: SecimYuvarlagi(secili, boyut: 22),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kilitli sayfa ve klasörün yanındaki küçük kilit.
class KilitIsareti extends StatelessWidget {
  const KilitIsareti({super.key, this.boyut = 17});
  final double boyut;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Kilitli'.tr,
    child: Simge(S.kilit, boyut: boyut, renk: context.renk.ikincil),
  );
}

/// Seçim yuvarlağı: boşken halka, seçiliyken dolu ve tikli.
class SecimYuvarlagi extends StatelessWidget {
  const SecimYuvarlagi(this.secili, {super.key, this.boyut = 26});
  final bool secili;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: secili ? r.vurgu : r.vurgu.withValues(alpha: 0),
        border: Border.all(width: 1.8, color: secili ? r.vurgu : r.silik),
      ),
      child: secili
          ? Simge(S.tik, boyut: boyut * .62, kalinlik: 2.6, renk: r.vurguUstu)
          : null,
    );
  }
}

/// Klasör kartlarını genişliğe göre iki ya da daha çok sütuna dizer.
class KlasorIzgarasi extends StatelessWidget {
  const KlasorIzgarasi({
    super.key,
    required this.klasorler,
    required this.kart,
    this.dikeyde = 3,
  });
  final List<Klasor> klasorler;

  /// Dikey tabletteki sütun sayısı.
  final int dikeyde;
  final Widget Function(Klasor) kart;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = context.duzen == Duzen.dikey
          ? dikeyde
          : (c.maxWidth / (context.duzen.tablet ? 250 : 175)).round().clamp(
              2,
              6,
            );
      const ara = 8.0;
      final w = (c.maxWidth - ara * (n - 1)) / n;
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: ara,
          runSpacing: ara,
          children: [
            for (final k in klasorler) SizedBox(width: w, child: kart(k)),
          ],
        ),
      );
    },
  );
}

/// Boş liste için sade yazı.
class BosYazi extends StatelessWidget {
  const BosYazi({
    super.key,
    required this.simge,
    required this.baslik,
    this.alt,
  });
  final SimgeVeri simge;
  final String baslik;
  final String? alt;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Simge(simge, boyut: 42, renk: r.silik),
        const SizedBox(height: 14),
        Text(
          baslik,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: r.yazi,
          ),
        ),
        if (alt != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              alt!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: r.ikincil),
            ),
          ),
      ],
    );
  }
}
