import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_araclari.dart';
import 'cizim_simgeleri.dart';

/// Şeritteki yerleri değişebilen araçlar. Ekle düğmesi hep başta, düzenleme
/// düğmesi hep sonda durur.
enum SeritAraci {
  kalem('Kalem', CizimSimgesi.kalem, Arac.kalem),
  fosforlu('Fosforlu', CizimSimgesi.fosforlu, Arac.fosforlu),
  silgi('Silgi', CizimSimgesi.silgi, Arac.silgi),
  sec('Seç', CizimSimgesi.kement, Arac.sec),
  lazer('Lazer işaretçi', CizimSimgesi.lazer, Arac.lazer),
  stil('Stili değiştir', CizimSimgesi.stil, Arac.stil),
  sekil('Şekil', CizimSimgesi.sekil, Arac.sekil),
  cetvel('Cetvel', CizimSimgesi.cetvel, null),
  kilit('Sayfa kilidi', CizimSimgesi.kilit, null);

  const SeritAraci(this._ad, this.simge, this.arac);
  final String _ad;
  String get ad => _ad.tr;
  final CizimSimgesi simge;
  final Arac? arac;

  static SeritAraci? bul(String ad) =>
      values.where((x) => x.name == ad).firstOrNull;
}

/// Kayıttaki sırayı okur. Sonradan eklenen araç listede yoksa kendi yerine
/// girer; tanınmayan ad (daha yeni sürümün aracı) atlanır.
List<SeritAraci> seritSirasi(List<String> kayit) {
  final l = <SeritAraci>[];
  for (final ad in kayit) {
    final x = SeritAraci.bul(ad);
    if (x != null && !l.contains(x)) l.add(x);
  }
  for (final x in SeritAraci.values) {
    if (!l.contains(x)) l.insert(x.index.clamp(0, l.length), x);
  }
  return l;
}

/// Şeritte görünen araçlar; kalem hiç gizlenmez.
List<SeritAraci> seritteki(AracAyarlari a) => [
  for (final x in seritSirasi(a.seritSirasi))
    if (x == SeritAraci.kalem || !a.seritGizli.contains(x.name)) x,
];

/// Araçların yerini değiştirme ve gizleme penceresi.
Future<void> seridiDuzenle(
  BuildContext context,
  AracAyarlari a,
  VoidCallback degisti,
) => altPencere<void>(context, icerik: (_) => _SeritPenceresi(a, degisti));

class _SeritPenceresi extends StatefulWidget {
  const _SeritPenceresi(this.a, this.degisti);
  final AracAyarlari a;
  final VoidCallback degisti;

  @override
  State<_SeritPenceresi> createState() => _SeritPenceresiState();
}

class _SeritPenceresiState extends State<_SeritPenceresi> {
  AracAyarlari get a => widget.a;

  void _yaz(VoidCallback f) {
    setState(f);
    widget.degisti();
  }

  void _tasi(int eski, int yeni) {
    final l = seritSirasi(a.seritSirasi);
    final x = l.removeAt(eski);
    l.insert(yeni.clamp(0, l.length), x);
    _yaz(() => a.seritSirasi = [for (final y in l) y.name]);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final l = seritSirasi(a.seritSirasi);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: PencereBasligi(
              'Araç şeridi'.tr,
              alt: 'Sürükleyip sırala, istemediğini gizle'.tr,
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ReorderableListView.builder(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              padding: EdgeInsets.zero,
              proxyDecorator: (w, _, _) => Material(
                color: r.panelSecili,
                borderRadius: BorderRadius.circular(18),
                child: w,
              ),
              itemCount: l.length,
              // Listenin kendisi yeni yeri eskisi çıkmamış gibi verir.
              onReorder: (e, y) => _tasi(e, y > e ? y - 1 : y),
              itemBuilder: (context, i) {
                final x = l[i];
                final acik =
                    x == SeritAraci.kalem || !a.seritGizli.contains(x.name);
                return Padding(
                  key: ValueKey(x),
                  padding: const EdgeInsetsDirectional.only(start: 8, end: 20),
                  child: Row(
                    children: [
                      ReorderableDragStartListener(
                        index: i,
                        child: Semantics(
                          label: '{0}, sürükleyip taşı'.trp([x.ad]),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Simge(
                                S.satirlar,
                                boyut: 20,
                                renk: r.silik,
                              ),
                            ),
                          ),
                        ),
                      ),
                      CizimSimge(x.simge, yazi: r.yazi),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ExcludeSemantics(
                          child: Text(
                            x.ad,
                            style: TextStyle(fontSize: 16, color: r.yazi),
                          ),
                        ),
                      ),
                      if (x != SeritAraci.kalem)
                        Anahtar(
                          acik: acik,
                          etiket: x.ad,
                          onDegis: (v) => _yaz(
                            () => v
                                ? a.seritGizli.remove(x.name)
                                : a.seritGizli.add(x.name),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: AnaDugme(
                    'İlk haline dön'.tr,
                    ikincil: true,
                    onTap: a.seritSirasi.isEmpty && a.seritGizli.isEmpty
                        ? null
                        : () => _yaz(() {
                            a.seritSirasi = [];
                            a.seritGizli = {};
                          }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnaDugme(
                    'Tamam'.tr,
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
