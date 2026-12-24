import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'alan_rozeti.dart';

/// Yalnız silinen çalışma alanlarının durduğu çöp kutusu.
Future<void> alanCopunuAc(BuildContext context) =>
    altPencere<void>(context, icerik: (_) => const _AlanCopu());

class _AlanCopu extends StatelessWidget {
  const _AlanCopu();

  Future<void> _yokEt(BuildContext context, Alan a) async {
    final depo = context.depoOku;
    final n = depo.alanSayfaSayisi(a.id);
    final evet = await onayla(
      context,
      baslik: '“{0}” kalıcı olarak silinsin mi?'.trp([a.ad]),
      metin:
          '${n == 0 ? 'İçinde sayfa yok.'.tr : 'İçindeki {0} sayfa da silinir.'.trp([n])} '
          '${'Bu işlem geri alınamaz.'.tr}',
      evet: 'Kalıcı sil'.tr,
    );
    if (!evet || !context.mounted) return;
    if (depo.alandaKilitli(a.id) &&
        !await sifreSor(context, alt: 'İçinde kilitli sayfa var'.tr)) {
      return;
    }
    await depo.alanYokEt(a.id);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final l = depo.silinenAlanlar;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi('Silinen çalışma alanları'.tr),
          const SizedBox(height: 10),
          if (l.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 34),
              child: Column(
                children: [
                  Simge(S.cop, boyut: 34, renk: r.silik),
                  const SizedBox(height: 10),
                  Text(
                    'Burası boş'.tr,
                    style: TextStyle(fontSize: 15, color: r.ikincil),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final a in l)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          AlanRozeti(
                            ad: a.ad,
                            simge: a.simge,
                            renk: a.renk,
                            boyut: 46,
                            kose: 14,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.ad,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16.500,
                                    fontWeight: FontWeight.w600,
                                    color: r.yazi,
                                  ),
                                ),
                                Text(
                                  '${'{0} sayfa'.trp([depo.alanSayfaSayisi(a.id)])}, '
                                  '${gunYazisi(a.silinme!)}',
                                  style: TextStyle(
                                    fontSize: 13.500,
                                    color: r.ikincil,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          YuvarlakDugme(
                            simge: S.geriAl,
                            etiket: '{0} alanını geri getir'.trp([a.ad]),
                            boyut: 42,
                            simgeBoyut: 20,
                            onTap: () => context.depoOku.alanGeriGetir(a.id),
                          ),
                          const SizedBox(width: 8),
                          YuvarlakDugme(
                            simge: S.cop,
                            etiket: '{0} alanını kalıcı sil'.trp([a.ad]),
                            boyut: 42,
                            simgeBoyut: 20,
                            renk: r.sil,
                            onTap: () => _yokEt(context, a),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          AnaDugme(
            'Tamam'.tr,
            ikincil: true,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
