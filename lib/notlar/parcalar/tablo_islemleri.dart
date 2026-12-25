import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';

/// Kayıt biçimi AppFlowy'nin tablosuyla aynıdır; bizim eklediklerimiz [Tablo]
/// içindeki özelliklerdir. Eski sürümler bilmediği özelliği görmezden gelir.
abstract final class Tablo {
  /// İlk satır ya da sütun başlık gibi koyu ve gölgeli görünür.
  static const baslikSatiri = 'baslik_satiri';
  static const baslikSutunu = 'baslik_sutunu';

  /// [sayfa]: sütunlar sayfa enine sığar; [serbest]: geniş durur, yana kayar.
  /// Boşsa sığıyorsa sığdırılır (ilk sürümlerin tabloları).
  static const genislik = 'genislik';
  static const sayfa = 'sayfa';
  static const serbest = 'serbest';

  /// Hücrenin zemin rengi, yazı vurgusuyla aynı kod.
  static const zemin = 'zemin';
}

Node tabloDugumu({int satir = 3, int sutun = 2, bool baslik = true}) {
  final n = TableNode.fromList([
    for (var s = 0; s < sutun; s++) [for (var i = 0; i < satir; i++) ''],
  ]).node;
  if (baslik) n.updateAttributes({Tablo.baslikSatiri: true});
  return n;
}

Node bosHucre([Object? zemin]) {
  final h = tableCellNode('', 0, 0);
  if (zemin != null) h.updateAttributes({Tablo.zemin: zemin});
  return h;
}

/// Bir düğümün içinde durduğu tablo hücresi.
Node? hucresi(Node? n) {
  for (var x = n; x != null; x = x.parent) {
    if (x.type == TableCellBlockKeys.type) return x;
  }
  return null;
}

int tabloSayisi(Node n, String ad) => (n.attributes[ad] as num?)?.toInt() ?? 0;
int sutunSayisi(Node tablo) => tabloSayisi(tablo, TableBlockKeys.colsLen);
int satirSayisi(Node tablo) => tabloSayisi(tablo, TableBlockKeys.rowsLen);
int hucreSutunu(Node h) => tabloSayisi(h, TableCellBlockKeys.colPosition);
int hucreSatiri(Node h) => tabloSayisi(h, TableCellBlockKeys.rowPosition);

Node? tabloHucresi(Node tablo, int sutun, int satir) => tablo.children
    .where((h) => hucreSutunu(h) == sutun && hucreSatiri(h) == satir)
    .firstOrNull;

/// Hücre başlık satırında ya da sütununda mı.
bool baslikHucresi(Node h) {
  final t = h.parent;
  if (t == null || h.type != TableCellBlockKeys.type) return false;
  return (t.attributes[Tablo.baslikSatiri] == true && hucreSatiri(h) == 0) ||
      (t.attributes[Tablo.baslikSutunu] == true && hucreSutunu(h) == 0);
}

/// Bir tabloda seçili dikdörtgen; iki köşe de içindedir.
@immutable
class HucreAraligi {
  const HucreAraligi(this.tablo, this.x0, this.y0, this.x1, this.y1);

  /// İki köşesi verilen aralık; köşelerin sırası önemli değildir.
  factory HucreAraligi.kose(String tablo, int ax, int ay, int bx, int by) =>
      HucreAraligi(
        tablo,
        ax < bx ? ax : bx,
        ay < by ? ay : by,
        ax < bx ? bx : ax,
        ay < by ? by : ay,
      );

  /// Tablo düğümünün kimliği.
  final String tablo;
  final int x0, y0, x1, y1;

  bool get tek => x0 == x1 && y0 == y1;
  int get sayi => (x1 - x0 + 1) * (y1 - y0 + 1);

  @override
  bool operator ==(Object other) =>
      other is HucreAraligi &&
      other.tablo == tablo &&
      other.x0 == x0 &&
      other.y0 == y0 &&
      other.x1 == x1 &&
      other.y1 == y1;

  @override
  int get hashCode => Object.hash(tablo, x0, y0, x1, y1);
}

final _araliklar = Expando<ValueNotifier<HucreAraligi?>>();

/// Tablonun içindeyken yapılan işler.
extension TabloIslemleri on EditorState {
  Node? get secilenHucre =>
      selection == null ? null : hucresi(getNodeAtPath(selection!.start.path));

