import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../dil/dil.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';

/// Aç kapa listesi: başlığa dokunulunca altındakiler gizlenir ya da görünür.
abstract final class AcKapa {
  static const tur = 'ac_kapa';
  static const kapali = 'kapali';
  static String get bosYazisi => 'İçi boş. Yazmak için dokun.'.tr;

  static bool kapaliMi(Node n) => n.attributes[kapali] == true;

  /// İçinde yazı ya da parça var mı? Yalnız boş satırlar varsa boş sayılır.
  static bool bosMu(Node n) => n.children.every(
    (c) =>
        c.type == ParagraphBlockKeys.type &&
        (c.delta?.isEmpty ?? true) &&
        c.children.isEmpty,
  );

  /// Okun yeri; içindekiler de bu kadar içeriden başlar.
  static const girinti = 28.0;
}

Node acKapaDugumu({Delta? yazi, bool kapali = false}) => Node(
  type: AcKapa.tur,
  attributes: {
    blockComponentDelta: (yazi ?? Delta()).toJson(),
    AcKapa.kapali: kapali,
  },
);

/// Açık başlıkta Enter içine, kapalıda altına yeni satır açar. Dolu başlığın
/// en başında ise üstüne boş bir aç kapa gelir: yazı, içindekilerden ayrılmaz.
Future<bool> acKapadaYeniSatir(EditorState e) async {
  final s = e.selection;
  if (s == null || !s.isCollapsed) return false;
  final n = e.getNodeAtPath(s.start.path);
  final d = n?.delta;
  if (n == null || d == null || n.type != AcKapa.tur) return false;
  final yer = s.start.offset;
  final kapali = AcKapa.kapaliMi(n);
  final t = e.transaction;
  if (yer == 0 && d.isNotEmpty) {
    t
      ..insertNode(n.path, acKapaDugumu(kapali: true))
      ..afterSelection = Selection.collapsed(Position(path: n.path.next));
    await e.apply(t);
    return true;
  }
  final kalan = d.slice(yer);
  if (yer < d.length) t.deleteText(n, yer, d.length - yer);
  final yol = kapali ? n.path.next : [...n.path, 0];
  t
    ..insertNode(
      yol,
      kapali
          ? acKapaDugumu(yazi: kalan, kapali: true)
          : paragraphNode(delta: kalan),
    )
    ..afterSelection = Selection.collapsed(Position(path: yol));
  await e.apply(t);
  return true;
}

/// [n]yi gizleyen en dıştaki kapalı aç kapa. [disi] verilirse onun da içinde
/// olduğu aç kapalar sayılmaz.
Node? _gizleyen(Node n, Node disi) {
  Node? son;
  for (var p = n.parent; p != null; p = p.parent) {
    if (p.type != AcKapa.tur || !AcKapa.kapaliMi(p)) continue;
    if (!p.path.isAncestorOf(disi.path)) son = p;
  }
  return son;
}

/// Satırın başında silme tuşu yazıyı bir öncekine ekler. Üstteki aç kapa
/// kapalıysa editör onu içindeki gizli satıra ekler, yazı da imleç de
/// gözden kaybolurdu; burada görünen başlığa eklenir.
bool kapaliAcKapayaBirlestir(EditorState e) {
  final s = e.selection;
  if (s == null || !s.isCollapsed || s.start.offset != 0) return false;
  final n = e.getNodeAtPath(s.start.path);
  if (n == null || n.delta == null || convertibleBlockTypes.contains(n.type)) {
    return false;
  }
  // İçerideki son satır önce dışarı çıkar.
  if (n.next == null &&
      n.children.isEmpty &&
      n.parent?.parent != null &&
      n.parent?.delta != null) {
    return false;
  }
  final ustteki = n.previousNodeWhere(
    (x) => x.delta != null || x.type == TableBlockKeys.type,
  );
  final baslik = ustteki == null ? null : _gizleyen(ustteki, n);
  if (baslik == null) return false;
  final yer = baslik.delta!.length;
  final t = e.transaction;
  if (n.delta!.isNotEmpty) t.mergeText(baslik, n);
  t
    ..insertNodes(n.path.next, [for (final c in n.children) c.deepCopy()])
    ..deleteNode(n)
    ..afterSelection = Selection.collapsed(
      Position(path: baslik.path, offset: yer),
    );
  e.apply(t);
  return true;
}

/// Ekran klavyesinin silme tuşu editöre kısayollardan geçmeden gelir.
class AcKapaSilme extends AppFlowyKeyboardServiceInterceptor {
  @override
  Future<bool> interceptDelete(
    TextEditingDeltaDeletion deletion,
    EditorState editorState,
  ) async => kapaliAcKapayaBirlestir(editorState);
}

class AcKapaBuilder extends BlockComponentBuilder {
  AcKapaBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext c) => AcKapaParcasi(
    key: c.node.key,
    node: c.node,
    configuration: configuration,
  );

  @override
  BlockComponentValidate get validate =>
      (n) => n.delta != null;
}

