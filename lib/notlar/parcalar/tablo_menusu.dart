import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../dil/dil.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';
import '../../ortak/secilen_simgeler.dart';
import '../../ortak/simgeler.dart';
import '../not_gorunumu.dart';
import 'tablo_islemleri.dart';

/// Sütunun ya da satırın tutamacına basınca açılan menü. [aralik] birden çok
/// sütunu (satırı) kapsıyorsa işler hepsine yapılır.
Future<void> bolumMenusu(
  BuildContext context, {
  required EditorState editor,
  required Node tablo,
  required TableDirection yon,
  required HucreAraligi aralik,
  required Rect kaynak,
}) {
  final sutun = yon == TableDirection.col;
  final a = aralik;
  final cok = sutun ? a.x1 > a.x0 : a.y1 > a.y0;
  final sagdan = Directionality.of(context) == TextDirection.rtl;
  final baslikAdi = sutun ? Tablo.baslikSutunu : Tablo.baslikSatiri;
  return _menu(
    context,
    kaynak,
    sutun ? 'Sütun'.tr : 'Satır'.tr,
    (kapat) => [
      // Hangi sütundan açılırsa açılsın, başlık olan hep ilk sütundur.
      TabloAnahtari(
        simge: sutun ? S.tablo : S.baslikSatiri,
        ad: sutun ? 'Başlık sütunu'.tr : 'Başlık satırı'.tr,
        acik: tablo.attributes[baslikAdi] == true,
        onDegis: (v) => editor.tabloOzelligi(tablo, baslikAdi, v),
      ),
      _RenkSatiri(
        secili: _ortakRenk(tablo, a),
        onSec: (r) {
          kapat();
          editor.tabloRenkVer(tablo, a, r == null ? null : renkKodu(r));
        },
      ),
      TabloSatiri(
        sutun ? S.geri : S.yukariOk,
        sutun
            ? (sagdan ? 'Sağına ekle'.tr : 'Soluna ekle'.tr)
            : 'Üstüne ekle'.tr,
        () {
          kapat();
          editor.tabloyaAc(
            tablo,
            yon,
            sutun ? a.x0 : a.y0,
            sutun: sutun ? 0 : a.x0,
            satir: sutun ? a.y0 : 0,
          );
        },
      ),
      TabloSatiri(
        sutun ? S.sagaOk : S.asagiOk,
        sutun
            ? (sagdan ? 'Soluna ekle'.tr : 'Sağına ekle'.tr)
            : 'Altına ekle'.tr,
        () {
          kapat();
          editor.tabloyaAc(
            tablo,
            yon,
            (sutun ? a.x1 : a.y1) + 1,
            sutun: sutun ? 0 : a.x0,
            satir: sutun ? a.y0 : 0,
          );
        },
      ),
      TabloSatiri(S.kopyala, 'Çoğalt'.tr, () {
        kapat();
        editor.tabloBolumCogalt(tablo, yon, a);
      }),
      TabloSatiri(S.silgiKutu, 'İçini temizle'.tr, () {
        kapat();
        editor.tabloTemizle(tablo, a);
      }),
      TabloSatiri(
        S.cop,
        sutun
            ? (cok ? 'Sütunları sil'.tr : 'Sütunu sil'.tr)
            : (cok ? 'Satırları sil'.tr : 'Satırı sil'.tr),
        () {
          kapat();
          editor.tabloBolumSil(tablo, yon, a);
        },
        sil: true,
      ),
    ],
  );
}

/// Tablonun köşesindeki "…" menüsü.
Future<void> tabloMenusu(
  BuildContext context, {
  required EditorState editor,
  required Node tablo,
  required Rect kaynak,
}) => _menu(
  context,
  kaynak,
  'Tablo'.tr,
  (kapat) => [
    TabloAnahtari(
      simge: S.baslikSatiri,
      ad: 'Başlık satırı'.tr,
      acik: tablo.attributes[Tablo.baslikSatiri] == true,
      onDegis: (v) => editor.tabloOzelligi(tablo, Tablo.baslikSatiri, v),
    ),
    TabloAnahtari(
      simge: S.tablo,
      ad: 'Başlık sütunu'.tr,
      acik: tablo.attributes[Tablo.baslikSutunu] == true,
      onDegis: (v) => editor.tabloOzelligi(tablo, Tablo.baslikSutunu, v),
    ),
    TabloSatiri(S.altaYaz, 'Altına yazı ekle'.tr, () {
      kapat();
      editor.tabloAltinaYaz(tablo);
    }),
    TabloSatiri(S.kopyala, 'Çoğalt'.tr, () {
      kapat();
      editor.tabloCogalt(tablo);
    }),
    if (editor.tabloTasinir(tablo, yukari: true))
      TabloSatiri(S.yukariOk, 'Yukarı taşı'.tr, () {
        kapat();
        editor.tabloTasi(tablo, yukari: true);
      }),
    if (editor.tabloTasinir(tablo, yukari: false))
      TabloSatiri(S.asagiOk, 'Aşağı taşı'.tr, () {
        kapat();
        editor.tabloTasi(tablo, yukari: false);
      }),
    TabloSatiri(S.cop, 'Tabloyu sil'.tr, () {
      kapat();
      editor.tabloSilTum(tablo);
    }, sil: true),
  ],
);

