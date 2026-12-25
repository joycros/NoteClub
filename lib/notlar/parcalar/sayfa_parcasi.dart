import 'package:appflowy_editor/appflowy_editor.dart';
// ignore: implementation_imports
import 'package:appflowy_editor/src/flutter/scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Notun bütünü: başlık, parçalar ve altındaki boşluk.
///
/// Düzenleyicinin kendi sayfa parçası, başlığa ve alttaki boşluğa basılınca
/// imleci bir kare sonra siler. Boşluğa dokunmak imleci koyduğu için ikisi
/// çakışıyor, klavye açılır açılmaz kapanıyordu. Burada o silme yoktur;
/// yazının altındaki her yer (ekranın dibine kadar) [altaDokunuldu] der.
class SayfaParcasi extends BlockComponentBuilder {
  SayfaParcasi({required this.altaDokunuldu});

  final VoidCallback altaDokunuldu;

  @override
  BlockComponentWidget build(BlockComponentContext c) => _Sayfa(
    key: c.node.key,
    node: c.node,
    header: c.header,
    footer: c.footer,
    wrapper: c.wrapper,
    altaDokunuldu: altaDokunuldu,
  );
}

class _Sayfa extends BlockComponentStatelessWidget {
  const _Sayfa({
    super.key,
    required super.node,
    this.header,
    this.footer,
    this.wrapper,
    required this.altaDokunuldu,
  }) : super(configuration: const BlockComponentConfiguration());

  final Widget? header;
  final Widget? footer;
  final BlockComponentWrapper? wrapper;
  final VoidCallback altaDokunuldu;

  @override
  Widget build(BuildContext context) {
    final editor = context.read<EditorState>();
    final k = context.read<EditorScrollController>();
    final parcalar = node.children;
    final bas = header == null ? 0 : 1;
    final son = footer == null ? 0 : 1;
    return RawGestureDetector(
      gestures: {
        _AltTiklama: GestureRecognizerFactoryWithHandlers<_AltTiklama>(
          () => _AltTiklama(node),
          (g) => g.onTap = altaDokunuldu,
        ),
      },
      child: ScrollablePositionedList.builder(
        shrinkWrap: k.shrinkWrap,
        itemCount: parcalar.length + bas + son,
        itemBuilder: (context, i) {
          editor.updateAutoScroller(Scrollable.of(context));
          // Başlığın yanındaki boşluğa dokunmak yazıdaki imleci oynatmaz.
          if (i < bas) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () {},
              child: header,
            );
          }
          if (i - bas >= parcalar.length) return footer!;
          final n = parcalar[i - bas];
          var c = editor.renderer.build(context, n);
          if (wrapper != null) c = wrapper!(context, node: n, child: c);
          return Center(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: editor.editorStyle.maxWidth ?? double.infinity,
              ),
              padding: editor.editorStyle.padding,
              child: c,
            ),
          );
        },
        itemScrollController: k.itemScrollController,
        scrollOffsetController: k.scrollOffsetController,
        itemPositionsListener: k.itemPositionsListener,
        scrollOffsetListener: k.scrollOffsetListener,
      ),
    );
  }
}

/// Yalnız son parçanın altına basılan dokunuşları alır; diğerleri
/// düzenleyicinin kendi dokunuşudur.
class _AltTiklama extends TapGestureRecognizer {
  _AltTiklama(this.sayfa);

  final Node sayfa;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    final k = sayfa.children.lastOrNull?.renderBox;
    if (k == null || !k.attached || !k.hasSize) return false;
    return event.position.dy > k.localToGlobal(Offset(0, k.size.height)).dy &&
        super.isPointerAllowed(event);
  }
}
