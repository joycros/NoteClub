import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import 'parcalar.dart';
import 'renkler.dart';
import 'simgeler.dart';

/// Resmi tam ekranda, iki parmakla büyütülebilir gösterir.
Future<void> resmiGoster(BuildContext context, File dosya) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => _ResimEkrani(dosya),
        transitionsBuilder: (_, a, _, c) =>
            FadeTransition(opacity: a, child: c),
      ),
    );

class _ResimEkrani extends StatelessWidget {
  const _ResimEkrani(this.dosya);
  final File dosya;

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData.dark().copyWith(extensions: const [Renkler.koyuTema]),
    child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 8,
              child: Image.file(
                dosya,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    'Resim bulunamadı'.tr,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: 12,
            top: MediaQuery.paddingOf(context).top + 12,
            child: YuvarlakDugme(
              simge: S.geri,
              etiket: 'Geri'.tr,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Resmin ekranda görünen (döndürülmüş) boyutu.
Future<Size> resimBoyutu(File f) async {
  final kod = await ui.instantiateImageCodec(await f.readAsBytes());
  final kare = (await kod.getNextFrame()).image;
  final b = Size(kare.width.toDouble(), kare.height.toDouble());
  kare.dispose();
  kod.dispose();
  return b;
}
