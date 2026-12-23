import 'package:appflowy_editor/appflowy_editor.dart';

import '../ortak/renkler.dart';
import 'not_gorunumu.dart';

/// Yazı şeridindeki düğmelerin yaptığı işler.
extension NotIslemleri on EditorState {
  Node? get secilenParca => selection == null
      ? null
      : getNodeAtPath(selection!.normalized.start.path);

  bool turMu(String tur) => secilenParca?.type == tur;

  /// Seçili satırları [tur] yapar; zaten öyleyse düz yazıya döndürür.
  Future<void> turDegistir(String tur, {Attributes ek = const {}}) async {
    final s = selection;
    final ilk = secilenParca;
    if (s == null || ilk == null || ilk.delta == null) return;
    final ayni =
        ilk.type == tur &&
        ek.entries.every((e) => ilk.attributes[e.key] == e.value);
    await formatNode(
      s,
      (n) => n.delta == null
          ? n
          : n.copyWith(
              type: ayni ? ParagraphBlockKeys.type : tur,
              attributes: {
                blockComponentDelta: n.delta!.toJson(),
                if (!ayni) ...ek,
              },
            ),
    );
  }

  Future<void> yapilacakYap() => turDegistir(
    TodoListBlockKeys.type,
    ek: {TodoListBlockKeys.checked: false},
  );

  Future<void> baslikYap(int duzey) =>
      turDegistir(HeadingBlockKeys.type, ek: {HeadingBlockKeys.level: duzey});

  /// Seçimin tamamında bu özellik var mı (imleçteyken sıradaki yazı için).
  bool ozellikAcik(String anahtar) {
    final s = selection;
    if (s == null) return false;
    if (toggledStyle.containsKey(anahtar)) {
      return toggledStyle[anahtar] == true;
    }
    if (s.isCollapsed) {
      final d = getNodeAtPath(s.start.path)?.delta;
      if (d == null || d.isEmpty) return false;
      return d.sliceAttributes(s.startIndex)?[anahtar] == true;
    }
    return getNodesInSelection(s).allSatisfyInSelection(
      s,
      (d) => d.whereType<TextInsert>().every(
        (t) => t.attributes?[anahtar] == true,
      ),
    );
  }

  Object? secimRengi(String anahtar) {
    final s = selection;
    if (s == null) return null;
    if (s.isCollapsed) return toggledStyle[anahtar];
    return getDeltaAttributeValueInSelection<String>(anahtar, s);
  }

  Future<void> renkVer(String anahtar, VurguRenk? renk) async {
    final s = selection;
    if (s == null) return;
    final kod = renk == null ? null : renkKodu(renk);
    if (s.isCollapsed) {
      updateToggledStyle(anahtar, kod);
      return;
    }
    await formatDelta(s, {anahtar: kod});
  }
}