class AcKapaParcasi extends BlockComponentStatefulWidget {
  const AcKapaParcasi({
    super.key,
    required super.node,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<AcKapaParcasi> createState() => _AcKapaParcasiState();
}

class _AcKapaParcasiState extends State<AcKapaParcasi>
    with
        SelectableMixin,
        DefaultSelectableMixin,
        BlockComponentConfigurable,
        BlockComponentBackgroundColorMixin,
        NestedBlockComponentStatefulWidgetMixin,
        BlockComponentTextDirectionMixin,
        BlockComponentAlignMixin {
  @override
  final forwardKey = GlobalKey(debugLabel: 'ac_kapa_yazi');

  @override
  GlobalKey<State<StatefulWidget>> get containerKey => widget.node.key;

  @override
  GlobalKey<State<StatefulWidget>> blockComponentKey = GlobalKey(
    debugLabel: AcKapa.tur,
  );

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  bool get _kapali => AcKapa.kapaliMi(node);

  void _degistir() {
    final e = editorState;
    final s = e.selection;
    // Gizlenecek satırda imleç kalmasın.
    final icinde =
        s != null &&
        s.start.path.length > node.path.length &&
        s.start.path.sublist(0, node.path.length).equals(node.path);
    final t = e.transaction..updateNode(node, {AcKapa.kapali: !_kapali});
    if (icinde && !_kapali) {
      t.afterSelection = Selection.collapsed(
        Position(path: node.path, offset: node.delta!.length),
      );
    } else {
      t.afterSelection = s;
    }
    e.apply(t);
  }

  /// Boş aç kapanın içine ilk satırı açar, imleç oraya geçer.
  void _iceYaz() {
    if (node.children.isNotEmpty) return;
    final yol = [...node.path, 0];
    editorState
      ..selectionExtraInfo = null
      ..apply(
        editorState.transaction
          ..insertNode(yol, paragraphNode())
          ..afterSelection = Selection.collapsed(Position(path: yol)),
      );
    // İmleç yokken dokunulduysa klavye de gelsin.
    editorState.updateSelectionWithReason(
      Selection.collapsed(Position(path: yol)),
      reason: SelectionUpdateReason.uiEvent,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_kapali) return buildComponent(context);
    if (node.children.isNotEmpty) return buildComponentWithChildren(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [buildComponent(context), _bosSatir(context)],
    );
  }

  /// Açık ama içi boş listenin altında yazılacak yer.
  Widget _bosSatir(BuildContext context) {
    final yazi = editorState.editorStyle.textStyleConfiguration.text;
    return Dokun(
      etiket: AcKapa.bosYazisi,
      kucul: 1,
      onTap: _iceYaz,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AcKapa.girinti,
          top: 4,
          bottom: 6,
        ),
        child: Text(
          AcKapa.bosYazisi,
          // Notun yazısı telefonun yazı boyuyla değil kendi ayarıyla büyür.
          textScaler: TextScaler.noScaling,
          style: yazi.copyWith(height: 1.56, color: context.renk.silik),
        ),
      ),
    );
  }

  @override
  Widget buildComponent(
    BuildContext context, {
    bool withBackgroundColor = true,
  }) {
    final yon = calculateTextDirection(
      layoutDirection: Directionality.maybeOf(context),
    );
    final r = context.renk;
    final satir =
        (editorState.editorStyle.textStyleConfiguration.text.fontSize ?? 16) *
        1.56;
    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: editorState.selectionNotifier,
      remoteSelection: editorState.remoteSelections,
      blockColor: editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: Container(
        key: blockComponentKey,
        padding: padding,
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kendi başına durur: ekran okuyucu oku ve başlığı tek düğme sanmaz.
            Semantics(
              container: true,
              button: true,
              label: _kapali ? 'Aç@liste'.tr : 'Kapat@liste'.tr,
              onTap: _degistir,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _degistir,
                child: SizedBox(
                  width: AcKapa.girinti,
                  height: satir,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Okun kendisi satır başına yaslanır, simgenin boşluğu
                      // kenara taşar.
                      PositionedDirectional(
                        start: -6,
                        top: (satir - 24) / 2,
                        child: AnimatedRotation(
                          turns: _kapali ? 0 : ceyrekDonus(context),
                          duration: const Duration(milliseconds: 150),
                          child: ListenableBuilder(
                            listenable: Listenable.merge(node.children),
                            builder: (_, _) => Simge(
                              S.ucgen,
                              renk: AcKapa.bosMu(node) ? r.silik : r.yazi,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Flexible(
              child: AppFlowyRichText(
                key: forwardKey,
                delegate: this,
                node: node,
                editorState: editorState,
                textAlign: alignment?.toTextAlign ?? textAlign,
                placeholderText: placeholderText,
                textSpanDecorator: (s) =>
                    s.updateTextStyle(textStyleWithTextSpan(textSpan: s)),
                placeholderTextSpanDecorator: (s) => s.updateTextStyle(
                  placeholderTextStyleWithTextSpan(textSpan: s),
                ),
                textDirection: yon,
                cursorColor: editorState.editorStyle.cursorColor,
                selectionColor: editorState.editorStyle.selectionColor,
                cursorWidth: editorState.editorStyle.cursorWidth,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
