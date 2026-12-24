import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../alanlar/alan_menusu.dart';
import '../alanlar/alan_rozeti.dart';
import '../kitaplik/arama_sayfasi.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'ana_bolumler.dart';
import 'bugun_bolumu.dart';
import 'kabuk.dart';
import 'kaldigin_yer.dart';
import 'sol_menu.dart';

class AnaSayfa extends StatelessWidget {
  const AnaSayfa({super.key});

  @override
  Widget build(BuildContext context) {
    final depo = context.depo;
    final bolumler = [
      for (final b in depo.anaBolumler)
        if (b.acik) b.bolum,
    ];
    Widget parca(AnaBolum b) => switch (b) {
      AnaBolum.bugun => const BugunBolumu(),
      AnaBolum.kaldiginYer => const KaldiginYer(),
      AnaBolum.kitaplik => const _KitaplikBolumu(),
      AnaBolum.sabitlenenler => const _Sabitlenenler(),
    };
    final bosMu = Padding(
      padding: const EdgeInsets.only(top: 120),
      child: BosYazi(
        simge: S.surguler,
        baslik: 'Bütün bölümler kapalı'.tr,
        alt: 'Sol üstteki menüden açabilirsin'.tr,
      ),
    );
    final dolgu = EdgeInsets.fromLTRB(
      ekKenar(context),
      MediaQuery.paddingOf(context).top + 10,
      ekKenar(context),
      altMenuBoslugu(context),
    );
    if (context.duzen != Duzen.yatay) {
      return ListView(
        padding: dolgu,
        children: [
          const _UstSira(),
          const SizedBox(height: 26),
          for (final b in bolumler) parca(b),
          if (bolumler.isEmpty) bosMu,
        ],
      );
    }
    // Yatay tablet: solda gün ve klasörler, sağda sayfalar.
    const solda = {AnaBolum.bugun, AnaBolum.kitaplik};
    final sol = [
      for (final b in bolumler)
        if (solda.contains(b)) parca(b),
    ];
    final sag = [
      for (final b in bolumler)
        if (!solda.contains(b)) parca(b),
    ];
    return ListView(
      padding: dolgu,
      children: [
        const _UstSiraYatay(),
        const SizedBox(height: 22),
        if (bolumler.isEmpty)
          bosMu
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (l, pay) in [(sol, 57), (sag, 62)])
                if (l.isNotEmpty)
                  Expanded(
                    flex: pay,
                    child: Column(children: l),
                  ),
            ],
          ),
      ],
    );
  }
}

/// Çalışma alanının adı; dokununca alanlar menüsü açılır.
class _AlanHapi extends StatelessWidget {
  const _AlanHapi();

  @override
  Widget build(BuildContext context) {
    final r = context.renk, a = context.depo.alan;
    final ust = MediaQuery.paddingOf(context).top + 70;
    return Dokun(
      etiket: 'Çalışma alanı: {0}'.trp([a.ad]),
      onTap: () => alanMenusuAc(context, ust: ust),
      child: Container(
        height: 50,
        padding: const EdgeInsetsDirectional.fromSTEB(9, 0, 21, 0),
        decoration: BoxDecoration(
          color: r.dugme.withValues(alpha: r.koyu ? .8 : 1),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: r.camKenar),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AlanRozeti(ad: a.ad, simge: a.simge, renk: a.renk),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                a.ad,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: r.yazi,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UstSiraYatay extends StatelessWidget {
  const _UstSiraYatay();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 24, 0),
      child: Row(
        children: [
          const Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _AlanHapi(),
            ),
          ),
          const SizedBox(width: 20),
          Dokun(
            etiket: 'Ara'.tr,
            kucul: .985,
            onTap: () => Navigator.of(context).push(AramaSayfasi.yol()),
            child: Container(
              width: 340,
              height: 51,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: r.kart,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  Simge(S.ara, boyut: 21, renk: r.ikincil),
                  const SizedBox(width: 12),
                  Text(
                    'Ara'.tr,
                    style: TextStyle(fontSize: 16, color: r.ikincil),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UstSira extends StatelessWidget {
  const _UstSira();

  @override
  Widget build(BuildContext context) {
    final menuUstu = MediaQuery.paddingOf(context).top + 70;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          YuvarlakDugme(
            simge: S.kutucuk,
            etiket: 'Menü'.tr,
            boyut: 50,
            simgeBoyut: 27,
            onTap: () => solMenuAc(context, ust: menuUstu),
          ),
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: _AlanHapi(),
              ),
            ),
          ),
          YuvarlakDugme(
            simge: S.ara,
            etiket: 'Ara'.tr,
            boyut: 50,
            simgeBoyut: 25,
            onTap: () => Navigator.of(context).push(AramaSayfasi.yol()),
          ),
        ],
      ),
    );
  }
}

/// Ana sayfadaki bölüm başlığı.
class BolumBasligi extends StatelessWidget {
  const BolumBasligi(this.metin, {super.key, this.sag, this.onSag});
  final String metin;
  final String? sag;
  final VoidCallback? onSag;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 16, 9),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                metin,
                style: TextStyle(
                  fontFamily: baslikYazi,
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  height: 1.3,
                  color: r.yazi,
                ),
              ),
            ),
          ),
          if (sag != null)
            Dokun(
              etiket: '$metin, $sag',
              onTap: onSag,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      sag!,
                      style: TextStyle(fontSize: 14.5, color: r.ikincil),
                    ),
                    const SizedBox(width: 3),
                    Simge(S.ileriOk, boyut: 19, renk: r.ikincil),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bölüm boşken görünen tek satırlık açıklama.
class BolumBos extends StatelessWidget {
  const BolumBos(this.metin, {super.key});
  final String metin;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(horizontal: 16),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    decoration: BoxDecoration(
      color: context.renk.kart,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Text(
      metin,
      style: TextStyle(fontSize: 14.5, color: context.renk.ikincil),
    ),
  );
}

class _KitaplikBolumu extends StatelessWidget {
  const _KitaplikBolumu();

  @override
  Widget build(BuildContext context) {
    final l = context.depo.klasorler();
    final kabuk = Kabuk.of(context);
    return Column(
      children: [
        BolumBasligi(
          'Kitaplık'.tr,
          sag: 'Hepsi'.tr,
          onSag: () => kabuk.klasorAc(null),
        ),
        if (l.isEmpty)
          BolumBos('Klasörlerin burada görünür'.tr)
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlasorIzgarasi(
              dikeyde: 2,
              klasorler: l,
              kart: (k) => KlasorKarti(k, onTap: () => kabuk.klasorAc(k.id)),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Sabitlenenler extends StatelessWidget {
  const _Sabitlenenler();

  @override
  Widget build(BuildContext context) {
    final l = context.depo.sabitlenenler;
    return Column(
      children: [
        BolumBasligi('Sabitlenenler'.tr),
        if (l.isEmpty)
          BolumBos('Sabitlediğin sayfalar burada durur'.tr)
        else
          for (final s in l)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SayfaSatiri(s, onTap: () => sayfaAc(context, s.id)),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}
