import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../alanlar/alan_rozeti.dart';
import '../kilit/kilit.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kitaplik_ayari.dart';
import 'kitaplik_parcalari.dart';
import 'klasor_penceresi.dart';
import 'klasor_simgesi.dart';

/// Seçilen yer. [klasor] boşsa alanın en üstü, [alan] boşsa alanların
/// listesidir.
typedef KlasorYeri = ({String? alan, String? klasor});

extension YerBul on Depo {
  /// Pencere açıkken silinen ya da başka alana giden klasörün yerine, hâlâ
  /// duran en yakın üstü.
  KlasorYeri gecerliYer(KlasorYeri y) {
    final alan = y.alan;
    if (alan == null) return y;
    if (!alanlar.any((a) => a.id == alan)) {
      return (alan: this.alan.id, klasor: null);
    }
    String? son;
    for (final k in klasorYolu(y.klasor)) {
      if (k.silinme != null || k.alanId != alan) break;
      son = k.id;
    }
    return (alan: alan, klasor: son);
  }

  /// Bir adım yukarısı; en üstteyse boş döner.
  KlasorYeri? ustYer(KlasorYeri y, {bool alanlarVar = false}) {
    final g = gecerliYer(y);
    if (g.klasor != null) {
      return (alan: g.alan, klasor: klasorBul(g.klasor)!.ustId);
    }
    return alanlarVar && g.alan != null ? (alan: null, klasor: null) : null;
  }
}

/// Klasörlere adım adım girilen "nereye" penceresinin içi: başlık, dokununca
/// geri götüren yol, açık yerin klasörleri ve altta tek düğme.
class KlasorSecici extends StatelessWidget {
  const KlasorSecici({
    super.key,
    required this.baslik,
    required this.alt,
    required this.eylem,
    required this.yer,
    required this.onYer,
    required this.onSec,
    required this.onGeri,
    this.alanlar = false,
    this.tasinan = const {},
    this.bulundugu,
  });

  final String baslik;
  final String alt;

  /// Alttaki düğmenin yazısı.
  final String eylem;
  final KlasorYeri yer;
  final ValueChanged<KlasorYeri> onYer;
  final ValueChanged<KlasorYeri> onSec;

  /// En üstteyken geri okuna dokununca.
  final VoidCallback onGeri;

  /// Birden çok alan varsa yol alanların listesinden başlar.
  final bool alanlar;

  /// Taşınan klasörler; içlerine girilmez.
  final Set<String> tasinan;

  /// Taşınanların şimdiki yeri; orada düğme çalışmaz.
  final KlasorYeri? bulundugu;

  static const _simgeEni = 34.0;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final y = depo.gecerliYer(yer);
    final kilitli = Kilit.ornek?.klasorSorulur(y.klasor) ?? false;
    final ekle = y.alan == null || kilitli
        ? null
        : () => _yeniKlasor(context, y);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Dokun(
                etiket: 'Geri'.tr,
                onTap: () {
                  final ust = depo.ustYer(y, alanlarVar: alanlar);
                  ust == null ? onGeri() : onYer(ust);
                },
                child: const SizedBox(
                  width: 40,
                  height: 48,
                  child: Center(child: Simge(S.geri)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: PencereBasligi(baslik, alt: alt)),
              const SizedBox(width: 8),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: ekle == null ? .35 : 1,
                child: Dokun(
                  etiket: 'Yeni klasör'.tr,
                  onTap: ekle,
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
                      border: Border.all(color: r.camKenar),
                    ),
                    child: YeniKlasorSimgesi(genislik: _simgeEni, renk: r.yazi),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _Yol(y, alanlar: alanlar, onYer: onYer),
          const SizedBox(height: 4),
          Flexible(
            child: ConstrainedBox(
              // Az klasörde düğme bir aşağı bir yukarı zıplamasın.
              constraints: const BoxConstraints(minHeight: 188),
              child: _liste(context, y, kilitli),
            ),
          ),
          const SizedBox(height: 10),
          AnaDugme(
            eylem,
            onTap: y.alan == null || y == bulundugu ? null : () => onSec(y),
          ),
        ],
      ),
    );
  }

  Future<void> _yeniKlasor(BuildContext context, KlasorYeri y) async {
    final k = await klasorPenceresi(context, ustId: y.klasor, alanId: y.alan);
    if (k != null && context.mounted) onYer((alan: k.alanId, klasor: k.id));
  }

  Widget _liste(BuildContext context, KlasorYeri y, bool kilitli) {
    final depo = context.depo;
    if (kilitli) {
      // Kilitli klasörün içi burada da görünmez ama içine eklenebilir.
      return _Bilgi('Bu klasör kilitli, içindekiler görünmez'.tr);
    }
    final satirlar = y.alan == null
        ? [
            for (final a in depo.alanlar)
              _Satir(
                simge: AlanRozeti(
                  ad: a.ad,
                  simge: a.simge,
                  renk: a.renk,
                  boyut: _simgeEni,
                  kose: 11,
                ),
                ad: a.ad,
                alt: _sayi(
                  depo.klasorler(alanId: a.id).length,
                  depo.alanSayfaSayisi(a.id),
                ),
                onTap: () => onYer((alan: a.id, klasor: null)),
              ),
          ]
        : [
            for (final k in depo.siraliKlasor(
              depo.klasorler(ustId: y.klasor, alanId: y.alan),
            ))
              _klasor(context, k),
          ];
    if (satirlar.isEmpty) {
      return _Bilgi(
        y.klasor == null ? 'Henüz klasör yok'.tr : 'Burada başka klasör yok'.tr,
      );
    }
    return ListView(
      // Başka klasöre geçince liste baştan başlar.
      key: ValueKey(y),
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: satirlar,
    );
  }

  Widget _klasor(BuildContext context, Klasor k) {
    final depo = context.depo;
    final kapali = tasinan.contains(k.id);
    return _Satir(
      simge: KlasorSimgesi(k.renk, genislik: _simgeEni),
      ad: k.ad,
      alt: kapali
          ? 'Taşınacak klasör'.tr
          : Kilit.ornek?.klasorSorulur(k.id) ?? false
          ? 'Kilitli'.tr
          : _sayi(
              depo.klasorler(ustId: k.id, alanId: k.alanId).length,
              depo.klasorSayfaSayisi(k.id),
            ),
      kilitli: k.kilitli,
      onTap: kapali ? null : () => onYer((alan: k.alanId, klasor: k.id)),
    );
  }

  static String _sayi(int klasor, int sayfa) => klasor == 0 && sayfa == 0
      ? 'Boş'.tr
      : [
          if (klasor > 0) '{0} klasör'.trp([klasor]),
          if (sayfa > 0) '{0} sayfa'.trp([sayfa]),
        ].join(', ');
}

