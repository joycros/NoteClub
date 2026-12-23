import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';

/// Aç kapa listesi: başlığa dokunulunca altındakiler gizlenir ya da görünür.
abstract final class AcKapa {
  static const tur = 'ac_kapa';
  static const kapali = 'kapali';

  static bool kapaliMi(Node n) => n.attributes[kapali] == true;
}

Node acKapaDugumu({Delta? yazi}) => Node(
  type: AcKapa.tur,
  attributes: {
    blockComponentDelta: (yazi ?? Delta()).toJson(),
    AcKapa.kapali: false,
  },
);

/// Açık başlıkta Enter içine, kapalıda altına yeni satır açar.
Future<bool> acKapadaYeniSatir(EditorState e) async {
  final s = e.selection;
  if (s == null || !s.isCollapsed) return false;
  final n = e.getNodeAtPath(s.start.path);
  final d = n?.delta;
  if (n == null || d == null || n.type != AcKapa.tur) return false;
  final yer = s.start.offset;
  final kapali = AcKapa.kapaliMi(n);
  final t = e.transaction;
  final kalan = d.slice(yer);
  if (yer < d.length) t.deleteText(n, yer, d.length - yer);
  final yol = kapali ? n.path.next : [...n.path, 0];
  t
    ..insertNode(
      yol,
      kapali ? acKapaDugumu(yazi: kalan) : paragraphNode(delta: kalan),
    )
    ..afterSelection = Selection.collapsed(Position(path: yol));
  await e.apply(t);
  return true;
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

  @override
  Widget build(BuildContext context) => _kapali || node.children.isEmpty
      ? buildComponent(context)
      : buildComponentWithChildren(context);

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
            Semantics(
              button: true,
              label: _kapali ? 'Aç' : 'Kapat',
              onTap: _degistir,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _degistir,
                child: SizedBox(
                  width: 30,
                  height: satir,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedRotation(
                      turns: _kapali ? 0 : .25,
                      duration: const Duration(milliseconds: 150),
                      child: Simge(S.ileriOk, boyut: 19, renk: r.ikincil),
                    ),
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
