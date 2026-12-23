import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

/// Kayıt biçimi AppFlowy'nin tablosuyla aynıdır; yalnız görünüşü ve parmakla
/// kullanımı bize aittir.
Node tabloDugumu({int satir = 3, int sutun = 2}) => TableNode.fromList([
  for (var s = 0; s < sutun; s++) [for (var i = 0; i < satir; i++) ''],
]).node;

Node bosHucre() => tableCellNode('', 0, 0);

/// Bir düğümün içinde durduğu tablo hücresi.
Node? hucresi(Node? n) {
  for (var x = n; x != null; x = x.parent) {
    if (x.type == TableCellBlockKeys.type) return x;
  }
  return null;
}

int _sayi(Node n, String ad) => (n.attributes[ad] as num?)?.toInt() ?? 0;

Node? _hucre(Node tablo, int sutun, int satir) => tablo.children
    .where(
      (h) =>
          _sayi(h, TableCellBlockKeys.colPosition) == sutun &&
          _sayi(h, TableCellBlockKeys.rowPosition) == satir,
    )
    .firstOrNull;

/// Tablonun içindeyken şeritte çıkan işler.
extension TabloIslemleri on EditorState {
  Node? get secilenHucre =>
      selection == null ? null : hucresi(getNodeAtPath(selection!.start.path));

  void _hucreyeGit(Node? h, {bool sona = false}) {
    final p = h?.children.firstOrNull;
    if (p == null) return;
    updateSelectionWithReason(
      Selection.collapsed(
        Position(path: p.path, offset: sona ? p.delta?.length ?? 0 : 0),
      ),
      reason: SelectionUpdateReason.uiEvent,
    );
  }

  /// Sağdaki hücreye, satır bitince alttakine geçer; son hücreden sonra
  /// tablonun altına iner.
  void sonrakiHucre() {
    final h = secilenHucre, tablo = h?.parent;
    if (h == null || tablo == null) return;
    var su = _sayi(h, TableCellBlockKeys.colPosition) + 1;
    var sa = _sayi(h, TableCellBlockKeys.rowPosition);
    if (su >= _sayi(tablo, TableBlockKeys.colsLen)) {
      su = 0;
      sa++;
    }
    if (sa < _sayi(tablo, TableBlockKeys.rowsLen)) {
      _hucreyeGit(_hucre(tablo, su, sa), sona: true);
      return;
    }
    final alt = tablo.next;
    if (alt?.delta != null) {
      updateSelectionWithReason(
        Selection.collapsed(Position(path: alt!.path)),
        reason: SelectionUpdateReason.uiEvent,
      );
      return;
    }
    final t = transaction
      ..insertNode(tablo.path.next, paragraphNode())
      ..afterSelection = Selection.collapsed(Position(path: tablo.path.next));
    apply(t);
  }

  /// Tabloyu değişmiş haliyle tek işlemde yeniler; böylece "Geri al" bir
  /// basışta geri alır ve ara durumlar ekrana yansımaz.
  void _tabloDegis(
    void Function(List<List<Node>> sutunlar) f, {
    required int sutun,
    required int satir,
  }) {
    final tablo = secilenHucre?.parent;
    if (tablo == null) return;
    final su = _sayi(tablo, TableBlockKeys.colsLen);
    final sa = _sayi(tablo, TableBlockKeys.rowsLen);
    final sutunlar = [
      for (var x = 0; x < su; x++)
        [
          for (var y = 0; y < sa; y++)
            _hucre(tablo, x, y)?.deepCopy() ?? bosHucre(),
        ],
    ];
    f(sutunlar);
    if (sutunlar.isEmpty || sutunlar.first.isEmpty) return tabloyuKaldir();
    final yeni = Node(
      type: TableBlockKeys.type,
      attributes: {
        ...tablo.attributes,
        TableBlockKeys.colsLen: sutunlar.length,
        TableBlockKeys.rowsLen: sutunlar.first.length,
      },
      children: [
        for (final (x, l) in sutunlar.indexed)
          for (final (y, h) in l.indexed)
            h..updateAttributes({
              TableCellBlockKeys.colPosition: x,
              TableCellBlockKeys.rowPosition: y,
            }),
      ],
    );
    final x = sutun.clamp(0, sutunlar.length - 1);
    final y = satir.clamp(0, sutunlar.first.length - 1);
    final h = sutunlar[x][y];
    final yol = tablo.path;
    apply(
      transaction
        ..insertNode(yol, yeni)
        ..deleteNode(tablo)
        ..afterSelection = Selection.collapsed(
          Position(
            path: [...yol, x * sutunlar.first.length + y, 0],
            offset: h.children.first.delta?.length ?? 0,
          ),
        ),
    );
  }

  /// İmlecin olduğu satırın altına ya da sütunun sağına boş ekler.
  void tabloEkle(TableDirection yon) {
    final h = secilenHucre;
    if (h == null) return;
    final su = _sayi(h, TableCellBlockKeys.colPosition);
    final sa = _sayi(h, TableCellBlockKeys.rowPosition);
    yon == TableDirection.col
        ? _tabloDegis(
            (l) => l.insert(
              su + 1,
              List.generate(l.first.length, (_) => bosHucre()),
            ),
            sutun: su + 1,
            satir: sa,
          )
        : _tabloDegis(
            (l) {
              for (final s in l) {
                s.insert(sa + 1, bosHucre());
              }
            },
            sutun: su,
            satir: sa + 1,
          );
  }

