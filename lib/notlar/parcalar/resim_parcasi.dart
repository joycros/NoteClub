import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../dil/dil.dart';
import '../../ayarlar/ayar_parcalari.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';
import '../../ortak/resim_goster.dart';
import '../../ortak/simgeler.dart';
import '../../veri/depo.dart';

abstract final class ResimParcasi {
  static const tur = 'resim';
  static const dosya = 'dosya';
  static const en = 'en';
  static const boy = 'boy';

  /// Sayfa eninin ne kadarını kaplar (0-1).
  static const oran = 'oran';
}

Node resimDugumu(String dosya, {required int en, required int boy}) => Node(
  type: ResimParcasi.tur,
  attributes: {
    ResimParcasi.dosya: dosya,
    ResimParcasi.en: en,
    ResimParcasi.boy: boy,
    ResimParcasi.oran: 1.0,
  },
);

double _d(Node n, String ad, double yoksa) =>
    (n.attributes[ad] as num?)?.toDouble() ?? yoksa;

Widget resimYap(BuildContext context, Node n, EditorState e) {
  final r = context.renk;
  final ad = n.attributes[ResimParcasi.dosya] as String? ?? '';
  final en = _d(n, ResimParcasi.en, 4), boy = _d(n, ResimParcasi.boy, 3);
  final oran = _d(n, ResimParcasi.oran, 1).clamp(.2, 1.0);
  final f = context.depoOku.dosyalar.dosya(ad);
  final px = MediaQuery.devicePixelRatioOf(context);
  return LayoutBuilder(
    builder: (context, k) {
      final g = k.maxWidth * oran;
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          button: true,
          image: true,
          label: 'Resim'.tr,
          onTap: () => _resimMenusu(context, n, e),
          child: GestureDetector(
            onTap: () => _resimMenusu(context, n, e),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: g,
                child: AspectRatio(
                  aspectRatio: (en / boy).clamp(.1, 10),
                  child: Image.file(
                    f,
                    fit: BoxFit.cover,
                    cacheWidth: (g * px).round().clamp(1, 4096),
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: r.panelKutu,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Simge(S.resim, renk: r.silik, boyut: 30),
                            const SizedBox(height: 6),
                            Text(
                              'Resim bulunamadı'.tr,
                              style: TextStyle(fontSize: 13, color: r.ikincil),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _resimMenusu(BuildContext context, Node n, EditorState e) async {
  final f = context.depoOku.dosyalar.dosya(
    n.attributes[ResimParcasi.dosya] as String? ?? '',
  );
  if (!e.editable) {
    await resmiGoster(context, f);
    return;
  }
  e.selection = null;
  final is_ = await altPencere<String>(
    context,
    icerik: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: ListenableBuilder(
              listenable: n,
              builder: (context, _) => SecimHapi<double>(
                secenekler: {.4: 'Küçük'.tr, .7: 'Orta'.tr, 1: 'Tam en'.tr},
                secili: _d(n, ResimParcasi.oran, 1),
                onSec: (o) => e.apply(
                  e.transaction..updateNode(n, {ResimParcasi.oran: o}),
                ),
              ),
            ),
          ),
          MenuSatiri(
            simge: S.ara,
            ad: 'Büyük göster'.tr,
            onTap: () => Navigator.pop(context, 'goster'),
          ),
          MenuSatiri(
            simge: S.cop,
            ad: 'Resmi kaldır'.tr,
            sil: true,
            onTap: () => Navigator.pop(context, 'sil'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  if (is_ == 'goster') await resmiGoster(context, f);
  if (is_ == 'sil') await e.apply(e.transaction..deleteNode(n));
}
