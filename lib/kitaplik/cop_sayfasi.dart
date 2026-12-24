import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ayarlar/ayar_parcalari.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kitaplik_islemleri.dart';
import 'kitaplik_parcalari.dart';
import 'klasor_simgesi.dart';

/// Açık çalışma alanının çöp kutusu. Başka alanların silinenleri görünmez.
class CopSayfasi extends StatelessWidget {
  const CopSayfasi({super.key});

  String _gun(CopOgesi o) => gunYazisi(o.silinme, kucuk: true);

  Future<void> _ogeyeDokun(BuildContext context, CopOgesi o) async {
    final depo = context.depoOku;
    final is_ = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.geriAl,
              ad: 'Geri getir'.tr,
              onTap: () => Navigator.pop(context, 'getir'),
            ),
            MenuSatiri(
              simge: S.cop,
              ad: 'Kalıcı sil'.tr,
              sil: true,
              onTap: () => Navigator.pop(context, 'sil'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (is_ == 'getir') await _getir(context, o);
    if (is_ == 'sil' && context.mounted) {
      final evet = await onayla(
        context,
        baslik: 'Kalıcı olarak silinsin mi?'.tr,
        metin: '{0} silinecek. Bu işlem geri alınamaz.'.trp([
          secimYazisi(depo, o.secim),
        ]),
        evet: 'Kalıcı sil'.tr,
      );
      if (!evet || !context.mounted) return;
      if (await kilitGec(context, o.secim, alt: '“{0}” kilitli'.trp([o.ad]))) {
        await depo.yokEt(o.secim);
      }
    }
  }

  Future<void> _getir(BuildContext context, CopOgesi o) async {
    final depo = context.depoOku;
    final mesaj = ScaffoldMessenger.of(context);
    await depo.geriGetir(o.secim);
    final yer = o.sayfa != null
        ? depo.sayfa(o.sayfa!.id)?.klasorId
        : depo.klasorBul(o.klasor!.id)?.ustId;
    bildirimGoster(
      mesaj,
      'Geri getirildi: {0}'.trp([depo.yolYazisi(depo.alan.id, yer)]),
    );
  }

  Future<void> _bosalt(BuildContext context, int adet) async {
    final depo = context.depoOku;
    final evet = await onayla(
      context,
      baslik: 'Çöp kutusu boşaltılsın mı?'.tr,
      metin: '{0} öğe kalıcı olarak silinecek. Bu işlem geri alınamaz.'.trp([
        adet,
      ]),
      evet: 'Boşalt'.tr,
    );
    if (!evet || !context.mounted) return;
    final hepsi = Secim(
      sayfalar: {for (final o in depo.cop) ?o.sayfa?.id},
      klasorler: {for (final o in depo.cop) ?o.klasor?.id},
    );
    if (await kilitGec(context, hepsi, alt: 'Çöpte kilitli sayfa var'.tr)) {
      await depo.copuBosalt();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final l = depo.cop;
    return AltSayfa(
      baslik: 'Çöp kutusu'.tr,
      sag: l.isEmpty
          ? null
          : SilHapi(
              'Boşalt'.tr,
              etiket: 'Çöp kutusunu boşalt'.tr,
              onTap: () => _bosalt(context, l.length),
            ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(
            'Yalnız “{0}” alanından silinenler burada durur.'.trp([
              depo.alan.ad,
            ]),
            style: TextStyle(fontSize: 14, height: 1.4, color: r.ikincil),
          ),
        ),
        if (l.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 110),
            child: BosYazi(simge: S.cop, baslik: 'Çöp kutusu boş'.tr),
          ),
        for (final o in l)
          Row(
            children: [
              Expanded(
                child: Dokun(
                  kucul: .985,
                  etiket: '{0}, {1} silindi'.trp([o.ad, _gun(o)]),
                  onTap: () => _ogeyeDokun(context, o),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Row(
                      children: [
                        const SizedBox(width: 6),
                        if (o.sayfa != null)
                          SayfaIsareti(o.sayfa!)
                        else
                          SizedBox(
                            width: 46,
                            child: Center(
                              child: KlasorSimgesi(
                                o.klasor!.renk,
                                genislik: 34,
                              ),
                            ),
                          ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.ad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.25,
                                  fontWeight: FontWeight.w600,
                                  color: r.yazi,
                                ),
                              ),
                              Text(
                                '{0}, {1} silindi'.trp([
                                  o.klasor != null
                                      ? 'Klasör'.tr
                                      : o.sayfa!.tur.ad,
                                  _gun(o),
                                ]),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: r.ikincil,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              YuvarlakDugme(
                simge: S.geriAl,
                etiket: '{0} geri getir'.trp([o.ad]),
                boyut: 42,
                simgeBoyut: 20,
                onTap: () => _getir(context, o),
              ),
            ],
          ),
      ],
    );
  }
}
