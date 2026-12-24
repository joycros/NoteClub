import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/pencere.dart';
import '../veri/depo.dart';
import 'klasor_sec.dart';
import 'sil_onayi.dart';

const _onayBoyutu = 50 * 1024 * 1024;

/// Seçimin ekranda söylenen hali: tek öğeyse adı, çoksa sayısı.
String secimYazisi(Depo d, Secim s) {
  if (s.adet == 1) {
    return s.sayfalar.isEmpty
        ? '“{0}” klasörü'.trp([d.klasorBul(s.klasorler.first)?.ad])
        : '“${d.sayfa(s.sayfalar.first)?.gorunenAd}”';
  }
  return '{0} öğe'.trp([s.adet]);
}

/// Sorar, çöpe atar ve "Geri al" gösterir; vazgeçilirse yanlış döner.
Future<bool> secimiSil(BuildContext context, Secim s) async {
  final depo = context.depoOku;
  final mesaj = ScaffoldMessenger.of(context);
  final ad = secimYazisi(depo, s);
  if (!await copeOnayi(context, s) || !context.mounted) return false;
  if (!await kilitGec(context, s, alt: '{0} kilitli'.trp([ad]))) return false;
  await depo.sil(s);
  bildirimGoster(
    mesaj,
    '{0} çöpe atıldı'.trp([ad]),
    eylem: 'Geri al'.tr,
    onEylem: () => depo.geriGetir(s),
  );
  return true;
}

/// Kopyalar; büyük kopyalarda önce sorar.
Future<bool> secimiKopyala(BuildContext context, Secim s) async {
  final depo = context.depoOku;
  final mesaj = ScaffoldMessenger.of(context);
  final b = await depo.boyut(s);
  if (b > _onayBoyutu) {
    if (!context.mounted) return false;
    final evet = await onayla(
      context,
      baslik: 'Kopyalansın mı?'.tr,
      metin: 'Kopya telefonda yaklaşık {0} MB yer kaplayacak.'.trp([
        (b / 1048576).round(),
      ]),
      evet: 'Kopyala'.tr,
      sil: false,
    );
    if (!evet) return false;
  }
  final ad = secimYazisi(depo, s);
  await depo.kopyala(s);
  bildirimGoster(mesaj, '{0} kopyalandı'.trp([ad]));
  return true;
}

/// Hedefi sorar ve taşır; vazgeçilirse yanlış döner.
/// [acik] sayfanın kendi menüsünden: şifresi az önce girilmiştir.
Future<bool> secimiTasi(
  BuildContext context,
  Secim s, {
  bool acik = false,
}) async {
  final depo = context.depoOku;
  final mesaj = ScaffoldMessenger.of(context);
  final yazi = secimYazisi(depo, s);
  if (!acik && !await kilitGec(context, s, alt: '{0} kilitli'.trp([yazi]))) {
    return false;
  }
  if (!context.mounted) return false;
  final yer = await altPencere<KlasorYeri>(
    context,
    disariKapatir: true,
    icerik: (_) => _TasiPenceresi(s),
  );
  if (yer == null) return false;
  final alan = yer.alan ?? depo.alan.id;
  final ad = secimYazisi(depo, s);
  await depo.tasi(s, klasorId: yer.klasor, alanId: alan);
  bildirimGoster(
    mesaj,
    '{0} taşındı: {1}'.trp([ad, depo.yolYazisi(alan, yer.klasor)]),
  );
  return true;
}

/// Seçilenlerin hepsinin durduğu en yakın ortak yer. [tam] yanlışsa bazıları
/// daha alttaki klasörlerdedir.
({KlasorYeri yer, bool tam}) secimYeri(Depo depo, Secim s) {
  final yerler = {
    for (final id in s.sayfalar)
      if (depo.sayfa(id) case final p?) (alan: p.alanId, klasor: p.klasorId),
    for (final id in s.klasorler)
      if (depo.klasorBul(id) case final k?) (alan: k.alanId, klasor: k.ustId),
  };
  if (yerler.length == 1) {
    final y = depo.gecerliYer(yerler.single);
    return (yer: y, tam: y == yerler.single);
  }
  final alan = yerler.map((y) => y.alan).toSet().singleOrNull;
  String? ortak;
  if (alan != null) {
    final yollar = [for (final y in yerler) depo.klasorYolu(y.klasor)];
    for (final (i, k) in yollar.first.indexed) {
      if (yollar.any((l) => l.length <= i || l[i].id != k.id)) break;
      ortak = k.id;
    }
  }
  return (
    yer: depo.gecerliYer((alan: alan ?? depo.alan.id, klasor: ortak)),
    tam: false,
  );
}

class _TasiPenceresi extends StatefulWidget {
  const _TasiPenceresi(this.secim);
  final Secim secim;

  @override
  State<_TasiPenceresi> createState() => _TasiPenceresiState();
}

class _TasiPenceresiState extends State<_TasiPenceresi> {
  late final _ilk = secimYeri(context.depoOku, widget.secim);
  late KlasorYeri _yer = _ilk.yer;

  @override
  Widget build(BuildContext context) {
    final depo = context.depo;
    final alanlar = depo.alanlar.length > 1;
    final ust = depo.ustYer(_yer, alanlarVar: alanlar);
    return PopScope(
      canPop: ust == null,
      onPopInvokedWithResult: (cikti, _) {
        if (!cikti && ust != null) setState(() => _yer = ust);
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: KlasorSecici(
          baslik: 'Nereye taşınsın?'.tr,
          alt: secimYazisi(depo, widget.secim),
          eylem: 'Buraya taşı'.tr,
          yer: _yer,
          alanlar: alanlar,
          tasinan: widget.secim.klasorler,
          bulundugu: _ilk.tam ? _ilk.yer : null,
          onYer: (y) => setState(() => _yer = y),
          onSec: (y) => Navigator.pop(context, y),
          onGeri: () => Navigator.pop(context),
        ),
      ),
    );
  }
}
