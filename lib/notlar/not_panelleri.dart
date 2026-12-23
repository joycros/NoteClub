import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import 'not_gorunumu.dart';
import 'not_islemleri.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/tablo_parcasi.dart';

/// Şeridin ve panelin sayfaya yaptırdığı, pencere açan işler.
class NotEylemleri {
  const NotEylemleri({
    required this.resim,
    required this.cizim,
    required this.ses,
    required this.tara,
    required this.baglanti,
    required this.formul,
  });

  final VoidCallback resim;
  final VoidCallback cizim;
  final VoidCallback ses;
  final VoidCallback tara;
  final VoidCallback baglanti;
  final VoidCallback formul;
}

/// Klavyenin yerine açılan "+" paneli.
class EklePaneli extends StatefulWidget {
  const EklePaneli({
    super.key,
    required this.editor,
    required this.eylemler,
    required this.klavyeyeDon,
  });

  final EditorState editor;
  final NotEylemleri eylemler;
  final VoidCallback klavyeyeDon;

  @override
  State<EklePaneli> createState() => _EklePaneliState();
}

class _EklePaneliState extends State<EklePaneli> {
  final _kaydirma = ScrollController();
  final _anahtarlar = List.generate(3, (_) => GlobalKey());
  int _sekme = 0;

  static const _adlar = ['Medya', 'Yazı', 'Listeler'];

  @override
  void dispose() {
    _kaydirma.dispose();
    super.dispose();
  }

