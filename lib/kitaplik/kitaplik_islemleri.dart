import 'package:flutter/material.dart';

import '../kilit/kilit_ekrani.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../veri/depo.dart';
import 'klasor_sec.dart';

const _onayBoyutu = 50 * 1024 * 1024;

/// Seçimin ekranda söylenen hali: tek öğeyse adı, çoksa sayısı.
String secimYazisi(Depo d, Secim s) {
  if (s.adet == 1) {
    return s.sayfalar.isEmpty
        ? '“${d.klasorBul(s.klasorler.first)?.ad}” klasörü'
        : '“${d.sayfa(s.sayfalar.first)?.gorunenAd}”';
  }
  return '${s.adet} öğe';
}

/// Çöpe atar ve "Geri al" gösterir.
Future<void> secimiSil(BuildContext context, Secim s) async {
  final depo = context.depoOku;
  final mesaj = ScaffoldMessenger.of(context);
  final ad = secimYazisi(depo, s);
  if (!await kilitGec(context, s, alt: '$ad kilitli')) return;
  await depo.sil(s);
  bildirimGoster(
    mesaj,
    '$ad çöpe atıldı',
    eylem: 'Geri al',
    onEylem: () => depo.geriGetir(s),
  );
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
      baslik: 'Kopyalansın mı?',
      metin:
          'Kopya telefonda yaklaşık ${(b / 1048576).round()} MB yer kaplayacak.',
      evet: 'Kopyala',
      sil: false,
    );
    if (!evet) return false;
  }
  final ad = secimYazisi(depo, s);
  await depo.kopyala(s);
  bildirimGoster(mesaj, '$ad kopyalandı');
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
  if (!acik && !await kilitGec(context, s, alt: '$yazi kilitli')) return false;
  if (!context.mounted) return false;
  final yer = await altPencere<_Hedef>(
    context,
    icerik: (_) => _TasiPenceresi(s),
  );
  if (yer == null) return false;
  final ad = secimYazisi(depo, s);
  await depo.tasi(s, klasorId: yer.klasorId, alanId: yer.alanId);
  bildirimGoster(
    mesaj,
    '$ad taşındı: ${depo.yolYazisi(yer.alanId, yer.klasorId)}',
  );
  return true;
}

typedef _Hedef = ({String alanId, String? klasorId});

class _TasiPenceresi extends StatefulWidget {
  const _TasiPenceresi(this.secim);
  final Secim secim;

  @override
  State<_TasiPenceresi> createState() => _TasiPenceresiState();
}

class _TasiPenceresiState extends State<_TasiPenceresi> {
  late String _alan = context.depoOku.alan.id;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final gizle = {
      for (final k in widget.secim.klasorler) ...depo.altKlasorler(k),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: PencereBasligi(
              'Nereye taşınsın?',
              alt: secimYazisi(depo, widget.secim),
            ),
          ),
          const SizedBox(height: 10),
          if (depo.alanlar.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                children: [
                  for (final a in depo.alanlar)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Cip(
                        a.ad,
                        secili: a.id == _alan,
                        zemin: r.koyu
                            ? const Color(0x59000000)
                            : const Color(0x12000000),
                        onTap: () => setState(() => _alan = a.id),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Flexible(
            child: KlasorSecici(
              alanId: _alan,
              gizle: gizle,
              onSec: (y) =>
                  Navigator.pop(context, (alanId: _alan, klasorId: y.id)),
            ),
          ),
        ],
      ),
    );
  }
}
