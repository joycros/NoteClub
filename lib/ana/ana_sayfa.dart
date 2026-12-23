import 'package:flutter/material.dart';

import '../alanlar/alan_menusu.dart';
import '../alanlar/alan_rozeti.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../kitaplik/sayfa_ac.dart';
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
    return ListView(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 10,
        bottom: altMenuBoslugu(context),
      ),
      children: [
        const _UstSira(),
        const SizedBox(height: 26),
        for (final b in bolumler)
          switch (b) {
            AnaBolum.bugun => const BugunBolumu(),
            AnaBolum.kaldiginYer => const KaldiginYer(),
            AnaBolum.kitaplik => const _KitaplikBolumu(),
            AnaBolum.sabitlenenler => const _Sabitlenenler(),
          },
        if (bolumler.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 120),
            child: BosYazi(
              simge: S.surguler,
              baslik: 'Bütün bölümler kapalı',
              alt: 'Sol üstteki menüden açabilirsin',
            ),
          ),
      ],
    );
  }
}

class _UstSira extends StatelessWidget {
  const _UstSira();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final a = context.depo.alan;
    final menuUstu = MediaQuery.paddingOf(context).top + 70;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          YuvarlakDugme(
            simge: S.kutucuk,
            etiket: 'Menü',
            boyut: 50,
            simgeBoyut: 27,
            onTap: () => solMenuAc(context, ust: menuUstu),
          ),
          Expanded(
            child: Center(
              child: Dokun(
                etiket: 'Çalışma alanı: ${a.ad}',
                onTap: () => alanMenusuAc(context, ust: menuUstu),
                child: Container(
                  height: 50,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.fromLTRB(9, 0, 21, 0),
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
              ),
            ),
          ),
          YuvarlakDugme(
            simge: S.ara,
            etiket: 'Ara',
            boyut: 50,
            simgeBoyut: 25,
            onTap: () => yakinda(context, 'Arama'),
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
      padding: const EdgeInsets.fromLTRB(18, 0, 16, 9),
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
          'Kitaplık',
          sag: 'Hepsi',
          onSag: () {
            kabuk.acikKlasor.value = null;
            kabuk.sekmeSec(Sekme.kitaplik);
          },
        ),
        if (l.isEmpty)
          const BolumBos('Klasörlerin burada görünür')
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: KlasorIzgarasi(
              klasorler: l,
              kart: (k) => KlasorKarti(
                k,
                onTap: () {
                  kabuk.acikKlasor.value = k.id;
                  kabuk.sekmeSec(Sekme.kitaplik);
                },
              ),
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
        const BolumBasligi('Sabitlenenler'),
        if (l.isEmpty)
          const BolumBos('Sabitlediğin sayfalar burada durur')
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
