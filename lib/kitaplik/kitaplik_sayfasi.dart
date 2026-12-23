import 'package:flutter/material.dart';

import '../ana/kabuk.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kitaplik_parcalari.dart';
import 'klasor_penceresi.dart';
import 'klasor_simgesi.dart';
import 'sayfa_ac.dart';

/// Kitaplık sekmesi: klasör kartları ve altında kutusuz sayfa satırları.
class KitaplikSayfasi extends StatelessWidget {
  const KitaplikSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    final kabuk = Kabuk.of(context);
    return ValueListenableBuilder(
      valueListenable: kabuk.acikKlasor,
      builder: (context, id, _) {
        final depo = context.depo;
        final k = depo.klasorBul(id);
        // Alan değişince başka alanın klasöründe kalınmaz.
        final klasor = k != null && k.alanId == depo.alan.id ? k : null;
        return _Icerik(
          klasorId: klasor?.id,
          onKlasor: (v) => kabuk.acikKlasor.value = v,
        );
      },
    );
  }
}

class _Icerik extends StatelessWidget {
  const _Icerik({required this.klasorId, required this.onKlasor});
  final String? klasorId;
  final ValueChanged<String?> onKlasor;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final klasor = depo.klasorBul(klasorId);
    final klasorler = depo.klasorler(ustId: klasorId);
    final sayfalar = depo.klasorSayfalari(klasorId);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 10,
        16,
        altMenuBoslugu(context),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  depo.yolYazisi(depo.alan.id, klasorId),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15.5, color: r.yazi),
                ),
              ),
            ),
            YuvarlakDugme(
              simge: S.klasorEkle,
              etiket: 'Klasör ekle',
              boyut: 48,
              onTap: () => klasorPenceresi(context, ustId: klasorId),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (klasor != null) ...[
              Dokun(
                etiket: 'Üst klasöre dön',
                onTap: () => onKlasor(klasor.ustId),
                child: const SizedBox(
                  width: 38,
                  height: 44,
                  child: Center(child: Simge(S.geri)),
                ),
              ),
              const SizedBox(width: 12),
              KlasorSimgesi(klasor.renk, genislik: 38),
              const SizedBox(width: 14),
            ] else
              const SizedBox(width: 5),
            Expanded(child: BuyukBaslik(klasor?.ad ?? 'Kitaplık')),
          ],
        ),
        const SizedBox(height: 14),
        if (klasorler.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: KlasorIzgarasi(
              klasorler: klasorler,
              kart: (k) => KlasorKarti(k, onTap: () => onKlasor(k.id)),
            ),
          ),
        for (final s in sayfalar)
          SayfaSatiri(s, onTap: () => sayfaAc(context, s.id)),
        if (klasorler.isEmpty && sayfalar.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 130),
            child: BosYazi(
              simge: S.kitaplik,
              baslik: klasor == null ? 'Kitaplığın boş' : 'Bu klasör boş',
              alt: 'Eklemek için + düğmesine dokun',
            ),
          ),
      ],
    );
  }
}
