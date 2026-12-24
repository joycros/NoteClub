import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../kitaplik/yan_yana.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/modeller.dart';

enum CizimIsi {
  tamEkran(PencereIsi.tamEkran),
  yanYana(PencereIsi.yanYana),
  kagit,
  sayfalar,
  parmak,
  simge,
  sabitle,
  tasi,
  kilit,
  paylas,
  yazdir,
  kopyala,
  sil;

  const CizimIsi([this.pencere]);
  final PencereIsi? pencere;
}

const _kagitSimgesi = SimgeVeri(
  'M6.500 3.500h11a2 2 0 012 2v13a2 2 0 01-2 2h-11a2 2 0 01-2-2v-13a2 2 0 012-2zM4.500 9h15M4.500 14.500h15M10 3.500v17',
  kalinlik: 1.700,
);
const _sayfalarSimgesi = SimgeVeri(
  'M9 3.500h9a2 2 0 012 2V16a2 2 0 01-2 2H9a2 2 0 01-2-2V5.500a2 2 0 012-2zM16 20.500H6a2 2 0 01-2-2v-12',
  kalinlik: 1.700,
);
const _parmakSimgesi = SimgeVeri(
  'M9 11.500V5a1.700 1.700 0 013.400 0v5.500l4.700 1a2.300 2.300 0 011.800 2.600l-.6 3.400a3.500 3.500 0 01-3.400 2.900h-2.500a4 4 0 01-3.200-1.600L5.300 14a1.500 1.500 0 012.200-2z',
  kalinlik: 1.700,
);

/// Çizim sayfasının ⋯ menüsü.
Future<CizimIsi?> cizimMenusu(
  BuildContext context,
  Sayfa s, {
  required double ust,
  required bool gomulu,
  required bool parmakla,
  bool kagit = true,
}) {
  final pencereler = gomulu ? const <PencereIsi>[] : pencereIsleri(context);
  return ustMenu<CizimIsi>(
    context,
    ust: ust,
    sag: 12,
    genislik: 240,
    icerik: (context) {
      final r = context.renk;
      Widget satir(
        SimgeVeri i,
        String ad,
        CizimIsi is_, {
        bool sil = false,
        String? bilgi,
      }) => MenuSatiri(
        simge: i,
        ad: ad,
        bilgi: bilgi,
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
                CizimIsi.values.firstWhere((x) => x.pencere == p),
              ),
            if (pencereler.isNotEmpty) cizgi(),
            if (kagit) satir(_kagitSimgesi, 'Kâğıt'.tr, CizimIsi.kagit),
            satir(_sayfalarSimgesi, 'Sayfalar'.tr, CizimIsi.sayfalar),
            satir(
              _parmakSimgesi,
              'Parmakla çiz'.tr,
              CizimIsi.parmak,
              bilgi: parmakla ? 'Açık'.tr : 'Kapalı'.tr,
            ),
            cizgi(),
            if (!gomulu) ...[
              satir(
                S.gulen,
                s.simge == null ? 'Simge ekle'.tr : 'Simgeyi değiştir'.tr,
                CizimIsi.simge,
              ),
              satir(
                S.igne,
                s.sabit ? 'Sabitlemeyi kaldır'.tr : 'Sabitle'.tr,
                CizimIsi.sabitle,
              ),
              satir(S.tasi, 'Taşı'.tr, CizimIsi.tasi),
              if (kilitYazisi(context, s) case final k?)
                satir(s.kilitli ? S.kilitAcik : S.kilit, k, CizimIsi.kilit),
              cizgi(),
            ],
            satir(S.paylas, 'Paylaş'.tr, CizimIsi.paylas),
            satir(S.yazici, 'Yazdır'.tr, CizimIsi.yazdir),
            if (!gomulu) ...[
              satir(S.kopyala, 'Kopyala'.tr, CizimIsi.kopyala),
              cizgi(),
              satir(S.cop, 'Sil'.tr, CizimIsi.sil, sil: true),
            ],
          ],
        ),
      );
    },
  );
}
