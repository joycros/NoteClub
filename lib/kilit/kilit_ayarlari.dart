import 'dart:async';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ayarlar/ayar_parcalari.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/simgeler.dart';
import 'kilit.dart';
import 'kilit_ekrani.dart';
import 'sifre_tuslari.dart';

const _anahtarSimgesi = SimgeVeri(
  'M8.500 11a4.500 4.500 0 100 9 4.500 4.500 0 000-9zM11.700 12.300L19.500 4.500M16.500 7.500l2.500 2.500',
);
const _gozSimgesi = SimgeVeri(
  'M4 4l16 16M10 6.300A9 9 0 0112 6c4.500 0 7.700 3.200 9 6a13 13 0 01-2.700 3.700M6.500 8A12.500 12.500 0 003 12c1.300 2.800 4.500 6 9 6a9 9 0 003.500-.7M10 10a2.900 2.900 0 004 4',
);

class KilitAyarlari extends StatefulWidget {
  const KilitAyarlari({super.key});

  @override
  State<KilitAyarlari> createState() => _KilitAyarlariState();
}

class _KilitAyarlariState extends State<KilitAyarlari> {
  final _k = Kilit.ornek!;
  bool _parmakVar = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      KilitKapisi.ornek.parmakVar().then((v) {
        if (mounted) setState(() => _parmakVar = v);
      }),
    );
  }

  Future<void> _kullan(bool ac) async {
    if (ac) {
      if (!_k.sifreVar && !await sifreOlustur(context)) return;
    } else if (!await sifreSor(context, alt: 'Kilidi kapatmak için'.tr)) {
      return;
    }
    await _k.ayarla('acik', ac ? '1' : '0');
  }

  Future<void> _degistir() async {
    if (!await sifreSor(context, alt: 'Önce şimdiki şifren'.tr)) return;
    if (!mounted || !await sifreOlustur(context)) return;
    if (mounted) bildir(context, 'Şifre değişti'.tr);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _k,
    builder: (context, _) => AltSayfa(
      baslik: 'Uygulama kilidi'.tr,
      children: [
        AyarKarti(
          children: [
            AyarSatiri(
              simge: S.kilit,
              ad: 'Kilidi kullan'.tr,
              aciklama: _k.acik ? null : 'Parmak izi veya şifre'.tr,
              sag: Anahtar(
                acik: _k.acik,
                etiket: 'Kilidi kullan'.tr,
                onDegis: _kullan,
              ),
            ),
            if (_k.sifreVar && _parmakVar)
              AyarSatiri(
                simge: parmakSimgesi,
                ad: 'Parmak izi ile aç'.tr,
                sag: Anahtar(
                  acik: _k.parmakIzi,
                  etiket: 'Parmak izi ile aç'.tr,
                  onDegis: (v) => _k.ayarla('parmak', v ? '1' : '0'),
                ),
              ),
            if (_k.sifreVar)
              AyarSatiri(
                simge: _anahtarSimgesi,
                ad: 'Şifreyi değiştir'.tr,
                ok: true,
                onTap: _degistir,
              ),
          ],
        ),
        if (_k.sifreVar)
          AyarKarti(
            baslik: 'Arka plana alınca kilitle'.tr,
            cizgiBasi: 16,
            children: [
              for (final sn in Kilit.sureler)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: sn == _k.sure,
                  child: AyarSatiri(
                    ad: Kilit.sureAdi(sn, sonra: true)!,
                    sag: SecimYuvarlagi(sn == _k.sure, boyut: 24),
                    onTap: () => _k.ayarla('sure', '$sn'),
                  ),
                ),
            ],
          ),
        if (_k.acik)
          AyarKarti(
            baslik: 'Gizlilik'.tr,
            children: [
              AyarSatiri(
                simge: _gozSimgesi,
                ad: 'Önizlemeyi gizle'.tr,
                aciklama: 'Son uygulamalarda notların görünmez'.tr,
                sag: Anahtar(
                  acik: _k.onizlemeGizli,
                  etiket: 'Önizlemeyi gizle'.tr,
                  onDegis: (v) => _k.ayarla('onizleme', v ? '1' : '0'),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
