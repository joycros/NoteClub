import 'package:appflowy_editor/appflowy_editor.dart';

import '../ortak/renkler.dart';
import 'not_gorunumu.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
import 'parcalar/tablo_parcasi.dart';

/// Panel açıkken biçim değişince klavye kendiliğinden açılmasın diye
/// editörün [EditorState.selectionExtraInfo] alanına yazılır.
const klavyeAcma = {selectionExtraInfoDoNotAttachTextService: true};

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
      selectionExtraInfo: selectionExtraInfo,
    );
  }

  /// "+" menüsündeki gibi: satır zaten o türdeyse olduğu gibi kalır. Tablo
  /// hücresinde ya da yazı olmayan parçada altına yeni satır açılır.
  Future<void> turEkle(String tur, {Attributes ek = const {}}) async {
    final p = secilenParca;
    if (p == null) return;
    if (p.delta == null || hucresi(p) != null) {
      final n = Node(
        type: tur,
        attributes: {blockComponentDelta: Delta().toJson(), ...ek},
      );
      final ust = hucresi(p)?.parent ?? p;
      final yol = ust.path.next;
      await apply(
        transaction
          ..insertNode(yol, n)
          ..afterSelection = Selection.collapsed(Position(path: yol)),
      );
      return;
    }
    final ayni =
        p.type == tur &&
        ek.entries.every((x) => p.attributes[x.key] == x.value);
    if (!ayni) await turDegistir(tur, ek: ek);
  }

  /// Yeni aç kapa kapalı gelir; altında satırlar olan satırdan yapılırsa
  /// onlar gözden kaybolmasın diye açık kalır.
  Future<void> acKapaEkle() async {
    final p = secilenParca;
    if (p == null || p.type == AcKapa.tur) return;
    final yazili = p.delta != null && hucresi(p) == null;
    await turEkle(
      AcKapa.tur,
      ek: {AcKapa.kapali: !yazili || p.children.isEmpty},
    );
  }

  Future<void> baslikEkle(int duzey) =>
      turEkle(HeadingBlockKeys.type, ek: {HeadingBlockKeys.level: duzey});

  Future<void> duzYaziYap() async {
    final p = secilenParca;
    if (p == null || p.type == ParagraphBlockKeys.type) return;
    // Aynı türü yeniden istemek düz yazıya döndürür.
    await turDegistir(p.type);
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

  /// Yazı olmayan bir parçayı ya da tabloyu [yer]e (boşsa imlece) ekler.
  /// Boş satırdaysa onun yerine, doluysa altına gelir; altında yazılacak bir
  /// satır hep bulunur.
  Future<void> parcaEkle(Node n, {Selection? yer}) =>
      parcalariEkle([n], yer: yer);

  Future<void> parcalariEkle(List<Node> l, {Selection? yer}) async {
    if (l.isEmpty) return;
    final s = yer ?? selection;
    var simdiki = s == null ? null : getNodeAtPath(s.end.path);
    // Tablo hücresinin içine parça konmaz, tablonun altına gelir.
    final tablo = hucresi(simdiki)?.parent;
    if (tablo != null) simdiki = tablo;
    final sonda = document.root.children.length;
    final t = transaction;
    final bos =
        simdiki != null &&
        simdiki.type == ParagraphBlockKeys.type &&
        (simdiki.delta?.isEmpty ?? false) &&
        simdiki.children.isEmpty;
    final yol = simdiki == null
        ? [sonda]
        : bos
        ? simdiki.path
        : simdiki.path.next;
    final sonrasi = simdiki?.next;
    final yaziVar = sonrasi?.delta != null;
    t.insertNodes(yol, [...l, if (!yaziVar) paragraphNode()]);
    if (bos) t.deleteNode(simdiki);
    final tabloMu = l.length == 1 && l.first.type == TableBlockKeys.type;
    final son = [...yol]..last += l.length;
    t.afterSelection = Selection.collapsed(
      Position(path: tabloMu ? [...yol, 0, 0] : son),
    );
    await apply(t);
  }
}

/// Enter: tablo hücresinde sonraki hücreye geçer, aç kapa başlığında içine
/// satır açar, aç kapanın son boş satırında dışarı çıkar; bilgi kutusunda
/// kutunun içinde kalır.
final notYeniSatir = CharacterShortcutEvent(
  key: 'noteclub yeni satır',
  character: '\n',
  handler: (e) async {
    if (!(e.selection?.isCollapsed ?? false)) return false;
    if (e.secilenHucre != null) {
      e.sonrakiHucre();
      return true;
    }
    final n = e.secilenParca;
    if (n == null) return false;
    final bos = n.delta?.isEmpty ?? false;
    if (n.type == AcKapa.tur) {
      if (bos && n.children.isEmpty) {
        await e.duzYaziYap();
        return true;
      }
      return acKapadaYeniSatir(e);
    }
    if (n.type == BilgiKutusu.tur) {
      if (bos) {
        await e.duzYaziYap();
        return true;
      }
      return bilgiKutusundaYeniSatir(e);
    }
    final ust = n.parent;
    if (n.type == ParagraphBlockKeys.type &&
        bos &&
        n.children.isEmpty &&
        ust?.type == AcKapa.tur &&
        n.next == null) {
      final yol = ust!.path.next;
      await e.apply(
        e.transaction
          ..deleteNode(n)
          ..insertNode(yol, paragraphNode())
          ..afterSelection = Selection.collapsed(Position(path: yol)),
      );
      return true;
    }
    return false;
  },
);
