import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import 'not_gorunumu.dart';
import 'not_islemleri.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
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

/// Klavyenin yerine açılan "+" paneli: iki sütunlu, kutusuz liste.
class EklePaneli extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final r = context.renk;
    final e = editor, y = eylemler;
    VoidCallback cevir(Future<void> Function() f) => () {
      f();
      klavyeyeDon();
    };
    Widget harf(String h, [String? alt]) => SizedBox(
      width: 24,
      child: Text.rich(
        TextSpan(
          text: h,
          children: [
            if (alt != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.bottom,
                child: Transform.translate(
                  offset: const Offset(1, 1),
                  child: Text(
                    alt,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: r.yazi,
                    ),
                  ),
                ),
              ),
          ],
        ),
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 18,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: r.yazi,
        ),
      ),
    );
    Widget simge(SimgeVeri s) => Simge(s, renk: r.yazi);

    final temel = <(Widget, String, VoidCallback)>[
      (harf('T'), 'Düz yazı'.tr, cevir(e.duzYaziYap)),
      for (final d in const [1, 2, 3])
        (harf('B', '$d'), 'Başlık {0}'.trp([d]), cevir(() => e.baslikEkle(d))),
      (
        simge(S.liste),
        'Maddeli liste'.tr,
        cevir(() => e.turEkle(BulletedListBlockKeys.type)),
      ),
      (
        simge(S.numarali),
        'Numaralı liste'.tr,
        cevir(() => e.turEkle(NumberedListBlockKeys.type)),
      ),
      (
        simge(S.yapilacak),
        'Yapılacak'.tr,
        cevir(
          () => e.turEkle(
            TodoListBlockKeys.type,
            ek: {TodoListBlockKeys.checked: false},
          ),
        ),
      ),
      (
        simge(S.acKapa),
        'Aç kapa listesi'.tr,
        cevir(() => e.turEkle(AcKapa.tur, ek: {AcKapa.kapali: false})),
      ),
      (simge(S.tablo), 'Tablo'.tr, cevir(() => e.parcaEkle(tabloDugumu()))),
      (
        simge(S.alinti),
        'Alıntı'.tr,
        cevir(() => e.turEkle(QuoteBlockKeys.type)),
      ),
      (
        simge(S.bilgiKutusu),
        'Bilgi kutusu'.tr,
        cevir(() => e.turEkle(BilgiKutusu.tur)),
      ),
      (simge(S.ayrac), 'Ayraç'.tr, cevir(() => e.parcaEkle(dividerNode()))),
      (simge(S.formul), 'Formül'.tr, y.formul),
      (simge(S.baglanti), 'Bağlantı'.tr, y.baglanti),
    ];
    final medya = <(Widget, String, VoidCallback)>[
      (simge(S.resim), 'Resim'.tr, y.resim),
      (simge(S.cizim), 'Çizim'.tr, y.cizim),
      (simge(S.ses), 'Ses'.tr, y.ses),
      (simge(S.tara), 'Belge tara'.tr, y.tara),
    ];

    Widget parca((Widget, String, VoidCallback) p) => Dokun(
      etiket: p.$2,
      onTap: p.$3,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 45),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              p.$1,
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  p.$2,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, height: 1.2, color: r.yazi),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Çok büyük yazıda kelimeler bölünmesin diye tek sütun olur.
    final tek = MediaQuery.textScalerOf(context).scale(10) > 13.5;
    Iterable<Widget> bolum(
      String ad,
      List<(Widget, String, VoidCallback)> l,
    ) sync* {
      yield Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: Text(ad, style: TextStyle(fontSize: 13.5, color: r.ikincil)),
        ),
      );
      if (tek) {
        yield* l.map(parca);
        return;
      }
      for (var i = 0; i < l.length; i += 2) {
        yield Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: parca(l[i])),
            const SizedBox(width: 10),
            Expanded(
              child: i + 1 < l.length ? parca(l[i + 1]) : const SizedBox(),
            ),
          ],
        );
      }
    }

    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        25,
        2,
        18,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...bolum('Temel'.tr, temel), ...bolum('Medya'.tr, medya)],
      ),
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
                etiket: v == null ? 'Renksiz'.tr : 'Renk: {0}'.trp([v.okunus]),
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
          baslik('Yazı boyu'.tr),
          Row(
            children: [
              boy('Büyük'.tr, 1, 21),
              ara,
              boy('Orta'.tr, 2, 18),
              ara,
              boy('Küçük'.tr, 3, 16),
              ara,
              boy('Düz yazı'.tr, 0, 15),
            ],
          ),
          baslik('Biçim'.tr),
          Row(
            children: [
              bicim(
                kalinHarf,
                'Kalın'.tr,
                AppFlowyRichTextKeys.bold,
                const TextStyle(),
              ),
              ara,
              bicim(
                italikHarf,
                'İtalik'.tr,
                AppFlowyRichTextKeys.italic,
                const TextStyle(fontStyle: FontStyle.italic),
              ),
              ara,
              bicim(
                'A',
                'Altı çizili'.tr,
                AppFlowyRichTextKeys.underline,
                const TextStyle(decoration: TextDecoration.underline),
              ),
              ara,
              bicim(
                'A',
                'Üstü çizili'.tr,
                AppFlowyRichTextKeys.strikethrough,
                const TextStyle(decoration: TextDecoration.lineThrough),
              ),
            ],
          ),
          baslik('Yazı rengi'.tr),
          renkler(AppFlowyRichTextKeys.textColor),
          baslik('Vurgu'.tr),
          renkler(AppFlowyRichTextKeys.backgroundColor),
        ],
      ),
    );
  }
}
