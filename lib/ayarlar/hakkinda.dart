import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../kilit/sifre_tuslari.dart';
import '../kimlik.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import 'ayar_parcalari.dart';
import 'lisanslar.dart';

const _etiketSimgesi = SimgeVeri(
  'M4 5.500v5.700a2 2 0 00.6 1.400l7 7a2 2 0 002.800 0l5.200-5.200a2 2 0 000-2.800l-7-7A2 2 0 0011.200 4H5.500A1.500 1.500 0 004 5.500zM8.300 8.300h.01',
  kalinlik: 1.7,
);
const _kisiSimgesi = SimgeVeri(
  'M12 3.500a4 4 0 110 8 4 4 0 010-8zM5 20c.3-3.600 3.100-5.500 7-5.500s6.700 1.900 7 5.500',
  kalinlik: 1.7,
);
const _kalkanSimgesi = SimgeVeri(
  'M12 3.500l7 2.500v5.500c0 4.300-2.800 7.300-7 9-4.200-1.700-7-4.700-7-9V6zM8.800 11.800l2.300 2.300 4.200-4.400',
  kalinlik: 1.7,
);

/// Uygulamanın adı, geliştiricisi, sitesi, sürümü; gizlilik ve lisanslar.
class HakkindaSayfasi extends StatelessWidget {
  const HakkindaSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.renk, m = MediaQuery.paddingOf(context);
    final yan = yanBosluk(MediaQuery.sizeOf(context).width);
    void git(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        body: UstPerde(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16 + yan, m.top + 10, 16 + yan, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        YuvarlakDugme(
                          simge: S.geri,
                          etiket: 'Geri'.tr,
                          boyut: 46,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Hakkında'.tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: r.yazi,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 46),
                      ],
                    ),
                    const SizedBox(height: 34),
                    Center(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: r.koyu
                                ? const Color(0xFF3A3A3C)
                                : Colors.transparent,
                          ),
                        ),
                        child: const NIsareti(boyut: 92),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      uygulamaAdi,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: baslikYazi,
                        fontWeight: FontWeight.w700,
                        fontSize: 31,
                        height: 1.3,
                        color: r.yazi,
                      ),
                    ),
                    Text(
                      '${'Sürüm'.tr} $uygulamaSurumu',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.5, color: r.ikincil),
                    ),
                    const SizedBox(height: 26),
                    AyarKarti(
                      children: [
                        _Bilgi(_etiketSimgesi, 'Uygulama adı'.tr, uygulamaAdi),
                        _Bilgi(_kisiSimgesi, 'Geliştirici'.tr, gelistirici),
                        if (webSitesi.isNotEmpty)
                          _Bilgi(S.dunya, 'Web sitesi'.tr, webSitesi),
                        _Bilgi(S.bilgi, 'Sürüm'.tr, uygulamaSurumu),
                      ],
                    ),
                    AyarKarti(
                      children: [
                        AyarSatiri(
                          simge: _kalkanSimgesi,
                          ad: 'Gizlilik'.tr,
                          aciklama: 'Notların yalnız bu telefonda durur'.tr,
                          ok: true,
                          onTap: () => git(const GizlilikSayfasi()),
                        ),
                        AyarSatiri(
                          simge: S.notKagidi,
                          ad: 'Lisanslar'.tr,
                          ok: true,
                          onTap: () => git(const LisanslarSayfasi()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '© $telifYili $gelistirici',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, color: r.silik),
                    ),
                    SizedBox(height: m.bottom + 34),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Solda adı, sağda değeri olan satır. İkisi yan yana sığmazsa değer adın
/// altına iner; kesilmez.
class _Bilgi extends StatelessWidget {
  const _Bilgi(this.simge, this.ad, this.deger);
  final SimgeVeri simge;
  final String ad;
  final String deger;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              Simge(simge, boyut: 22, renk: r.yazi),
              const SizedBox(width: 13),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 14,
                  runSpacing: 1,
                  children: [
                    Text(
                      ad,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: r.yazi,
                      ),
                    ),
                    Text(
                      deger,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 15.5,
                        height: 1.3,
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
    );
  }
}

/// Uygulamanın verilerle ne yaptığı, birkaç düz cümleyle.
class GizlilikSayfasi extends StatelessWidget {
  const GizlilikSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return AltSayfa(
      baslik: 'Gizlilik'.tr,
      children: [
        for (final s in [
          'Yazdıkların, çizimlerin, resimlerin ve ses kayıtların bu telefonda '
                  'durur. Geliştirici bunları göremez.'
              .tr,
          'Hesap açman gerekmez, uygulama internete bağlanmaz.'.tr,
          'Bir şey telefondan yalnız sen isteyince çıkar: paylaşınca, '
                  'yazdırınca ya da yedek alınca.'
              .tr,
          'Kamera, mikrofon ve bildirim izinleri yalnız o özelliği kullanırken '
                  'sorulur.'
              .tr,
          'Reklam ve kullanım takibi yoktur.'.tr,
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(
              s,
              style: TextStyle(fontSize: 16, height: 1.5, color: r.yazi),
            ),
          ),
      ],
    );
  }
}
