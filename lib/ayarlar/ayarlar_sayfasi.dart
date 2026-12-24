import 'dart:async';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit.dart';
import '../kilit/kilit_ayarlari.dart';
import '../ornek/ornekler.dart';
import '../ortak/bicim.dart';
import '../ortak/cihaz.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/surum.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../yedek/geri_yukle.dart';
import '../yedek/yedek.dart';
import 'ayar_parcalari.dart';
import 'dil_sayfasi.dart';
import 'klasor_renkleri.dart';
import 'lisanslar.dart';

const _yaziSimgesi = SimgeVeri(
  'M3 17.500L7.500 6 12 17.500M4.600 13.500h5.800M14 17.500l3.200-8 3.300 8M15.100 14.800h4.300',
);
const _dongu = SimgeVeri(
  'M20 11a8 8 0 00-14.300-3.900L4 9M4 4.500V9h4.500M4 13a8 8 0 0014.300 3.900L20 15M20 19.500V15h-4.500',
);
const _indir = SimgeVeri('M12 4v11M7.500 10.500L12 15l4.500-4.500M5 20h14');
const _cikar = SimgeVeri('M12 20V9M7.500 13.500L12 9l4.500 4.500M5 4h14');

class AyarlarSayfasi extends StatefulWidget {
  const AyarlarSayfasi({super.key});

  @override
  State<AyarlarSayfasi> createState() => _AyarlarSayfasiState();
}

class _AyarlarSayfasiState extends State<AyarlarSayfasi> {
  YedekDurumu? _yedek;

  @override
  void initState() {
    super.initState();
    unawaited(_yedegeBak());
  }

  Future<void> _yedegeBak() async {
    try {
      final d = await YedekKapisi.ornek.durum();
      if (mounted) setState(() => _yedek = d);
    } on Object catch (e) {
      debugPrint('Yedek durumu okunamadı: $e');
    }
  }

  Future<void> _otomatik(bool acik) async {
    await context.depoOku.ayarYaz('yedek_otomatik', acik ? '1' : '0');
    await YedekKapisi.ornek.otomatik(acik);
  }

  Future<void> _simdiYedekle() async {
    final depo = context.depoOku;
    if (depo.kilitliVar) {
      final evet = await onayla(
        context,
        baslik: 'Kilitli sayfaların da yedeğe girecek'.tr,
        metin:
            'Yedek dosyasının şifresi yoktur. Dosyayı eline alan biri '
                    'kilitli sayfalarını da okuyabilir, güvendiğin bir yerde sakla.'
                .tr,
        evet: 'Yedekle'.tr,
        sil: false,
      );
      if (!evet || !mounted) return;
    }
    if (!await _depolamaIzni() || !mounted) return;
    try {
      final adres = await beklet(
        context,
        'Yedekleniyor…'.tr,
        YedekKapisi.ornek.belgelere,
      );
      if (!mounted) return;
      bildir(
        context,
        'Belgeler › {uygulama} klasörüne yedeklendi'.tr,
        eylem: adres.startsWith('content:') ? 'Paylaş'.tr : null,
        onEylem: () => YedekKapisi.ornek.paylas(adres),
      );
      await _yedegeBak();
    } on Object catch (e) {
      if (mounted) bildir(context, yedekHatasi(e));
    }
  }

  /// Yalnız Android 9 ve öncesi dosya izni ister.
  Future<bool> _depolamaIzni() async {
    if (!await Cihaz.ornek.depolamaIzniGerek()) return true;
    if (!mounted) return false;
    return izinAl(
      context,
      Izin.depolama,
      'Dosya izni olmadan yedek telefona yazılamaz'.tr,
    );
  }

  bool _ekliyor = false;

  Future<void> _ornekEkle() async {
    // Çift dokunuş iki klasör açmasın.
    if (_ekliyor) return;
    _ekliyor = true;
    try {
      await ornekleriEkle(context.depoOku);
      if (mounted) bildir(context, 'Örnek notlar eklendi'.tr);
    } on Object catch (e) {
      debugPrint('Örnek notlar eklenemedi: $e');
      if (mounted) {
        bildir(
          context,
          'Kaydedilemedi. Telefonda boş yer kalmamış olabilir.'.tr,
        );
      }
    } finally {
      _ekliyor = false;
    }
  }

