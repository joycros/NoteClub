import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../dil/dil.dart';
import '../../cizim/cizim_onizleme.dart';
import '../../cizim/cizim_sayfasi.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';
import '../../veri/depo.dart';
import '../../veri/kimlik.dart';

/// Notun içindeki çizim. Notta yalnız kimliği durur, çizgiler ayrı yazılır.
abstract final class CizimParcasi {
  static const tur = 'cizim';
  static const cizim = 'cizim';

  static String kimlik(Node n) => n.attributes[cizim] as String? ?? '';
}

Node cizimDugumu([String? id]) => Node(
  type: CizimParcasi.tur,
  attributes: {CizimParcasi.cizim: id ?? yeniKimlik()},
);

Widget cizimYap(BuildContext context, Node n, EditorState e) {
  final r = context.renk;
  final id = CizimParcasi.kimlik(n);
  final sayfa = context.findAncestorWidgetOfExactType<NotKimligi>()?.id;
  void ac() {
    if (sayfa == null || !e.editable) return;
    e.selection = null;
    Navigator.of(context).push(CizimSayfasi.yol(sayfa, cizimId: id));
  }

  return Semantics(
    button: true,
    label: 'Çizim'.tr,
    onTap: ac,
    child: GestureDetector(
      onTap: ac,
      onLongPress: e.editable ? () => _menu(context, n, e, ac) : null,
      child: Container(
        clipBehavior: Clip.antiAlias,
        width: double.infinity,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: r.vurgu.withValues(alpha: .1)),
        ),
        decoration: BoxDecoration(
          color: r.panelKutu,
          borderRadius: BorderRadius.circular(16),
        ),
        child: CizimOnizleme(
          cizimId: id,
          yoksa: SizedBox(
            height: 110,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Simge(S.cizim, renk: r.silik, boyut: 30),
                const SizedBox(height: 6),
                Text(
                  'Boş çizim'.tr,
                  style: TextStyle(fontSize: 13, color: r.ikincil),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Parçaların hangi notun içinde olduğunu bilmesi için.
class NotKimligi extends StatelessWidget {
  const NotKimligi({super.key, required this.id, required this.child});
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

Future<void> _menu(
  BuildContext context,
  Node n,
  EditorState e,
  VoidCallback ac,
) async {
  e.selection = null;
  final is_ = await altPencere<String>(
    context,
    icerik: (context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MenuSatiri(
            simge: S.kalem,
            ad: 'Çizmeye devam et'.tr,
            onTap: () => Navigator.pop(context, 'ac'),
          ),
          MenuSatiri(
            simge: S.cop,
            ad: 'Çizimi kaldır'.tr,
            sil: true,
            onTap: () => Navigator.pop(context, 'sil'),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  if (is_ == 'ac') ac();
  if (is_ == 'sil') await e.apply(e.transaction..deleteNode(n));
}

/// Nota yeni çizim ekler ve hemen açar; boş kalırsa parça geri çıkar.
Future<void> cizimEkle(
  BuildContext context,
  String sayfaId,
  Future<Node?> Function(Node yeni) ekle,
  Future<void> Function(String cizimId) kaldir,
) async {
  final yol = Navigator.of(context), depo = context.depoOku;
  final n = cizimDugumu(), id = CizimParcasi.kimlik(n);
  await ekle(n);
  await yol.push(CizimSayfasi.yol(sayfaId, cizimId: id, yeni: true));
  final k = await depo.cizimOku(id);
  if (k == null || k.kagitlar.values.every((b) => b.length <= 1)) {
    await kaldir(id);
  }
}
