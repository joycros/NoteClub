import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../dil/dil.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';
import '../not_gorunumu.dart';
import 'tablo_islemleri.dart';
import 'tablo_menusu.dart';

export 'tablo_islemleri.dart';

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
          n.children.length == sutunSayisi(n) * satirSayisi(n);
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
  static const _serbestEn = 170.0;

  late final EditorState _e = context.read<EditorState>();
  final _bag = LayerLink();
  final _tablo = GlobalKey();
  final _gorunen = GlobalKey();
  final _ust = OverlayPortalController();
  final _yatay = ScrollController();

  /// Tablo bu tabloda seçili: tek hücre ya da parmakla seçilen aralık.
  HucreAraligi? _aralik;
  Selection? _sonSecim;

  /// Tutamaçların çizildiği son ölçü; yazdıkça satırlar büyür.
  _Olcu? _olcu;
  bool _olcecek = false;

  /// Parmakla seçerken başlanan hücre.
  (int, int)? _basi;

  @override
  void initState() {
    super.initState();
    _sonSecim = _e.selection;
    _e.selectionNotifier.addListener(_secimDegisti);
    _e.hucreAraligi.addListener(_yenile);
    _yatay.addListener(_olc);
    _aralik = _hesapla();
  }

  @override
  void dispose() {
    _e.selectionNotifier.removeListener(_secimDegisti);
    _e.hucreAraligi.removeListener(_yenile);
    _yatay.dispose();
    super.dispose();
  }

  HucreAraligi? _hesapla() {
    final a = _e.gecerliAralik;
    if (a == null || a.tablo != node.id) return null;
    if (a.x1 >= sutunSayisi(node) || a.y1 >= satirSayisi(node)) return null;
    // Tablodan dışarı taşan yazı seçiminde hücre çerçevesi çıkmaz.
    final s = _e.selection;
    if (s != null &&
        !identical(hucresi(_e.getNodeAtPath(s.end.path))?.parent, node)) {
      return null;
    }
    return a;
  }

  void _secimDegisti() {
    if (!mounted) return;
    final s = _e.selection;
    if (s != _sonSecim) {
      _sonSecim = s;
      if (_e.hucreAraligi.value?.tablo == node.id) _e.hucreAraligi.value = null;
    }
    _yenile();
  }

  void _yenile() {
    if (!mounted) return;
    final a = _hesapla();
    if (a != _aralik) {
      // Seçim, çizim sürerken de değişebilir.
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _yenile());
        return;
      }
      setState(() => _aralik = a);
    }
    _olc();
  }

  RenderTable? get _cizim =>
      _tablo.currentContext?.findRenderObject() as RenderTable?;

  /// Satırların yeri ancak çizimden sonra bellidir.
  void _olc() {
    if (_olcecek) return;
    _olcecek = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _olcecek = false;
      if (!mounted) return;
      final t = _cizim;
      final g = _gorunen.currentContext?.findRenderObject() as RenderBox?;
      final a = _aralik;
      if (a == null || t == null || g == null || !t.hasSize || !g.hasSize) {
        if (_ust.isShowing) _ust.hide();
        return;
      }
      final kose = t.localToGlobal(Offset.zero, ancestor: g);
      final alan = _aralikYeri(t, a);
      if (alan == null) return;
      final yeni = _Olcu(alan.shift(kose), g.size);
      if (!_ust.isShowing) _ust.show();
      if (yeni != _olcu) setState(() => _olcu = yeni);
    });
  }

  Rect? _aralikYeri(RenderTable t, HucreAraligi a) {
    if (a.y1 >= t.rows || a.x1 >= t.columns) return null;
    final en = t.size.width / t.columns;
    final sagdan = t.textDirection == TextDirection.rtl;
    final ilk = sagdan ? t.columns - 1 - a.x1 : a.x0;
    return Rect.fromLTRB(
      ilk * en,
      t.getRowBox(a.y0).top,
      (ilk + a.x1 - a.x0 + 1) * en,
      t.getRowBox(a.y1).bottom,
    );
  }

  /// Ekrandaki noktanın altındaki hücre; dışarı taşarsa kenardaki hücre.
  (int, int) _hucreYeri(Offset genel) {
    final t = _cizim!;
    final p = t.globalToLocal(genel);
    var x = (p.dx / (t.size.width / t.columns)).floor().clamp(0, t.columns - 1);
    if (t.textDirection == TextDirection.rtl) x = t.columns - 1 - x;
    var y = 0;
    while (y < t.rows - 1 && p.dy > t.getRowBox(y).bottom) {
      y++;
    }
    return (x, y);
  }

  void _surukle(Offset genel) {
    final b = _basi;
    if (b == null || _cizim == null) return;
    final (x, y) = _hucreYeri(genel);
    final a = HucreAraligi.kose(node.id, b.$1, b.$2, x, y);
    if (a == _aralik) return;
    HapticFeedback.selectionClick();
    _e.hucreAraligi.value = a.tek ? null : a;
  }

  Rect _yer(BuildContext context) {
    final b = context.findRenderObject()! as RenderBox;
    return b.localToGlobal(Offset.zero) & b.size;
  }

  Future<void> _bolum(BuildContext dugme, TableDirection yon) async {
    final a = _aralik;
    if (a == null) return;
    final onceki = _e.hucreAraligi.value;
    // Bütün sütun ya da satır seçilir; menüdeki iş ona yapılır.
    final tam = yon == TableDirection.col
        ? HucreAraligi(node.id, a.x0, 0, a.x1, satirSayisi(node) - 1)
        : HucreAraligi(node.id, 0, a.y0, sutunSayisi(node) - 1, a.y1);
    _e.hucreAraligi.value = tam;
    await bolumMenusu(
      context,
      editor: _e,
      tablo: node,
      yon: yon,
      aralik: tam,
      kaynak: _yer(dugme),
    );
    if (!_e.isDisposed && _e.hucreAraligi.value == tam) {
      _e.hucreAraligi.value = onceki;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sutun = sutunSayisi(node);
    final satir = satirSayisi(node);
    final r = context.renk;
    if (_aralik != null) _olc();
    return BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: _e.selectionNotifier,
      remoteSelection: _e.remoteSelections,
      blockColor: _e.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: Padding(
        padding: padding,
        child: LayoutBuilder(
          builder: (context, k) {
            final sigan = k.maxWidth / sutun;
            final en = switch (node.attributes[Tablo.genislik]) {
              Tablo.sayfa => sigan,
              Tablo.serbest => _serbestEn,
              _ => (sigan - 1).clamp(_enAz, 420.0),
            };
            final sigiyor = en * sutun <= k.maxWidth + 1;
            final kenar = BorderSide(color: widget.cizgi);
            return CompositedTransformTarget(
              link: _bag,
              child: OverlayPortal(
                controller: _ust,
                overlayChildBuilder: (_) => _ustundekiler(r, sigiyor),
                child: SizedBox(
                  key: _gorunen,
                  width: k.maxWidth,
                  child: SingleChildScrollView(
                    controller: _yatay,
                    scrollDirection: Axis.horizontal,
                    child: CustomPaint(
                      painter: _Zeminler(
                        tablo: () => _cizim,
                        node: node,
                        renkler: r,
                        imza: _zeminImzasi(),
                      ),
                      foregroundPainter: _aralik == null
                          ? null
                          : _Cerceve(
                              yer: () {
                                final t = _cizim, a = _aralik;
                                return t == null || a == null
                                    ? null
                                    : _aralikYeri(t, a);
                              },
                              aralik: _aralik!,
                              renk: r.ton(VurguRenk.mavi),
                            ),
                      child: _SakinTablo(
                        key: _tablo,
                        defaultColumnWidth: FixedColumnWidth(en),
                        border: TableBorder(
                          top: kenar,
                          bottom: kenar,
                          left: kenar,
                          right: kenar,
                          horizontalInside: kenar,
                          verticalInside: kenar,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        children: [
                          for (var i = 0; i < satir; i++)
                            TableRow(
                              children: [
                                for (var s = 0; s < sutun; s++)
                                  _yap(context, tabloHucresi(node, s, i)),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Renkler değişince zemin yeniden boyansın diye kısa özet.
  String _zeminImzasi() =>
      '${node.attributes[Tablo.baslikSatiri]}'
      '${node.attributes[Tablo.baslikSutunu]}'
      '${[for (final h in node.children) h.attributes[Tablo.zemin]]}';

  Widget _yap(BuildContext context, Node? h) =>
      h == null ? const SizedBox(height: 40) : _e.renderer.build(context, h);

  /// Tutamaçlar, seçme noktası ve köşedeki hap; editörün üst katmanındadır,
  /// tablonun dışına taşan yerlerine de dokunulur.
  Widget _ustundekiler(Renkler r, bool sigiyor) {
    final o = _olcu;
    if (o == null || _aralik == null) return const SizedBox.shrink();
    final a = o.aralik, en = o.gorunen.width;
    Widget koy(double x, double y, Widget w) => Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _bag,
        showWhenUnlinked: false,
        offset: Offset(x, y),
        child: w,
      ),
    );
    final orta = a.center.dx;
    final sagda = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      children: [
        if (orta > 0 && orta < en)
          koy(
            orta - 24,
            a.top - (a.top < 1 ? 20 : 20 + a.top),
            _Tutamac(
              etiket: 'Sütun menüsü'.tr,
              yatay: true,
              onTap: (c) => _bolum(c, TableDirection.col),
            ),
          ),
        koy(
          sagda ? en - 20 : -20,
          a.center.dy - 24,
          _Tutamac(
            etiket: 'Satır menüsü'.tr,
            yatay: false,
            onTap: (c) => _bolum(c, TableDirection.row),
          ),
        ),
        if (a.right > 0 && a.right < en + 2)
          koy(
            a.right - 18,
            a.bottom - 18,
            _SecmeNoktasi(
              renk: r.ton(VurguRenk.mavi),
              basla: () {
                final s = _aralik!;
                final h = _e.secilenHucre;
                _basi = h != null && identical(h.parent, node)
                    ? (hucreSutunu(h), hucreSatiri(h))
                    : (s.x0, s.y0);
              },
              surukle: _surukle,
              bitir: () => _basi = null,
            ),
          ),
        koy(
          sagda ? 0 : en - 88,
          -50,
          _TabloHapi(
            sigiyor: sigiyor,
            genislet: () => _e.tabloOzelligi(
              node,
              Tablo.genislik,
              sigiyor ? Tablo.serbest : Tablo.sayfa,
            ),
            menu: (c) =>
                tabloMenusu(context, editor: _e, tablo: node, kaynak: _yer(c)),
          ),
        ),
      ],
    );
  }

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

/// Seçili aralığın ve görünen alanın ölçüsü; köşe görünen alanın köşesidir.
@immutable
class _Olcu {
  const _Olcu(this.aralik, this.gorunen);
  final Rect aralik;
  final Size gorunen;

  @override
  bool operator ==(Object other) =>
      other is _Olcu && other.aralik == aralik && other.gorunen == gorunen;

  @override
  int get hashCode => Object.hash(aralik, gorunen);
}

/// Başlık gölgesi ve hücre renkleri, yazıların altında.
class _Zeminler extends CustomPainter {
  _Zeminler({
    required this.tablo,
    required this.node,
    required this.renkler,
    required this.imza,
  });

  final RenderTable? Function() tablo;
  final Node node;
  final Renkler renkler;
  final String imza;

  @override
  void paint(Canvas k, Size s) {
    final t = tablo();
    if (t == null) return;
    final en = s.width / t.columns;
    k
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(3)),
      );
    for (final h in node.children) {
      final y = hucreSatiri(h);
      if (y >= t.rows) continue;
      final x = t.textDirection == TextDirection.rtl
          ? t.columns - 1 - hucreSutunu(h)
          : hucreSutunu(h);
      final satir = t.getRowBox(y);
      final yer = Rect.fromLTWH(x * en, satir.top, en, satir.height);
      if (baslikHucresi(h)) {
        k.drawRect(yer, Paint()..color = renkler.panelKutu);
      }
      final z = renkBul(h.attributes[Tablo.zemin]);
      if (z != null) {
        k.drawRect(
          yer,
          Paint()
            ..color = z.acikTon.withValues(alpha: renkler.koyu ? .26 : .38),
        );
      }
    }
    k.restore();
  }

  @override
  bool shouldRepaint(_Zeminler e) =>
      e.imza != imza || e.renkler != renkler || e.node != node;
}

/// Seçili hücrenin mavi çerçevesi; birden çok hücrede içi de hafif boyanır.
class _Cerceve extends CustomPainter {
  _Cerceve({required this.yer, required this.aralik, required this.renk});
  final Rect? Function() yer;
  final HucreAraligi aralik;
  final Color renk;

  @override
  void paint(Canvas k, Size s) {
    final y = yer()?.intersect(Offset.zero & s);
    if (y == null) return;
    if (!aralik.tek) {
      k.drawRect(y, Paint()..color = renk.withValues(alpha: .14));
    }
    k.drawRect(
      y.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = renk,
    );
  }

  @override
  bool shouldRepaint(_Cerceve e) => e.aralik != aralik || e.renk != renk;
}

/// Sütunun üstündeki, satırın yanındaki altı noktalı tutamaç.
class _Tutamac extends StatelessWidget {
  const _Tutamac({
    required this.etiket,
    required this.yatay,
    required this.onTap,
  });
  final String etiket;
  final bool yatay;
  final void Function(BuildContext) onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Builder(
      builder: (c) => Dokun(
        etiket: etiket,
        onTap: () => onTap(c),
        child: SizedBox(
          width: yatay ? 48 : 40,
          height: yatay ? 40 : 48,
          child: Center(
            child: Container(
              width: yatay ? 28 : 15,
              height: yatay ? 15 : 28,
              decoration: BoxDecoration(
                color: r.panelSecili,
                borderRadius: BorderRadius.circular(5),
              ),
              child: CustomPaint(painter: _Noktalar(r.yazi, yatay)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Noktalar extends CustomPainter {
  _Noktalar(this.renk, this.yatay);
  final Color renk;
  final bool yatay;

  @override
  void paint(Canvas k, Size s) {
    final p = Paint()..color = renk.withValues(alpha: .9);
    for (final a in const [-1, 0, 1]) {
      for (final b in const [-.5, .5]) {
        k.drawCircle(
          s.center(yatay ? Offset(a * 6.4, b * 6) : Offset(b * 6, a * 6.4)),
          1.25,
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Noktalar e) => e.renk != renk || e.yatay != yatay;
}

/// Çerçevenin köşesindeki nokta; sürükleyince birden çok hücre seçilir.
class _SecmeNoktasi extends StatelessWidget {
  const _SecmeNoktasi({
    required this.renk,
    required this.basla,
    required this.surukle,
    required this.bitir,
  });
  final Color renk;
  final VoidCallback basla;
  final ValueChanged<Offset> surukle;
  final VoidCallback bitir;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Hücre seçme noktası'.tr,
    child: RawGestureDetector(
      // Parmak değer değmez sürükleme bizimdir, sayfa kaymaz.
      gestures: {
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => basla(),
        onPointerMove: (d) => surukle(d.position),
        onPointerUp: (_) => bitir(),
        onPointerCancel: (_) => bitir(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(shape: BoxShape.circle, color: renk),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tablonun sağ üst köşesi: sayfaya sığdır ve tablo menüsü.
class _TabloHapi extends StatelessWidget {
  const _TabloHapi({
    required this.sigiyor,
    required this.genislet,
    required this.menu,
  });
  final bool sigiyor;
  final VoidCallback genislet;
  final void Function(BuildContext) menu;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget dugme(SimgeVeri s, String ad, void Function(BuildContext) f) =>
        Builder(
          builder: (c) => Dokun(
            etiket: ad,
            onTap: () => f(c),
            child: SizedBox(
              width: 43,
              height: 34,
              child: Center(child: Simge(s, boyut: 20, renk: r.yazi)),
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: r.dugme,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: r.camKenar),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dugme(
            S.enineOk,
            sigiyor ? 'Sütunları genişlet'.tr : 'Sayfaya sığdır'.tr,
            (_) => genislet(),
          ),
          dugme(S.ucNokta, 'Tablo menüsü'.tr, menu),
        ],
      ),
    );
  }
}

/// Flutter'ın tablosu imleç her yanıp söndüğünde ekran okuyucuya bütün
/// tabloyu yeniden bildirir. Burada hücreler sıradan yazılar gibi okunur,
/// boşuna bildirim gitmez.
class _SakinTablo extends Table {
  _SakinTablo({
    super.key,
    super.defaultColumnWidth,
    super.border,
    super.children,
  });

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
      onTapUp: (d) {
        final p = node.children.firstOrNull;
        final yer = p?.selectable?.getPositionInOffset(d.globalPosition);
        if (yer == null) return e.hucreyeGit(node, sona: true);
        e.hucreAraligi.value = null;
        e.updateSelectionWithReason(
          Selection.collapsed(yer),
          reason: SelectionUpdateReason.uiEvent,
        );
      },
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
