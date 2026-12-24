import 'package:flutter/material.dart';

import '../kilit/kilit.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'klasor_penceresi.dart';
import 'klasor_simgesi.dart';

/// Seçilen yer. [id] boşsa kitaplığın kendisi seçilmiştir.
typedef KlasorYeri = ({String? id});

/// İç içe klasörleri gösteren seçim listesi.
class KlasorSecici extends StatelessWidget {
  const KlasorSecici({
    super.key,
    required this.onSec,
    this.gizle = const {},
    this.alanId,
  });

  final ValueChanged<KlasorYeri> onSec;

  /// Taşırken klasörün kendisi ve altındakiler gösterilmez.
  final Set<String> gizle;
  final String? alanId;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final alan = alanId ?? depo.alan.id;
    final satirlar = <Widget>[];

    Widget satir(Widget sol, String ad, int derinlik, VoidCallback f) => Dokun(
      kucul: .985,
      etiket: ad,
      onTap: f,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: EdgeInsets.fromLTRB(8 + derinlik.clamp(0, 6) * 22, 4, 8, 4),
          child: Row(
            children: [
              SizedBox(width: 38, child: Center(child: sol)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: r.yazi,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    void ekle(String? ust, int derinlik) {
      for (final k in depo.klasorler(ustId: ust, alanId: alan)) {
        if (gizle.contains(k.id)) continue;
        satirlar.add(
          satir(
            KlasorSimgesi(k.renk, genislik: 34),
            k.ad,
            derinlik,
            () => onSec((id: k.id)),
          ),
        );
        // Kilitli klasörün içi burada da görünmez.
        if (!(Kilit.ornek?.klasorSorulur(k.id) ?? false)) {
          ekle(k.id, derinlik + 1);
        }
      }
    }

    satirlar.add(
      satir(
        Simge(S.kitaplik, renk: r.yazi, boyut: 25),
        '${depo.alanBul(alan)!.ad} kitaplığı',
        0,
        () => onSec((id: null)),
      ),
    );
    ekle(null, 0);
    if (alan == depo.alan.id) {
      satirlar.add(
        satir(Simge(S.klasorEkle, renk: r.ikincil), 'Yeni klasör', 0, () async {
          final k = await klasorPenceresi(context);
          if (k != null) onSec((id: k.id));
        }),
      );
    }
    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: satirlar,
    );
  }
}
