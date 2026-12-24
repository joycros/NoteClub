import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../kilit/kilit.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'arama_sayfasi.dart';
import 'kitaplik_ayari.dart';
import 'kitaplik_menusu.dart';
import 'kitaplik_parcalari.dart';
import 'klasor_penceresi.dart';
import 'klasor_simgesi.dart';
import 'sayfa_ac.dart';
import 'sayfa_kutusu.dart';

/// Kitaplık sekmesi. Klasörler iç içedir; açık klasörü [KabukState] tutar.
class KitaplikSayfasi extends StatelessWidget {
  const KitaplikSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final kabuk = Kabuk.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        kabuk.acikKlasor,
        kabuk.secim,
        kabuk.bolmeSayaci,
        // Klasör yeniden kilitlenince listeden çıkılır.
        Kilit.ornek,
      ]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, k) => Padding(
          // Yatay tablette sağ taraf açık sayfanındır.
          padding: EdgeInsetsDirectional.only(
            end: context.duzen == Duzen.yatay
                ? k.maxWidth - (KabukState.listeSonu - KabukState.menuEni)
                : 0,
          ),
          child: _Icerik(
            // Klasör değişince kaydırma başa döner, süzgeç sıfırlanır.
            key: ValueKey((context.depo.alan.id, kabuk.gecerliKlasor)),
            klasorId: kabuk.gecerliKlasor,
          ),
        ),
      ),
    );
  }
}

class _Icerik extends StatefulWidget {
  const _Icerik({super.key, required this.klasorId});
  final String? klasorId;

  @override
  State<_Icerik> createState() => _IcerikState();
}

class _IcerikState extends State<_Icerik> {
  SayfaTuru? _suzgec;

  static String _yokYazisi(SayfaTuru t) => switch (t) {
    SayfaTuru.not => 'Notlar burada yok'.tr,
    SayfaTuru.cizim => 'Çizimler burada yok'.tr,
    SayfaTuru.ses => 'Sesler burada yok'.tr,
    SayfaTuru.resim => 'Resimler burada yok'.tr,
    SayfaTuru.pdf => 'PDF’ler burada yok'.tr,
  };

  static Map<SayfaTuru?, String> get _suzgecler => {
    null: 'Tümü'.tr,
    SayfaTuru.not: 'Notlar'.tr,
    SayfaTuru.cizim: 'Çizimler'.tr,
    SayfaTuru.ses: 'Sesler'.tr,
    SayfaTuru.resim: 'Resimler'.tr,
    SayfaTuru.pdf: 'PDF’ler'.tr,
  };

  @override
  Widget build(BuildContext context) {
    final depo = context.depo;
    final kabuk = Kabuk.of(context);
    final secim = kabuk.secim;
    final id = widget.klasorId;
    final klasor = depo.klasorBul(id);
    final klasorler = _suzgec == null
        ? depo.siraliKlasor(depo.klasorler(ustId: id))
        : const <Klasor>[];
    final sayfalar = depo.sirali(
      _suzgec == null
          ? depo.klasorSayfalari(id)
          : depo.turunSayfalari(_suzgec!, id),
    );
    final kutular = depo.gorunum == Gorunum.kutular;
    final acik = context.duzen == Duzen.yatay ? bolmedekiSayfa() : null;

    void sayfayaDokun(Sayfa s) =>
        secim.acik ? secim.sayfaDegis(s.id) : sayfaAc(context, s.id);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            ekKenar(context),
            MediaQuery.paddingOf(context).top + 10,
            ekKenar(context),
            0,
          ),
          sliver: SliverList.list(
            children: [
              _UstSira(
                klasorId: id,
                onMenu: (dugme) => kitaplikMenusuAc(
                  context,
                  dugme: dugme,
                  klasorEkle: () => klasorPenceresi(context, ustId: id),
                  sec: secim.baslat,
                ),
              ),
              const SizedBox(height: 12),
              _Baslik(klasor),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final MapEntry(:key, :value) in _suzgecler.entries)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Cip(
                          value,
                          secili: _suzgec == key,
                          onTap: () => setState(() => _suzgec = key),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (klasorler.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: KlasorIzgarasi(
                    klasorler: klasorler,
                    kart: (k) => KlasorKarti(
                      k,
                      secimde: secim.acik,
                      secili: secim.klasorSecili(k.id),
                      onTap: () => secim.acik
                          ? secim.klasorDegis(k.id)
                          : kabuk.klasorAc(k.id),
                      onBasili: () => secim.klasorDegis(k.id),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (kutular)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16 + ekKenar(context)),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent:
                    150 + MediaQuery.textScalerOf(context).scale(52),
              ),
              itemCount: sayfalar.length,
              itemBuilder: (_, i) => SayfaKutusu(
                sayfalar[i],
                secimde: secim.acik,
                secili: secim.sayfaSecili(sayfalar[i].id),
                onTap: () => sayfayaDokun(sayfalar[i]),
                onBasili: () => secim.sayfaDegis(sayfalar[i].id),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 16 + ekKenar(context)),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                // Dikey tablette iki sütun.
                crossAxisCount: context.duzen == Duzen.dikey ? 2 : 1,
                crossAxisSpacing: 14,
                mainAxisExtent: MediaQuery.textScalerOf(context).scale(43) + 21,
              ),
              itemCount: sayfalar.length,
              itemBuilder: (_, i) => SayfaSatiri(
                sayfalar[i],
                acik: sayfalar[i].id == acik,
                secimde: secim.acik,
                secili: secim.sayfaSecili(sayfalar[i].id),
                onTap: () => sayfayaDokun(sayfalar[i]),
                onBasili: () => secim.sayfaDegis(sayfalar[i].id),
              ),
            ),
          ),
        if (klasorler.isEmpty && sayfalar.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 100, 24, 0),
              child: BosYazi(
                simge: _suzgec == null ? S.kitaplik : turSimgesi(_suzgec!),
                baslik: _suzgec != null
                    ? _yokYazisi(_suzgec!)
                    : klasor == null
                    ? 'Kitaplığın boş'.tr
                    : 'Bu klasör boş'.tr,
                alt: 'Eklemek için + düğmesine dokun'.tr,
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: altMenuBoslugu(context))),
      ],
    );
  }
}