  /// Parmakla seçilen birden çok hücre; yoksa boştur.
  ValueNotifier<HucreAraligi?> get hucreAraligi =>
      _araliklar[this] ??= ValueNotifier(null);

  /// Şu an geçerli aralık: seçilmişse o, değilse imlecin hücresi.
  HucreAraligi? get gecerliAralik {
    final a = hucreAraligi.value;
    if (a != null) return a;
    final h = secilenHucre, t = h?.parent;
    if (h == null || t == null) return null;
    final x = hucreSutunu(h), y = hucreSatiri(h);
    return HucreAraligi(t.id, x, y, x, y);
  }

  void hucreyeGit(Node? h, {bool sona = false}) {
    final p = h?.children.firstOrNull;
    if (p == null) return;
    hucreAraligi.value = null;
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
    var su = hucreSutunu(h) + 1;
    var sa = hucreSatiri(h);
    if (su >= sutunSayisi(tablo)) {
      su = 0;
      sa++;
    }
    if (sa < satirSayisi(tablo)) {
      hucreyeGit(tabloHucresi(tablo, su, sa), sona: true);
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
    tabloAltinaYaz(tablo);
  }

  /// Tabloyu değişmiş haliyle tek işlemde yeniler; böylece "Geri al" bir
  /// basışta geri alır ve ara durumlar ekrana yansımaz.
  void _tabloDegis(
    Node tablo,
    void Function(List<List<Node>> sutunlar) f, {
    required int sutun,
    required int satir,
  }) {
    final su = sutunSayisi(tablo), sa = satirSayisi(tablo);
    final sutunlar = [
      for (var x = 0; x < su; x++)
        [
          for (var y = 0; y < sa; y++)
            tabloHucresi(tablo, x, y)?.deepCopy() ?? bosHucre(),
        ],
    ];
    f(sutunlar);
    if (sutunlar.isEmpty || sutunlar.first.isEmpty) return tabloSilTum(tablo);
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
    hucreAraligi.value = null;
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

  /// [yer]e boş satır ya da sütun açar. Komşu satır (sütun) baştan başa aynı
  /// renkteyse yenisi de o renkte olur.
  void tabloyaAc(
    Node tablo,
    TableDirection yon,
    int yer, {
    int sutun = 0,
    int satir = 0,
  }) {
    final komsu = yer == 0 ? 0 : yer - 1;
    if (yon == TableDirection.col) {
      _tabloDegis(
        tablo,
        (l) {
          final z = _tekRenk(l[komsu]);
          l.insert(yer, List.generate(l.first.length, (_) => bosHucre(z)));
        },
        sutun: yer,
        satir: satir,
      );
    } else {
      _tabloDegis(
        tablo,
        (l) {
          final z = _tekRenk([for (final s in l) s[komsu]]);
          for (final s in l) {
            s.insert(yer, bosHucre(z));
          }
        },
        sutun: sutun,
        satir: yer,
      );
    }
  }

  static Object? _tekRenk(List<Node> l) {
    final r = {for (final h in l) h.attributes[Tablo.zemin]};
    return r.length == 1 ? r.first : null;
  }

  /// İmlecin olduğu satırın altına ya da sütunun sağına boş ekler.
  void tabloEkle(TableDirection yon) {
    final h = secilenHucre, t = h?.parent;
    if (h == null || t == null) return;
    final x = hucreSutunu(h), y = hucreSatiri(h);
    tabloyaAc(
      t,
      yon,
      (yon == TableDirection.col ? x : y) + 1,
      sutun: x,
      satir: y,
    );
  }

  /// İmlecin olduğu satırı ya da sütunu siler.
  void tabloSil(TableDirection yon) {
    final h = secilenHucre, t = h?.parent;
    if (h == null || t == null) return;
    final x = hucreSutunu(h), y = hucreSatiri(h);
    tabloBolumSil(t, yon, HucreAraligi(t.id, x, y, x, y));
  }

  /// Aralığın satırlarını ya da sütunlarını siler; hepsi giderse tablo da
  /// kalkar.
  void tabloBolumSil(Node tablo, TableDirection yon, HucreAraligi a) =>
      _tabloDegis(
        tablo,
        (l) {
          if (yon == TableDirection.col) {
            l.removeRange(a.x0, a.x1 + 1);
          } else {
            for (final s in l) {
              s.removeRange(a.y0, a.y1 + 1);
            }
          }
        },
        sutun: a.x0,
        satir: a.y0,
      );

  /// Aralığın satırlarını ya da sütunlarını hemen yanına kopyalar.
  void tabloBolumCogalt(Node tablo, TableDirection yon, HucreAraligi a) {
    final sutunMu = yon == TableDirection.col;
    _tabloDegis(
      tablo,
      (l) {
        List<Node> kopya(Iterable<Node> x) => [for (final n in x) n.deepCopy()];
        if (sutunMu) {
          l.insertAll(a.x1 + 1, [
            for (final s in l.sublist(a.x0, a.x1 + 1)) kopya(s),
          ]);
        } else {
          for (final s in l) {
            s.insertAll(a.y1 + 1, kopya(s.sublist(a.y0, a.y1 + 1)));
          }
        }
      },
      sutun: sutunMu ? a.x1 + 1 : a.x0,
      satir: sutunMu ? a.y0 : a.y1 + 1,
    );
  }

  /// Hücrelerin yazısını siler; rengi kalır.
  void tabloTemizle(Node tablo, HucreAraligi a) => _tabloDegis(
    tablo,
    (l) {
      for (var x = a.x0; x <= a.x1; x++) {
        for (var y = a.y0; y <= a.y1; y++) {
          l[x][y] = bosHucre(l[x][y].attributes[Tablo.zemin]);
        }
      }
    },
    sutun: a.x0,
    satir: a.y0,
  );

  void tabloRenkVer(Node tablo, HucreAraligi a, String? kod) {
    final t = transaction;
    for (var x = a.x0; x <= a.x1; x++) {
      for (var y = a.y0; y <= a.y1; y++) {
        final h = tabloHucresi(tablo, x, y);
        if (h != null) t.updateNode(h, {Tablo.zemin: kod});
      }
    }
    _kal(t);
  }

  void tabloOzelligi(Node tablo, String ad, Object? deger) =>
      _kal(transaction..updateNode(tablo, {ad: deger}));

  /// Yazıya dokunmayan değişiklik imleci yerinden oynatmaz.
  void _kal(Transaction t) => apply(t..afterSelection = selection);

  /// Tablonun altına yazı satırı açar.
  void tabloAltinaYaz(Node tablo) {
    final yol = tablo.path.next;
    hucreAraligi.value = null;
    apply(
      transaction
        ..insertNode(yol, paragraphNode())
        ..afterSelection = Selection.collapsed(Position(path: yol)),
    );
  }

  void tabloCogalt(Node tablo) {
    final yol = tablo.path.next;
    hucreAraligi.value = null;
    apply(
      transaction
        ..insertNodes(yol, [paragraphNode(), tablo.deepCopy()])
        ..afterSelection = Selection.collapsed(
          Position(path: [...yol.next, 0, 0]),
        ),
    );
  }

  bool tabloTasinir(Node tablo, {required bool yukari}) =>
      (yukari ? tablo.previous : tablo.next) != null;

  /// Tabloyu bir parça yukarı ya da aşağı alır.
  void tabloTasi(Node tablo, {required bool yukari}) {
    final komsu = yukari ? tablo.previous : tablo.next;
    if (komsu == null) return;
    hucreAraligi.value = null;
    // Tablo yerinde durur, komşusu diğer yanına geçer.
    final yol = yukari ? tablo.path.next : tablo.path;
    final yeni = yukari ? tablo.path.previous : tablo.path.next;
    final s = selection;
    Position kaydir(Position p) => Position(
      path: [...yeni, ...p.path.sublist(yeni.length)],
      offset: p.offset,
    );
    final icinde =
        s != null &&
        identical(hucresi(getNodeAtPath(s.start.path))?.parent, tablo) &&
        identical(hucresi(getNodeAtPath(s.end.path))?.parent, tablo);
    apply(
      transaction
        ..insertNode(yol, komsu.deepCopy())
        ..deleteNode(komsu)
        ..afterSelection = icinde
            ? Selection(start: kaydir(s.start), end: kaydir(s.end))
            : null,
    );
  }

  void tabloyuKaldir() {
    final tablo = secilenHucre?.parent;
    if (tablo != null) tabloSilTum(tablo);
  }

  void tabloSilTum(Node tablo) {
    final yol = tablo.path;
    hucreAraligi.value = null;
    apply(
      transaction
        ..insertNode(yol, paragraphNode())
        ..deleteNode(tablo)
        ..afterSelection = Selection.collapsed(Position(path: yol)),
    );
  }
}
