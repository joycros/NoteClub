import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

typedef CizilenResim = ({Uint8List png, double en, double boy});

/// Bir parçayı ekranda göstermeden çizer ve PNG yapar.
Future<CizilenResim> widgetResmi(
  Widget w, {
  double oran = 3,
  double enCokEn = 1000,
}) async {
  final sinir = RenderRepaintBoundary();
  final gorunum = ui.PlatformDispatcher.instance.views.first;
  final kok = RenderView(
    view: gorunum,
    configuration: ViewConfiguration(
      logicalConstraints: BoxConstraints(maxWidth: enCokEn, maxHeight: 4000),
      physicalConstraints:
          BoxConstraints(maxWidth: enCokEn, maxHeight: 4000) * oran,
      devicePixelRatio: oran,
    ),
    child: RenderPositionedBox(
      alignment: Alignment.topLeft,
      widthFactor: 1,
      heightFactor: 1,
      child: sinir,
    ),
  );
  final hat = PipelineOwner()..rootNode = kok;
  kok.prepareInitialFrame();
  final sahip = BuildOwner(focusManager: FocusManager());
  final oge = RenderObjectToWidgetAdapter<RenderBox>(
    container: sinir,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(data: const MediaQueryData(), child: w),
    ),
  ).attachToRenderTree(sahip);
  sahip
    ..buildScope(oge)
    ..finalizeTree();
  hat
    ..flushLayout()
    ..flushCompositingBits()
    ..flushPaint();
  final r = await sinir.toImage(pixelRatio: oran);
  final b = await r.toByteData(format: ui.ImageByteFormat.png);
  final boyut = sinir.size;
  r.dispose();
  return (png: b!.buffer.asUint8List(), en: boyut.width, boy: boyut.height);
}
