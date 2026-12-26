import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
import 'parcalar/cizim_parcasi.dart';
import 'parcalar/formul_parcasi.dart';
import 'parcalar/kutu_parca.dart';
import 'parcalar/resim_parcasi.dart';
import 'parcalar/sayfa_parcasi.dart';
import 'parcalar/ses_parcasi.dart';
import 'parcalar/tablo_parcasi.dart';

/// Renk seçimi nota açık tonuyla yazılır; ekranda temaya göre çevrilir.
String renkKodu(VurguRenk r) =>
    '0x${r.acikTon.toARGB32().toRadixString(16).padLeft(8, '0')}';

VurguRenk? renkBul(Object? kod) {
  for (final r in VurguRenk.values) {
    if (renkKodu(r) == kod) return r;
  }
  return null;
}

/// Yazı rengini ve vurguyu bu temada okunacak hale getirir.
TextStyle? _temayaUydur(TextStyle? s, Attributes? a, Renkler r) {
  if (s == null || a == null) return s;
  final yazi = renkBul(a[AppFlowyRichTextKeys.textColor]);
  final arka = renkBul(a[AppFlowyRichTextKeys.backgroundColor]);
  return s.copyWith(
    color: yazi == null ? null : r.ton(yazi),
    backgroundColor: arka?.acikTon.withValues(alpha: r.koyu ? .36 : .5),
  );
}

/// Ayarlar › Not yazı boyutu.
const yaziBoyutlari = {'kucuk': 14.5, 'orta': 16.0, 'buyuk': 18.5};

double notBoyutu(Depo d) => yaziBoyutlari[d.ayar('yazi_boyutu')] ?? 16;

EditorStyle notStili(Renkler r, {double boyut = 16, double yan = 22}) =>
    EditorStyle.mobile(
      padding: EdgeInsets.symmetric(horizontal: yan),
      // Yön satırın kendi yazısından anlaşılır: Arapça satır sağdan başlar.
      defaultTextDirection: blockComponentTextDirectionAuto,
      cursorColor: VurguRenk.mavi.acikTon,
      dragHandleColor: VurguRenk.mavi.acikTon,
      selectionColor: r.yaziSecim,
      cursorWidth: 2.2,
      mobileDragHandleBallSize: const Size(12, 12),
      textStyleConfiguration: TextStyleConfiguration(
        text: TextStyle(
          fontFamily: arayuzYazi,
          fontSize: boyut,
          color: r.yazi.withValues(alpha: .94),
        ),
        bold: const TextStyle(fontWeight: FontWeight.w700),
        href: TextStyle(
          color: r.ton(VurguRenk.mavi),
          decoration: TextDecoration.underline,
          decorationColor: r.ton(VurguRenk.mavi).withValues(alpha: .5),
        ),
        code: TextStyle(
          fontFamily: 'monospace',
          fontSize: boyut * .92,
          backgroundColor: r.panelKutu,
        ),
        lineHeight: 1.56,
        applyHeightToFirstAscent: true,
        applyHeightToLastDescent: true,
      ),
      textSpanDecorator: (context, node, index, text, before, after) {
        return TextSpan(
          text: before.text,
          children: before.children,
          style: _temayaUydur(before.style, text.attributes, r),
        );
      },
    );

