import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../kitaplik/yan_yana.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

enum SayfaIsi {
  tamEkran(PencereIsi.tamEkran),
  yanYana(PencereIsi.yanYana),
  simge,
  sabitle,
  tasi,
  kilit,
  paylas,
  yazdir,
  kopyala,
  gecmis,
  sil;

  const SayfaIsi([this.pencere]);
  final PencereIsi? pencere;
}

/// Sayfanın sağ üstündeki ⋯ menüsü.
Future<SayfaIsi?> sayfaMenusu(
  BuildContext context,
  Sayfa s, {
  required double ust,
  bool gecmis = true,
  bool yazdir = false,
}) {
  final pencereler = pencereIsleri(context);
  return ustMenu<SayfaIsi>(
    context,
    ust: ust,
    sag: 12,
    genislik: 228,
    icerik: (context) {
      final r = context.renk;
      Widget satir(SimgeVeri i, String ad, SayfaIsi is_, {bool sil = false}) =>
          MenuSatiri(
            simge: i,
            ad: ad,
            sil: sil,
            yukseklik: 44,
            onTap: () => Navigator.pop(context, is_),
          );
      Widget cizgi() => Container(
        height: 1,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        color: r.yazi.withValues(alpha: .2),
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in pencereler)
              satir(
                p.simge,
                p.ad,
                SayfaIsi.values.firstWhere((x) => x.pencere == p),
              ),
            if (pencereler.isNotEmpty) cizgi(),
            satir(
              S.gulen,
              s.simge == null ? 'Simge ekle'.tr : 'Simgeyi değiştir'.tr,
              SayfaIsi.simge,
            ),
            satir(
              S.igne,
              s.sabit ? 'Sabitlemeyi kaldır'.tr : 'Sabitle'.tr,
              SayfaIsi.sabitle,
            ),
            satir(S.tasi, 'Taşı'.tr, SayfaIsi.tasi),
            if (kilitYazisi(context, s) case final k?)
              satir(s.kilitli ? S.kilitAcik : S.kilit, k, SayfaIsi.kilit),
            cizgi(),
            satir(S.paylas, 'Paylaş'.tr, SayfaIsi.paylas),
            if (yazdir) satir(S.yazici, 'Yazdır'.tr, SayfaIsi.yazdir),
            satir(S.kopyala, 'Kopyala'.tr, SayfaIsi.kopyala),
            if (gecmis) satir(S.gecmis, 'Sürüm geçmişi'.tr, SayfaIsi.gecmis),
            cizgi(),
            satir(S.cop, 'Sil'.tr, SayfaIsi.sil, sil: true),
          ],
        ),
      );
    },
  );
}

/// Sayfanın simgesini ve rengini seçtirir; her dokunuş hemen uygulanır.
Future<void> sayfaSimgesiSec(BuildContext context, String id) =>
    altPencere<void>(
      context,
      icerik: (context) {
        final depo = context.depo;
        final s = depo.sayfa(id);
        final renk = s?.renk == null ? null : VurguRenk.bul(s!.renk);
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PencereBasligi('Simge'.tr, alt: s?.gorunenAd),
              const SizedBox(height: 14),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 290),
                  child: SimgeSecici(
                    simge: s?.simge,
                    renk: renk,
                    ilk: Simge(S.carpi, renk: context.renk.ikincil, boyut: 20),
                    onSimge: (y) => depo.sayfaSimge(id, y, s?.renk),
                    onRenk: (v) => depo.sayfaSimge(id, s?.simge, v?.ad),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