  void _git(int i) {
    setState(() => _sekme = i);
    final c = _anahtarlar[i].currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 260));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final e = widget.editor, y = widget.eylemler;
    void cevir(Future<void> Function() f) {
      f();
      widget.klavyeyeDon();
    }

    final gruplar = [
      [
        (S.resim, 'Resim', y.resim),
        (S.cizim, 'Çizim', y.cizim),
        (S.ses, 'Ses', y.ses),
        (S.tara, 'Tara', y.tara),
      ],
      [
        (
          S.alinti,
          'Alıntı',
          () => cevir(() => e.turDegistir(QuoteBlockKeys.type)),
        ),
        (S.ayrac, 'Ayraç', () => cevir(() => e.parcaEkle(dividerNode()))),
        (S.baglanti, 'Bağlantı', y.baglanti),
        (S.tablo, 'Tablo', () => cevir(() => e.parcaEkle(tabloDugumu()))),
        (S.formul, 'Formül', y.formul),
      ],
      [
        (S.yapilacak, 'Yapılacak', () => cevir(e.yapilacakYap)),
        (
          S.liste,
          'Maddeli',
          () => cevir(() => e.turDegistir(BulletedListBlockKeys.type)),
        ),
        (
          S.numarali,
          'Numaralı',
          () => cevir(() => e.turDegistir(NumberedListBlockKeys.type)),
        ),
        (
          S.acKapa,
          'Aç kapa',
          () => cevir(
            () => e.turDegistir(AcKapa.tur, ek: {AcKapa.kapali: false}),
          ),
        ),
      ],
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final (i, ad) in _adlar.indexed)
                    Dokun(
                      etiket: '$ad bölümü',
                      secili: _sekme == i,
                      onTap: () => _git(i),
                      child: Container(
                        height: 36,
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _sekme == i ? r.vurgu : null,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          ad,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _sekme == i ? r.vurguUstu : r.ikincil,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            controller: _kaydirma,
            padding: EdgeInsets.fromLTRB(
              14,
              0,
              14,
              16 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, g) in gruplar.indexed) ...[
                  Padding(
                    key: _anahtarlar[i],
                    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                    child: Text(
                      _adlar[i],
                      style: TextStyle(fontSize: 13, color: r.ikincil),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (_, k) {
                      final en = (k.maxWidth - 24) / 4;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: [
                          for (final (s, ad, f) in g)
                            Dokun(
                              etiket: ad,
                              onTap: f,
                              child: SizedBox(
                                width: en,
                                child: Column(
                                  children: [
                                    Container(
                                      height: 54,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: r.panelKutu,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Simge(
                                        s,
                                        renk: r.yazi.withValues(alpha: .9),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      ad,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: r.yazi.withValues(alpha: .9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Aa" paneli: yazı boyu, biçim ve renkler. Seçim durur, klavye açılmaz.
class YaziPaneli extends StatelessWidget {
  const YaziPaneli({super.key, required this.editor});

  final EditorState editor;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      editor.selectionNotifier,
      editor.toggledStyleNotifier,
    ]),
    builder: (context, _) => _icerik(context),
  );

  Widget _icerik(BuildContext context) {
    final r = context.renk;
    final p = editor.secilenParca;
    final duzey = p?.type == HeadingBlockKeys.type
        ? (p!.attributes[HeadingBlockKeys.level] as num?)?.toInt() ?? 1
        : p?.type == ParagraphBlockKeys.type
        ? 0
        : -1;
    Widget kutu({
      required String etiket,
      required bool acik,
      required VoidCallback onTap,
      required Widget child,
      double yukseklik = 48,
    }) => Dokun(
      etiket: etiket,
      secili: acik,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: yukseklik),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: acik ? r.panelSecili : r.panelKutu,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
    Widget boy(String ad, int d, double boyut) => Expanded(
      child: kutu(
        etiket: ad,
        acik: duzey == d,
        yukseklik: 56,
        onTap: () => d == 0 ? editor.duzYaziYap() : editor.baslikYap(d),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              ad,
              style: TextStyle(
                fontSize: boyut,
                fontWeight: d == 0 ? FontWeight.w400 : FontWeight.w700,
                color: r.yazi,
              ),
            ),
          ),
        ),
      ),
    );
    Widget bicim(String yazi, String ad, String anahtar, TextStyle s) =>
        Expanded(
          child: kutu(
            etiket: ad,
            acik: editor.ozellikAcik(anahtar),
            onTap: () => editor.toggleAttribute(anahtar),
            child: Text(
              yazi,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: r.yazi,
              ).merge(s),
            ),
          ),
        );
    Widget baslik(String s) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Text(s, style: TextStyle(fontSize: 13, color: r.ikincil)),
    );
    Widget renkler(String anahtar) {
      final secili = renkBul(editor.secimRengi(anahtar));
      return LayoutBuilder(
        builder: (_, k) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final v in [null, ...VurguRenk.values])
              RenkDairesi(
                renk: v?.acikTon ?? r.panelKutu,
                etiket: v == null ? 'Renksiz' : 'Renk: ${v.okunus}',
                secili: v == secili,
                boyut: (k.maxWidth / 9 - 9.5).clamp(16, 25),
                onTap: () => editor.renkVer(anahtar, v),
              ),
          ],
        ),
      );
    }

    const ara = SizedBox(width: 8);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        14,
        2,
        14,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          baslik('Yazı boyu'),
          Row(
            children: [
              boy('Büyük', 1, 21),
              ara,
              boy('Orta', 2, 18),
              ara,
              boy('Küçük', 3, 16),
              ara,
              boy('Düz yazı', 0, 15),
            ],
          ),
          baslik('Biçim'),
          Row(
            children: [
              bicim('K', 'Kalın', AppFlowyRichTextKeys.bold, const TextStyle()),
              ara,
              bicim(
                'İ',
                'İtalik',
                AppFlowyRichTextKeys.italic,
                const TextStyle(fontStyle: FontStyle.italic),
              ),
              ara,
              bicim(
                'A',
                'Altı çizili',
                AppFlowyRichTextKeys.underline,
                const TextStyle(decoration: TextDecoration.underline),
              ),
              ara,
              bicim(
                'A',
                'Üstü çizili',
                AppFlowyRichTextKeys.strikethrough,
                const TextStyle(decoration: TextDecoration.lineThrough),
              ),
            ],
          ),
          baslik('Yazı rengi'),
          renkler(AppFlowyRichTextKeys.textColor),
          baslik('Vurgu'),
          renkler(AppFlowyRichTextKeys.backgroundColor),
        ],
      ),
    );
  }
}
