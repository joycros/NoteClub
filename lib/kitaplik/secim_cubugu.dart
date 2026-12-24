import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'ad_penceresi.dart';
import 'kitaplik_islemleri.dart';
import 'klasor_penceresi.dart';
import 'secim_denetimi.dart';

/// Seçim sırasında alt menünün yerine gelen çubuk.
class SecimCubugu extends StatelessWidget {
  const SecimCubugu(this.secim, {super.key, required this.tumunuSec});

  final SecimDenetimi secim;
  final VoidCallback tumunuSec;

  Future<void> _diger(BuildContext context) async {
    final depo = context.depoOku;
    final s = secim.secim;
    final tek = s.adet == 1;
    final klasor = tek ? depo.klasorBul(s.klasorler.firstOrNull) : null;
    final sayfalar = [for (final id in s.sayfalar) ?depo.sayfa(id)];
    final hepsiKilitli =
        s.adet > 0 &&
        sayfalar.every((p) => p.kilitli) &&
        s.klasorler.every((k) => depo.klasorBul(k)?.kilitli ?? false);
    final hepsiSabit = sayfalar.isNotEmpty && sayfalar.every((p) => p.sabit);
    final is_ = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tek)
              MenuSatiri(
                simge: S.kalem,
                ad: s.klasorler.isEmpty
                    ? 'Yeniden adlandır'.tr
                    : 'Klasörü düzenle'.tr,
                onTap: () => Navigator.pop(context, 'ad'),
              ),
            if (klasor != null && klasor.ustId != null && klasor.renkElle)
              MenuSatiri(
                simge: S.klasorEkle,
                ad: 'Üst klasörün rengini kullan'.tr,
                onTap: () => Navigator.pop(context, 'renk'),
              ),
            if (s.klasorler.isEmpty && s.sayfalar.isNotEmpty)
              MenuSatiri(
                simge: S.igne,
                ad: hepsiSabit ? 'Sabitlemeyi kaldır'.tr : 'Sabitle'.tr,
                onTap: () => Navigator.pop(context, 'sabit'),
              ),
            if (s.adet > 0)
              MenuSatiri(
                simge: hepsiKilitli ? S.kilitAcik : S.kilit,
                ad: hepsiKilitli ? 'Kilidi kaldır'.tr : 'Kilitle'.tr,
                onTap: () => Navigator.pop(context, 'kilit'),
              ),
            MenuSatiri(
              simge: S.secTik,
              ad: 'Tümünü seç'.tr,
              onTap: () => Navigator.pop(context, 'hepsi'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (is_) {
      case 'hepsi':
        tumunuSec();
      case 'sabit':
        for (final id in s.sayfalar) {
          await depo.sayfaSabitle(id, !hepsiSabit);
        }
        secim.bitir();
      case 'kilit':
        await kilidiDegistir(context, s, !hepsiKilitli);
        secim.bitir();
      case 'renk':
        secim.bitir();
        await depo.klasorDuzenle(klasor!.id, ad: klasor.ad, usttenAl: true);
      case 'ad' when klasor != null:
        secim.bitir();
        await klasorPenceresi(context, klasor: klasor);
      case 'ad':
        final p = sayfalar.first;
        secim.bitir();
        final ad = await adSor(
          context,
          baslik: 'Yeniden adlandır'.tr,
          ilk: p.baslik,
          ipucu: 'Sayfa adı'.tr,
        );
        if (ad != null) await depo.sayfaKaydet(p.id, baslik: ad);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final n = secim.adet;
    Widget dugme(
      SimgeVeri s,
      String ad,
      VoidCallback? f, {
      Color? renk,
      String? etiket,
    }) => Expanded(
      child: Dokun(
        etiket: etiket ?? ad,
        onTap: f,
        child: Opacity(
          opacity: f == null ? .35 : 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Simge(s, boyut: 23, renk: renk ?? r.yazi),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(
                  ad,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: renk ?? r.yazi,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    VoidCallback? eylem(Future<void> Function() f) => n == 0 ? null : f;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SizedBox(
          height: 66,
          child: Cam(
            kose: 33,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  dugme(
                    S.carpi,
                    '{0} seçili'.trp([n]),
                    secim.bitir,
                    etiket: 'Seçimi kapat, {0} seçili'.trp([n]),
                  ),
                  dugme(
                    S.tasi,
                    'Taşı'.tr,
                    eylem(() async {
                      if (await secimiTasi(context, secim.secim)) secim.bitir();
                    }),
                  ),
                  dugme(
                    S.kopyala,
                    'Kopyala'.tr,
                    eylem(() async {
                      // Seçim hemen kapanır ki çift dokunuş iki kopya
                      // çıkarmasın.
                      final s = secim.secim;
                      secim.bitir();
                      await secimiKopyala(context, s);
                    }),
                  ),
                  dugme(
                    S.cop,
                    'Sil'.tr,
                    eylem(() async {
                      // Vazgeçilirse seçim olduğu gibi durur.
                      if (await secimiSil(context, secim.secim)) secim.bitir();
                    }),
                    renk: r.sil,
                  ),
                  dugme(S.ucNokta, 'Diğer'.tr, () => _diger(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