class _Satir extends StatelessWidget {
  const _Satir({
    required this.simge,
    required this.ad,
    required this.alt,
    required this.onTap,
    this.kilitli = false,
  });

  final Widget simge;
  final String ad;
  final String alt;
  final bool kilitli;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      kucul: .985,
      etiket: '$ad, $alt',
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
            child: Row(
              children: [
                SizedBox(width: 38, child: Center(child: simge)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w500,
                          color: r.yazi,
                        ),
                      ),
                      Text(
                        alt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: r.ikincil,
                        ),
                      ),
                    ],
                  ),
                ),
                if (kilitli)
                  const Padding(
                    padding: EdgeInsetsDirectional.only(start: 8),
                    child: KilitIsareti(),
                  ),
                if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Simge(S.ileriOk, boyut: 18, renk: r.silik),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bilgi extends StatelessWidget {
  const _Bilgi(this.metin);
  final String metin;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        metin,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: context.renk.ikincil),
      ),
    ),
  );
}

/// Açık yerin yolu. Son parça açık yerdir, diğerlerine dokununca oraya dönülür.
class _Yol extends StatelessWidget {
  const _Yol(this.yer, {required this.alanlar, required this.onYer});
  final KlasorYeri yer;
  final bool alanlar;
  final ValueChanged<KlasorYeri> onYer;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final parcalar = <(String, KlasorYeri)>[
      if (alanlar) ('Alanlar'.tr, (alan: null, klasor: null)),
      if (yer.alan != null) ...[
        (depo.alanBul(yer.alan!)!.ad, (alan: yer.alan, klasor: null)),
        for (final k in depo.klasorYolu(yer.klasor))
          (k.ad, (alan: yer.alan, klasor: k.id)),
      ],
    ];
    Widget hap(String ad, KlasorYeri y, bool son) => Dokun(
      etiket: son ? 'Açık yer: {0}'.trp([ad]) : '{0} yerine dön'.trp([ad]),
      onTap: son ? null : () => onYer(y),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Container(
          constraints: const BoxConstraints(minHeight: 32, maxWidth: 190),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          decoration: BoxDecoration(
            color: son
                ? r.vurgu
                : r.koyu
                ? r.dugme.withValues(alpha: .6)
                : const Color(0x12000000),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              ad,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                height: 1.3,
                fontWeight: son ? FontWeight.w600 : FontWeight.w500,
                color: son ? r.vurguUstu : r.ikincil,
              ),
            ),
          ),
        ),
      ),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        // Yol uzunsa sonu görünür.
        key: ValueKey(yer),
        scrollDirection: Axis.horizontal,
        reverse: parcalar.length > 1,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            for (final (i, p) in parcalar.indexed) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Simge(S.ileriOk, boyut: 15, renk: r.ikincil),
                ),
              hap(p.$1, p.$2, i == parcalar.length - 1),
            ],
          ],
        ),
      ),
    );
  }
}
