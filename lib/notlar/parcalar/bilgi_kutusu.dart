import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../dil/dil.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';
import '../not_gorunumu.dart';
import 'tablo_menusu.dart';

/// Bilgi kutusu: renkli zeminde, simgesi olan yazı. Enter kutunun içinde
/// yeni satır açar, sondaki boş satırda Enter kutudan çıkar.
abstract final class BilgiKutusu {
  static const tur = 'bilgi_kutusu';
  static const renk = 'renk';
}

Node bilgiKutusuDugumu({Delta? yazi, VurguRenk? renk}) => Node(
  type: BilgiKutusu.tur,
  attributes: {
    blockComponentDelta: (yazi ?? Delta()).toJson(),
    if (renk != null) BilgiKutusu.renk: renkKodu(renk),
  },
);

/// Kutunun içinde satır açar ya da kutudan çıkar.
Future<bool> bilgiKutusundaYeniSatir(EditorState e) async {
  final s = e.selection;
  if (s == null || !s.isCollapsed) return false;
  final n = e.getNodeAtPath(s.start.path);
  final d = n?.delta;
  if (n == null || d == null || n.type != BilgiKutusu.tur) return false;
  final yer = s.start.offset;
  final yazi = d.toPlainText();
  if (yer == d.length && yazi.endsWith('\n')) {
    final yol = n.path.next;
    await e.apply(
      e.transaction
        ..deleteText(n, yer - 1, 1)
        ..insertNode(yol, paragraphNode())
        ..afterSelection = Selection.collapsed(Position(path: yol)),
    );
    return true;
  }
  await e.apply(
    e.transaction
      ..insertText(n, yer, '\n')
      ..afterSelection = Selection.collapsed(
        Position(path: n.path, offset: yer + 1),
      ),
  );
  return true;
}

class BilgiKutusuBuilder extends BlockComponentBuilder {
  BilgiKutusuBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext c) => BilgiKutusuParcasi(
    key: c.node.key,
    node: c.node,
    configuration: configuration,
  );

  @override
  BlockComponentValidate get validate =>
      (n) => n.delta != null;
}

class BilgiKutusuParcasi extends BlockComponentStatefulWidget {
  const BilgiKutusuParcasi({
    super.key,
    required super.node,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<BilgiKutusuParcasi> createState() => _BilgiKutusuState();
}

class _BilgiKutusuState extends State<BilgiKutusuParcasi>
    with
        SelectableMixin,
        DefaultSelectableMixin,
        BlockComponentConfigurable,
        BlockComponentBackgroundColorMixin,
        NestedBlockComponentStatefulWidgetMixin,
        BlockComponentTextDirectionMixin,
        BlockComponentAlignMixin {
  @override
  final forwardKey = GlobalKey(debugLabel: 'bilgi_kutusu_yazi');

  @override
  GlobalKey<State<StatefulWidget>> get containerKey => widget.node.key;

  @override
  GlobalKey<State<StatefulWidget>> blockComponentKey = GlobalKey(
    debugLabel: BilgiKutusu.tur,
  );

  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  void _renkSec(BuildContext dugme) {
    final b = dugme.findRenderObject()! as RenderBox;
    yanMenu<void>(
      context,
      kaynak: b.localToGlobal(Offset.zero) & b.size,
      genislik: 232,
      icerik: (c) => Padding(
        padding: const EdgeInsets.all(14),
        child: ZeminRenkleri(
          secili: renkBul(node.attributes[BilgiKutusu.renk]),
          onSec: (r) {
            Navigator.pop(c);
            editorState.apply(
              editorState.transaction
                ..updateNode(node, {
                  BilgiKutusu.renk: r == null ? null : renkKodu(r),
                })
                ..afterSelection = editorState.selection,
            );
          },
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
    final renk = renkBul(node.attributes[BilgiKutusu.renk]);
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
      child: Padding(
        key: blockComponentKey,
        padding: padding,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: renk == null
                ? r.panelKutu
                : renk.acikTon.withValues(alpha: r.koyu ? .17 : .28),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(
                builder: (c) => Dokun(
                  etiket: 'Kutunun rengi'.tr,
                  onTap: () => _renkSec(c),
                  child: SizedBox(
                    width: 34,
                    height: satir,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Simge(
                        S.bilgi,
                        boyut: 21,
                        renk: renk == null ? r.ikincil : r.ton(renk),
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
      ),
    );
  }
}
