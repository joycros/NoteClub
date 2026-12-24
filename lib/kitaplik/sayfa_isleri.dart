import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../notlar/not_menusu.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'ad_penceresi.dart';
import 'kitaplik_islemleri.dart';
import 'sil_onayi.dart';
import 'yan_yana.dart';

/// Ses ve resim sayfalarının üstündeki geri ve ⋯ düğmeleri, altında ad ve yer.
class SayfaUstu extends StatelessWidget {
  const SayfaUstu({
    super.key,
    required this.id,
    required this.geri,
    required this.menu,
  });
  final String id;
  final VoidCallback geri;
  final VoidCallback menu;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, depo = context.depo, s = depo.sayfa(id);
    final simge = secilenSimgeler[s?.simge];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 9,
        16,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              YuvarlakDugme(simge: S.geri, etiket: 'Geri'.tr, onTap: geri),
              YuvarlakDugme(simge: S.ucNokta, etiket: 'Menü'.tr, onTap: menu),
            ],
          ),
          const SizedBox(height: 11),
          Ortala(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (simge != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Simge(
                        simge,
                        boyut: 36,
                        renk: s?.renk == null
                            ? r.yazi
                            : r.ton(VurguRenk.bul(s!.renk)),
                      ),
                    ),
                  ),
                Dokun(
                  etiket: 'Ad: {0}'.trp([s?.gorunenAd ?? '']),
                  kucul: .98,
                  onTap: () => _adDegistir(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      s?.gorunenAd ?? '',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: baslikYazi,
                        fontWeight: FontWeight.w700,
                        fontSize: 31,
                        height: 1.18,
                        color: r.yazi,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    depo.yolYazisi(s?.alanId ?? '', s?.klasorId),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: r.ikincil),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _adDegistir(BuildContext context) async {
    final depo = context.depoOku;
    final y = await adSor(
      context,
      baslik: 'Sayfanın adı'.tr,
      ilk: depo.sayfa(id)?.baslik ?? '',
      ipucu: 'Ad'.tr,
    );
    if (y != null) await depo.sayfaKaydet(id, baslik: y.trim());
  }
}

/// Bütün sayfalarda aynı olan ⋯ işleri. [paylas] türe özeldir.
Future<void> sayfaMenusuAc(
  BuildContext context,
  String id, {
  required Future<void> Function() paylas,
  Future<void> Function()? silmeden,
}) async {
  final depo = context.depoOku, s = depo.sayfa(id);
  if (s == null) return;
  final is_ = await sayfaMenusu(
    context,
    s,
    ust: MediaQuery.paddingOf(context).top + 64,
    gecmis: false,
  );
  if (is_ == null || !context.mounted) return;
  final secim = Secim(sayfalar: {id});
  switch (is_) {
    case SayfaIsi.tamEkran || SayfaIsi.yanYana:
      await pencereIsiYap(context, is_.pencere!, id);
    case SayfaIsi.simge:
      await sayfaSimgesiSec(context, id);
    case SayfaIsi.sabitle:
      await depo.sayfaSabitle(id, !s.sabit);
      if (context.mounted) {
        bildir(context, s.sabit ? 'Sabitleme kaldırıldı'.tr : 'Sabitlendi'.tr);
      }
    case SayfaIsi.tasi:
      await secimiTasi(context, secim, acik: true);
    case SayfaIsi.kilit:
      await kilidiDegistir(context, secim, !s.kilitli, acik: true);
    case SayfaIsi.paylas:
      await paylas();
    case SayfaIsi.kopyala:
      await secimiKopyala(context, secim);
    case SayfaIsi.gecmis || SayfaIsi.yazdir:
      break;
    case SayfaIsi.sil:
      final mesaj = ScaffoldMessenger.of(context);
      final yol = Navigator.of(context);
      if (!await copeOnayi(context, secim)) return;
      await silmeden?.call();
      await depo.sayfaSil(id);
      if (yol.mounted) yol.pop();
      bildirimGoster(
        mesaj,
        s.tur == SayfaTuru.ses
            ? 'Ses sayfası çöpe atıldı'.tr
            : 'Resim sayfası çöpe atıldı'.tr,
        eylem: 'Geri al'.tr,
        onEylem: () => depo.sayfaGeriGetir(id),
      );
  }
}
