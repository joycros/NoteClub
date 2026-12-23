import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

typedef KutuYapici =
    Widget Function(BuildContext context, Node node, EditorState editor);

/// Yazı içermeyen parça (resim, formül...) için ortak kabuk: seçilir,
/// silinir, geri alınır; içini [yap] çizer.
class KutuParcaBuilder extends BlockComponentBuilder {
  KutuParcaBuilder({super.configuration, required this.yap});

  final KutuYapici yap;

  @override
  BlockComponentWidget build(BlockComponentContext c) => KutuParca(
    key: c.node.key,
    node: c.node,
    configuration: configuration,
    yap: yap,
  );

  @override
  BlockComponentValidate get validate =>
      (n) => n.children.isEmpty;
}

class KutuParca extends BlockComponentStatefulWidget {
  const KutuParca({
    super.key,
    required super.node,
    super.configuration = const BlockComponentConfiguration(),
    required this.yap,
  });

  final KutuYapici yap;

  @override
  State<KutuParca> createState() => _KutuParcaState();
}

class _KutuParcaState extends State<KutuParca>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _kutu = GlobalKey();

  RenderBox? get _render => context.findRenderObject() as RenderBox?;

  @override
  Widget build(BuildContext context) {
    final e = context.read<EditorState>();
    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: e.selectionNotifier,
      remoteSelection: e.remoteSelections,
      blockColor: e.editorStyle.selectionColor,
      cursorColor: e.editorStyle.cursorColor,
      selectionColor: e.editorStyle.selectionColor,
      supportTypes: const [
        BlockSelectionType.block,
        BlockSelectionType.selection,
      ],
      child: Padding(
        key: _kutu,
        padding: padding,
        child: ListenableBuilder(
          listenable: node,
          builder: (context, _) => widget.yap(context, node, e),
        ),
      ),
    );
  }

  @override
  Position start() => Position(path: node.path);

  @override
  Position end() => Position(path: node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) =>
      getRectsInSelection(Selection.invalid()).firstOrNull ?? Rect.zero;

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) => getRectsInSelection(
    Selection.collapsed(position),
    shiftWithBaseOffset: shiftWithBaseOffset,
  ).firstOrNull;

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    final kutu = _kutu.currentContext?.findRenderObject();
    final ust = _render;
    if (ust == null || kutu is! RenderBox) return const [];
    return [
      (shiftWithBaseOffset
              ? kutu.localToGlobal(Offset.zero, ancestor: ust)
              : Offset.zero) &
          kutu.size,
    ];
  }

  @override
  Selection getSelectionInRange(Offset start, Offset end) =>
      Selection.single(path: node.path, startOffset: 0, endOffset: 1);

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) =>
      _render?.localToGlobal(offset) ?? offset;

  @override
  TextDirection textDirection() => TextDirection.ltr;
}