  /// Son satır ya da sütun silinince tablo da kalkar.
  void tabloSil(TableDirection yon) {
    final h = secilenHucre;
    if (h == null) return;
    final su = _sayi(h, TableCellBlockKeys.colPosition);
    final sa = _sayi(h, TableCellBlockKeys.rowPosition);
    _tabloDegis(
      (l) {
        if (yon == TableDirection.col) {
          l.removeAt(su);
        } else {
          for (final s in l) {
            s.removeAt(sa);
          }
        }
      },
      sutun: su,
      satir: sa,
    );
  }

  void tabloyuKaldir() {
    final tablo = secilenHucre?.parent;
    if (tablo == null) return;
    final yol = tablo.path;
    final t = transaction
      ..insertNode(yol, paragraphNode())
      ..deleteNode(tablo)
      ..afterSelection = Selection.collapsed(Position(path: yol));
    apply(t);
  }
}

class TabloBuilder extends BlockComponentBuilder {
  TabloBuilder({super.configuration, required this.cizgi});

  final Color cizgi;

  @override
  BlockComponentWidget build(BlockComponentContext c) => TabloParcasi(
    key: c.node.key,
    node: c.node,
    configuration: configuration,
    cizgi: cizgi,
  );

  @override
  BlockComponentValidate get validate =>
      (n) =>
          n.children.isNotEmpty &&
          n.children.length ==
              _sayi(n, TableBlockKeys.colsLen) *
                  _sayi(n, TableBlockKeys.rowsLen);
}

class TabloParcasi extends BlockComponentStatefulWidget {
  const TabloParcasi({
    super.key,
    required super.node,
    super.configuration = const BlockComponentConfiguration(),
    required this.cizgi,
  });

  final Color cizgi;

  @override
  State<TabloParcasi> createState() => _TabloParcasiState();
}

class _TabloParcasiState extends State<TabloParcasi>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  static const _enAz = 112.0;

  @override
  Widget build(BuildContext context) {
    final e = context.read<EditorState>();
    final sutun = _sayi(node, TableBlockKeys.colsLen);
    final satir = _sayi(node, TableBlockKeys.rowsLen);
    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: e.selectionNotifier,
      remoteSelection: e.remoteSelections,
      blockColor: e.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: Padding(
        padding: padding,
        child: LayoutBuilder(
          builder: (context, k) {
            final en = (k.maxWidth / sutun - 1).clamp(_enAz, 420.0);
            final kenar = BorderSide(color: widget.cizgi);
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _SakinTablo(
                defaultColumnWidth: FixedColumnWidth(en),
                border: TableBorder(
                  top: kenar,
                  bottom: kenar,
                  left: kenar,
                  right: kenar,
                  horizontalInside: kenar,
                  verticalInside: kenar,
                  borderRadius: BorderRadius.circular(10),
                ),
                children: [
                  for (var i = 0; i < satir; i++)
                    TableRow(
                      children: [
                        for (var s = 0; s < sutun; s++)
                          _yap(context, e, _hucre(node, s, i)),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _yap(BuildContext context, EditorState e, Node? h) =>
      h == null ? const SizedBox(height: 40) : e.renderer.build(context, h);

  RenderBox get _render => context.findRenderObject()! as RenderBox;

  @override
  Position start() => Position(path: node.path);

  @override
  Position end() => Position(path: node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) => [Offset.zero & _render.size];

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) =>
      Offset.zero & _render.size;

  @override
  Selection getSelectionInRange(Offset start, Offset end) =>
      Selection.single(path: node.path, startOffset: 0, endOffset: 1);

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) =>
      _render.localToGlobal(offset);

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) => Offset.zero & _render.size;

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;
}

/// Flutter'ın tablosu imleç her yanıp söndüğünde ekran okuyucuya bütün
/// tabloyu yeniden bildirir. Burada hücreler sıradan yazılar gibi okunur,
/// boşuna bildirim gitmez.
class _SakinTablo extends Table {
  _SakinTablo({super.defaultColumnWidth, super.border, super.children});

  @override
  RenderTable createRenderObject(BuildContext context) => _SakinTabloCizimi(
    columns: children.firstOrNull?.children.length ?? 0,
    rows: children.length,
    defaultColumnWidth: defaultColumnWidth,
    textDirection: Directionality.of(context),
    border: border,
    configuration: createLocalImageConfiguration(context),
  );
}

class _SakinTabloCizimi extends RenderTable {
  _SakinTabloCizimi({
    super.columns,
    super.rows,
    super.defaultColumnWidth,
    required super.textDirection,
    super.border,
    super.configuration,
  });

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..role = SemanticsRole.none
      ..explicitChildNodes = false;
  }

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) => node.updateWith(
    config: config,
    childrenInInversePaintOrder: children.toList(),
  );
}

class HucreBuilder extends BlockComponentBuilder {
  HucreBuilder();

  @override
  BlockComponentWidget build(BlockComponentContext c) =>
      HucreParcasi(key: c.node.key, node: c.node);

  @override
  BlockComponentValidate get validate =>
      (n) => n.children.isNotEmpty;
}

class HucreParcasi extends BlockComponentStatelessWidget {
  const HucreParcasi({
    super.key,
    required super.node,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  Widget build(BuildContext context) {
    final e = context.read<EditorState>();
    return GestureDetector(
      // Hücrenin boş yerine dokununca da yazıya başlanır.
      behavior: HitTestBehavior.translucent,
      onTap: () => e._hucreyeGit(node, sona: true),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 42),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final c in node.children) e.renderer.build(context, c),
            ],
          ),
        ),
      ),
    );
  }
}