VurguRenk? _ortakRenk(Node tablo, HucreAraligi a) {
  final l = {
    for (var x = a.x0; x <= a.x1; x++)
      for (var y = a.y0; y <= a.y1; y++)
        tabloHucresi(tablo, x, y)?.attributes[Tablo.zemin],
  };
  return l.length == 1 ? renkBul(l.first) : null;
}

Future<void> _menu(
  BuildContext context,
  Rect kaynak,
  String baslik,
  List<Widget> Function(VoidCallback kapat) satirlar,
) => yanMenu<void>(
  context,
  kaynak: kaynak,
  icerik: (context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Text(
              baslik,
              style: TextStyle(fontSize: 13, color: context.renk.ikincil),
            ),
          ),
        ),
        ...satirlar(() => Navigator.pop(context)),
      ],
    ),
  ),
);

class TabloSatiri extends StatelessWidget {
  const TabloSatiri(
    this.simge,
    this.ad,
    this.onTap, {
    super.key,
    this.sil = false,
  });
  final SimgeVeri simge;
  final String ad;
  final VoidCallback onTap;
  final bool sil;

  @override
  Widget build(BuildContext context) =>
      MenuSatiri(simge: simge, ad: ad, onTap: onTap, sil: sil, yukseklik: 44);
}

/// Menü açıkken basılan aç kapa satırı; menü kapanmaz, tablo hemen değişir.
class TabloAnahtari extends StatefulWidget {
  const TabloAnahtari({
    super.key,
    required this.simge,
    required this.ad,
    required this.acik,
    required this.onDegis,
  });
  final SimgeVeri simge;
  final String ad;
  final bool acik;
  final ValueChanged<bool> onDegis;

  @override
  State<TabloAnahtari> createState() => _TabloAnahtariState();
}

class _TabloAnahtariState extends State<TabloAnahtari> {
  late bool _acik = widget.acik;

  void _degis(bool v) {
    setState(() => _acik = v);
    widget.onDegis(v);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 20, end: 14),
    child: Row(
      children: [
        Simge(widget.simge, renk: context.renk.yazi),
        const SizedBox(width: 16),
        Expanded(
          child: ExcludeSemantics(
            child: Text(
              widget.ad,
              style: TextStyle(
                fontSize: 16,
                height: 1.25,
                color: context.renk.yazi,
              ),
            ),
          ),
        ),
        Anahtar(acik: _acik, etiket: widget.ad, onDegis: _degis),
      ],
    ),
  );
}

/// "Renk" satırı; basınca altında renkler açılır.
class _RenkSatiri extends StatefulWidget {
  const _RenkSatiri({required this.secili, required this.onSec});
  final VurguRenk? secili;
  final ValueChanged<VurguRenk?> onSec;

  @override
  State<_RenkSatiri> createState() => _RenkSatiriState();
}

class _RenkSatiriState extends State<_RenkSatiri> {
  bool _acik = false;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Dokun(
          etiket: 'Renk'.tr,
          secili: _acik,
          kucul: .98,
          onTap: () => setState(() => _acik = !_acik),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Simge(S.damla, renk: r.yazi),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Renk'.tr,
                      style: TextStyle(
                        fontSize: 16,
                        color: r.yazi,
                        height: 1.25,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _acik ? ceyrekDonus(context) : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Simge(S.ileriOk, boyut: 19, renk: r.ikincil),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.topCenter,
          child: !_acik
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  child: ZeminRenkleri(
                    secili: widget.secili,
                    onSec: widget.onSec,
                  ),
                ),
        ),
      ],
    );
  }
}

/// "Renksiz" ve sekiz renk; tablo hücresi ve bilgi kutusu için.
class ZeminRenkleri extends StatelessWidget {
  const ZeminRenkleri({super.key, required this.secili, required this.onSec});
  final VurguRenk? secili;
  final ValueChanged<VurguRenk?> onSec;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (final v in [null, ...VurguRenk.values])
        RenkDairesi(
          renk: v?.acikTon ?? context.renk.panelSecili,
          etiket: v == null ? 'Renksiz'.tr : 'Renk: {0}'.trp([v.okunus]),
          secili: v == secili,
          boyut: 27,
          onTap: () => onSec(v),
        ),
    ],
  );
}