/// Notun içindeki parçaların (paragraf, liste, başlık...) görünüşü.
Map<String, BlockComponentBuilder> notParcalari(
  Renkler r, {
  double boyut = 16,
  required String ipucu,
  VoidCallback? altaDokunuldu,
}) {
  final satir = boyut * 1.56;
  final duz = BlockComponentConfiguration(
    padding: (_) => const EdgeInsets.symmetric(vertical: 4),
    placeholderText: (_) => '',
    placeholderTextStyle: (_, {textSpan}) => TextStyle(color: r.silik),
    indentPadding: (_, yon) =>
        const EdgeInsetsDirectional.only(start: 24).resolve(yon),
  );
  final liste = duz.copyWith(
    padding: (_) => const EdgeInsets.symmetric(vertical: 3),
  );
  final kutu = duz.copyWith(
    padding: (_) => const EdgeInsets.symmetric(vertical: 8),
  );
  // Başında silme tuşuna basınca aç kapa da düz yazıya dönsün.
  for (final t in const [AcKapa.tur, BilgiKutusu.tur]) {
    if (!convertibleBlockTypes.contains(t)) convertibleBlockTypes.add(t);
  }
  return {
    PageBlockKeys.type: altaDokunuldu == null
        ? PageBlockComponentBuilder()
        : SayfaParcasi(altaDokunuldu: altaDokunuldu),
    ParagraphBlockKeys.type: ParagraphBlockComponentBuilder(
      configuration: duz.copyWith(
        placeholderText: (_) => ipucu,
        textStyle: (n, {textSpan}) =>
            n.parent != null && baslikHucresi(n.parent!)
            ? const TextStyle(fontWeight: FontWeight.w600)
            : const TextStyle(),
      ),
      showPlaceholder: (editor, node) =>
          node.delta?.isEmpty == true &&
          node.parent?.children.length == 1 &&
          (node.path.length == 1 || node.parent?.type == AcKapa.tur),
    ),
    TodoListBlockKeys.type: TodoListBlockComponentBuilder(
      configuration: liste.copyWith(
        padding: (_) => const EdgeInsets.symmetric(vertical: 5),
      ),
      textStyleBuilder: (tamam) => tamam
          ? TextStyle(
              color: r.ikincil.withValues(alpha: .85),
              decoration: TextDecoration.lineThrough,
              decorationColor: r.ikincil,
            )
          : const TextStyle(),
      iconBuilder: (_, node, degistir) => _TikKutusu(
        tamam: node.attributes[TodoListBlockKeys.checked] == true,
        satir: satir,
        onTap: degistir,
      ),
    ),
    BulletedListBlockKeys.type: BulletedListBlockComponentBuilder(
      configuration: liste,
      iconBuilder: (_, node) => _MaddeIsareti(node: node, satir: satir),
    ),
    NumberedListBlockKeys.type: NumberedListBlockComponentBuilder(
      configuration: liste,
      iconBuilder: (_, node, _) => Container(
        constraints: BoxConstraints(minWidth: 26, minHeight: satir),
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: Text(
          '${_sira(node)}.',
          style: TextStyle(
            fontSize: boyut,
            height: 1.56,
            color: r.ikincil,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ),
    QuoteBlockKeys.type: QuoteBlockComponentBuilder(
      configuration: duz.copyWith(
        textStyle: (_, {textSpan}) => TextStyle(color: r.ikincil),
      ),
      iconBuilder: (_, _) => Container(
        width: 3,
        margin: const EdgeInsetsDirectional.only(end: 14),
        decoration: BoxDecoration(
          color: r.silik,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
    HeadingBlockKeys.type: HeadingBlockComponentBuilder(
      configuration: duz.copyWith(
        padding: (n) => EdgeInsets.only(
          top: n.path.equals([0]) ? 2 : (_duzey(n) == 1 ? 16 : 12),
          bottom: 2,
        ),
        placeholderText: (n) => 'Başlık'.tr,
      ),
      textStyleBuilder: (duzey) => TextStyle(
        fontFamily: baslikYazi,
        fontWeight: FontWeight.w600,
        fontSize: boyut * const [1.65, 1.38, 1.18][(duzey - 1).clamp(0, 2)],
        height: 1.3,
        color: r.koyu ? Colors.white : r.yazi,
      ),
    ),
    AcKapa.tur: AcKapaBuilder(
      configuration: duz.copyWith(
        placeholderText: (_) => 'Aç kapa'.tr,
        indentPadding: (_, yon) => const EdgeInsetsDirectional.only(
          start: AcKapa.girinti,
        ).resolve(yon),
      ),
    ),
    BilgiKutusu.tur: BilgiKutusuBuilder(
      configuration: duz.copyWith(
        padding: (_) => const EdgeInsets.symmetric(vertical: 6),
        placeholderText: (_) => 'Bilgi yaz'.tr,
      ),
    ),
    ResimParcasi.tur: KutuParcaBuilder(configuration: kutu, yap: resimYap),
    SesParcasi.tur: KutuParcaBuilder(configuration: kutu, yap: sesYap),
    CizimParcasi.tur: KutuParcaBuilder(configuration: kutu, yap: cizimYap),
    FormulParcasi.tur: KutuParcaBuilder(configuration: kutu, yap: formulYap),
    TableBlockKeys.type: TabloBuilder(
      configuration: kutu,
      cizgi: r.silik.withValues(alpha: .45),
    ),
    TableCellBlockKeys.type: HucreBuilder(),
    DividerBlockKeys.type: DividerBlockComponentBuilder(
      configuration: duz,
      lineColor: r.silik.withValues(alpha: .5),
      height: 18,
    ),
    errorBlockComponentBuilderKey: KutuParcaBuilder(
      configuration: kutu,
      yap: _yeniParca,
    ),
  }..forEach((_, b) => b.showActions = (_) => false);
}

/// Kalın ve italik düğmesinin harfi; Türkçede K ve İ, diğer dillerde B ve I.
String get kalinHarf => Dil.simdi == Dil.tr ? 'K' : 'B';
String get italikHarf => Dil.simdi == Dil.tr ? 'İ' : 'I';

/// Daha yeni bir sürümün parçası: görünmez ama notta durur.
Widget _yeniParca(BuildContext context, Node n, EditorState e) {
  final r = context.renk;
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: r.panelKutu,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      'Bu parça daha yeni bir sürümden. Burada görünmez ama silinmez.'.tr,
      style: TextStyle(fontSize: 14, color: r.ikincil, height: 1.4),
    ),
  );
}

int _duzey(Node n) => (n.attributes[HeadingBlockKeys.level] as int?) ?? 1;

int _sira(Node node) {
  var s = 1;
  var n = node;
  while (n.previous != null && n.previous!.type == NumberedListBlockKeys.type) {
    s++;
    n = n.previous!;
  }
  final ilk = n.attributes[NumberedListBlockKeys.number];
  return ilk is int ? ilk + s - 1 : s;
}

class _TikKutusu extends StatelessWidget {
  const _TikKutusu({
    required this.tamam,
    required this.satir,
    required this.onTap,
  });

  final bool tamam;
  final double satir;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Semantics(
      checked: tamam,
      label: 'Yapılacak'.tr,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: satir,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: tamam ? VurguRenk.mavi.acikTon : Colors.transparent,
                border: Border.all(
                  width: 1.7,
                  color: tamam ? VurguRenk.mavi.acikTon : r.silik,
                ),
              ),
              child: tamam
                  ? const Simge(
                      S.tik,
                      boyut: 15,
                      kalinlik: 3,
                      renk: Color(0xFF111111),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _MaddeIsareti extends StatelessWidget {
  const _MaddeIsareti({required this.node, required this.satir});

  final Node node;
  final double satir;

  @override
  Widget build(BuildContext context) {
    var derinlik = 0;
    for (var p = node.parent; p != null; p = p.parent) {
      if (p.type == BulletedListBlockKeys.type) derinlik++;
    }
    final c = context.renk.ikincil;
    return SizedBox(
      width: 24,
      height: satir,
      child: Align(
        alignment: const Alignment(-.55, 0),
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: derinlik.isEven || derinlik == 1
                ? BoxShape.circle
                : BoxShape.rectangle,
            color: derinlik == 1 ? null : c,
            border: derinlik == 1 ? Border.all(color: c, width: 1.4) : null,
          ),
        ),
      ),
    );
  }
}