/// Dokunulabilir klasör yolu, arama ve ⋯ düğmeleri.
class _UstSira extends StatelessWidget {
  const _UstSira({required this.klasorId, required this.onMenu});
  final String? klasorId;

  /// Düğmenin ekrandaki yeriyle çağrılır.
  final ValueChanged<Rect> onMenu;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final kabuk = Kabuk.of(context);
    final yol = depo.klasorYolu(klasorId);
    Widget parca(String ad, String? id, bool son) => Dokun(
      etiket: son ? ad : '{0} klasörüne git'.trp([ad]),
      onTap: son ? null : () => kabuk.acikKlasor.value = id,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Text(
          ad,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: son && id != null ? FontWeight.w500 : FontWeight.w400,
            color: son ? r.yazi : r.yazi.withValues(alpha: .72),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: yol.isNotEmpty,
                child: Row(
                  children: [
                    parca(depo.alan.ad, null, yol.isEmpty),
                    for (final (i, k) in yol.indexed) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Simge(S.ileriOk, boyut: 14, renk: r.ikincil),
                      ),
                      parca(k.ad, k.id, i == yol.length - 1),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          YuvarlakDugme(
            simge: S.ara,
            etiket: 'Ara'.tr,
            boyut: 48,
            onTap: () => Navigator.of(context).push(AramaSayfasi.yol()),
          ),
          const SizedBox(width: 8),
          Builder(
            builder: (context) => YuvarlakDugme(
              simge: S.ucNokta,
              etiket: 'Kitaplık menüsü'.tr,
              boyut: 48,
              onTap: () {
                final k = context.findRenderObject()! as RenderBox;
                onMenu(k.localToGlobal(Offset.zero) & k.size);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Baslik extends StatelessWidget {
  const _Baslik(this.klasor);
  final Klasor? klasor;

  @override
  Widget build(BuildContext context) {
    final k = klasor;
    if (k == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 21),
        child: BuyukBaslik('Kitaplık'.tr),
      );
    }
    // Yatay tablette yukarıdaki yol yeter.
    if (context.duzen == Duzen.yatay) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 21),
        child: BuyukBaslik(k.ad),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        children: [
          Dokun(
            etiket: 'Üst klasöre dön'.tr,
            onTap: () => Kabuk.of(context).acikKlasor.value = k.ustId,
            child: const SizedBox(
              width: 34,
              height: 44,
              child: Center(child: Simge(S.geri)),
            ),
          ),
          const SizedBox(width: 17),
          KlasorSimgesi(k.renk, genislik: 38),
          const SizedBox(width: 14),
          Expanded(child: BuyukBaslik(k.ad)),
        ],
      ),
    );
  }
}