  void _git(Widget sayfa) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => sayfa));

  String get _sonYedek {
    if (_yedek?.hata == 'yer') return 'Gece yedeği için yer kalmadı'.tr;
    final s = _yedek?.son;
    return s == null
        ? 'Henüz yedek yok'.tr
        : 'Son yedek: {0}'.trp([gunSaatYazisi(s)]);
  }

  @override
  Widget build(BuildContext context) {
    final koyu = context.renk.koyu, depo = context.depo;
    return AltSayfa(
      baslik: 'Ayarlar'.tr,
      children: [
        AyarKarti(
          baslik: 'Görünüm'.tr,
          children: [
            AyarSatiri(
              simge: S.ay,
              ad: 'Tema'.tr,
              sag: SecimHapi(
                genis: false,
                secenekler: {
                  for (final t in [TemaSecimi.koyu, TemaSecimi.acik]) t: t.ad,
                },
                secili: koyu ? TemaSecimi.koyu : TemaSecimi.acik,
                onSec: (t) => context.depoOku.ayarYaz('tema', t.name),
              ),
            ),
            AyarSatiri(
              simge: S.dunya,
              ad: 'Dil'.tr,
              deger: dilYazisi(depo),
              ok: true,
              onTap: () => _git(const DilSayfasi()),
            ),
            AyarSatiri(
              simge: _yaziSimgesi,
              ad: 'Not yazı boyutu'.tr,
              sag: SecimHapi(
                genis: false,
                secenekler: {
                  'kucuk': 'Küçük yazı'.tr,
                  'orta': 'Orta yazı'.tr,
                  'buyuk': 'Büyük yazı'.tr,
                },
                secili: depo.ayar('yazi_boyutu') ?? 'orta',
                onSec: (b) => context.depoOku.ayarYaz('yazi_boyutu', b),
                cocuk: (b, renk) => SizedBox(
                  width: 22,
                  child: Text(
                    'A',
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: switch (b) {
                        'kucuk' => 13,
                        'buyuk' => 20,
                        _ => 16,
                      },
                      fontWeight: FontWeight.w600,
                      color: renk,
                    ),
                  ),
                ),
              ),
            ),
            AyarSatiri(
              simge: S.kitaplik,
              ad: 'Klasör renkleri'.tr,
              deger: klasorRengiYazisi(depo),
              ok: true,
              onTap: () => _git(const KlasorRenkleriSayfasi()),
            ),
          ],
        ),
        AyarKarti(
          baslik: 'Güvenlik'.tr,
          children: [
            AyarSatiri(
              simge: S.kilit,
              ad: 'Uygulama kilidi'.tr,
              deger: Kilit.ornek!.acik
                  ? Kilit.sureAdi(Kilit.ornek!.sure)
                  : 'Kapalı'.tr,
              ok: true,
              onTap: () => _git(const KilitAyarlari()),
            ),
          ],
        ),
        AyarKarti(
          baslik: 'Yedekleme'.tr,
          children: [
            AyarSatiri(
              simge: _dongu,
              ad: 'Otomatik yedek'.tr,
              aciklama: 'Her gece telefona kaydeder'.tr,
              sag: Anahtar(
                acik: depo.ayar('yedek_otomatik') != '0',
                etiket: 'Otomatik yedek'.tr,
                onDegis: _otomatik,
              ),
            ),
            AyarSatiri(
              simge: _indir,
              ad: 'Şimdi yedekle'.tr,
              aciklama: _sonYedek,
              onTap: _simdiYedekle,
            ),
            AyarSatiri(
              simge: _cikar,
              ad: 'Yedekten geri yükle'.tr,
              ok: true,
              onTap: () => _git(const GeriYukleSayfasi()),
            ),
          ],
        ),
        AyarKarti(
          baslik: 'Örnekler'.tr,
          children: [
            AyarSatiri(
              simge: S.klasorEkle,
              ad: 'Örnek notları ekle'.tr,
              aciklama: '“Örnekler” klasörüne beş dolu not koyar'.tr,
              onTap: _ornekEkle,
            ),
          ],
        ),
        AyarKarti(
          baslik: 'Hakkında'.tr,
          children: [
            AyarSatiri(simge: S.bilgi, ad: 'Sürüm'.tr, deger: uygulamaSurumu),
            AyarSatiri(
              simge: S.notKagidi,
              ad: 'Lisanslar'.tr,
              ok: true,
              onTap: () => _git(const LisanslarSayfasi()),
            ),
          ],
        ),
      ],
    );
  }
}
