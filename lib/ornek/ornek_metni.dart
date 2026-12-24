import 'package:appflowy_editor/appflowy_editor.dart';

import '../dil/dil.dart';
import '../notlar/not_baglantisi.dart';
import '../notlar/not_gorunumu.dart';
import '../notlar/parcalar/ac_kapa_parcasi.dart';
import '../notlar/parcalar/bilgi_kutusu.dart';
import '../notlar/parcalar/cizim_parcasi.dart';
import '../notlar/parcalar/formul_parcasi.dart';
import '../notlar/parcalar/tablo_islemleri.dart';
import '../ortak/renkler.dart';
import '../ortak/surum.dart';

/// Örnek metin dosyasının bir bölümü.
typedef OrnekBolumu = ({
  String ad,
  String baslik,
  String? simge,
  String? renk,
  List<String> satirlar,
});

/// `=== ad | başlık | simge | renk` satırlarıyla ayrılmış dosyayı böler.
Map<String, OrnekBolumu> bolumlereAyir(String dosya) {
  final m = <String, OrnekBolumu>{};
  for (final s in dosya.split('\n')) {
    if (s.startsWith('=== ')) {
      final b = s.substring(4).split(' | ');
      m[b[0].trim()] = (
        ad: b[0].trim(),
        baslik: b.length > 1 ? arayuzAdlari(b[1].trim()) : '',
        simge: b.length > 2 ? b[2].trim() : null,
        renk: b.length > 3 ? b[3].trim() : null,
        satirlar: [],
      );
    } else if (s.trim().isNotEmpty) {
      m.values.last.satirlar.add(s);
    }
  }
  return m;
}

/// `{{Kitaplık}}` gibi yerlere düğmenin ekrandaki adını koyar; böylece metin
/// ile düğme hep aynı şeyi söyler.
String arayuzAdlari(String s) => s
    .replaceAllMapped(RegExp(r'\{\{(.+?)\}\}'), (m) => m[1]!.tr)
    .replaceAll('{uygulama}', uygulamaAdi);

/// Satır satır yazılmış örneği notun parçalarına çevirir.
///
/// `##` ve `###` başlık, `-` madde, `1.` numara, `[ ]` ve `[x]` görev, `>`
/// alıntı, `! renk |` bilgi kutusu, `+` açık ve `+-` kapalı liste, `$$`
/// formül, `|` tablo satırı, `---` ayraç, `@resim` ile `@cizim` ekler.
/// İki boşlukla başlayan satır üstündeki açılır listenin içindedir.
class OrnekMetni {
  OrnekMetni({
    required this.sayfa,
    required this.baslik,
    required this.resim,
    required this.cizim,
  });

  /// Bölüm adından sayfanın kimliği ve başlığı.
  final String? Function(String ad) sayfa;
  final String Function(String ad) baslik;
  final Node Function(String ad) resim;

  /// Çizimin kimliği.
  final String Function(String ad) cizim;

  Document belge(List<String> satirlar) {
    final l = <Node>[];
    for (var i = 0; i < satirlar.length; i++) {
      final s = satirlar[i];
      if (s.startsWith('  ')) {
        // Açılır listenin içi.
        final ic = <String>[];
        while (i < satirlar.length && satirlar[i].startsWith('  ')) {
          ic.add(satirlar[i++].substring(2));
        }
        i--;
        for (final n in _parcalar(ic)) {
          l.last.insert(n);
        }
        continue;
      }
      if (s.startsWith('|')) {
        final t = <String>[];
        while (i < satirlar.length && satirlar[i].startsWith('|')) {
          t.add(satirlar[i++]);
        }
        i--;
        l.add(_tablo(t));
        continue;
      }
      l.add(_satir(s));
    }
    // Altına yazılabilsin diye hep boş bir satırla biter.
    return Document.blank()..insert([0], [...l, paragraphNode()]);
  }

  List<Node> _parcalar(List<String> l) => [for (final s in l) _satir(s)];

  Node _satir(String s) {
    String ic(int n) => s.substring(n).trim();
    if (s.startsWith('### ')) return headingNode(level: 3, delta: yazi(ic(4)));
    if (s.startsWith('## ')) return headingNode(level: 2, delta: yazi(ic(3)));
    if (s == '---') return dividerNode();
    if (s.startsWith('- ')) return bulletedListNode(delta: yazi(ic(2)));
    if (RegExp(r'^\d+\. ').hasMatch(s)) {
      return numberedListNode(delta: yazi(s.substring(s.indexOf(' ') + 1)));
    }
    if (s.startsWith('[ ] ')) {
      return todoListNode(checked: false, delta: yazi(ic(4)));
    }
    if (s.startsWith('[x] ')) {
      return todoListNode(checked: true, delta: yazi(ic(4)));
    }
    if (s.startsWith('> ')) return quoteNode(delta: yazi(ic(2)));
    if (s.startsWith(r'$$ ')) return formulDugumu(ic(3));
    if (s.startsWith('! ')) {
      final a = s.indexOf('|');
      return bilgiKutusuDugumu(
        renk: VurguRenk.bul(s.substring(2, a).trim()),
        yazi: yazi(ic(a + 1)),
      );
    }
    if (s.startsWith('+')) {
      final kapali = s.startsWith('+-');
      final n = acKapaDugumu(yazi: yazi(ic(kapali ? 2 : 1)));
      if (kapali) n.updateAttributes({AcKapa.kapali: true});
      return n;
    }
    if (s.startsWith('@resim ')) return resim(ic(7));
    if (s.startsWith('@cizim ')) return cizimDugumu(cizim(ic(7)));
    return paragraphNode(delta: yazi(s));
  }

  Node _tablo(List<String> l) {
    final g = [
      for (final s in l)
        [for (final h in s.substring(1).split(' | ')) arayuzAdlari(h.trim())],
    ];
    final n = TableNode.fromList([
      for (var x = 0; x < g.first.length; x++) [for (final s in g) s[x]],
    ]).node..updateAttributes({Tablo.baslikSatiri: true});
    return n;
  }

  static final _bicim = RegExp(
    r'\*\*(.+?)\*\*|\*(.+?)\*|__(.+?)__|~~(.+?)~~'
    r'|==(\w+):(.+?)==|\{(\w+):(.+?)\}|\[\[(\w+)\]\]',
  );

  Delta yazi(String ham) {
    final s = arayuzAdlari(ham), d = Delta();
    var yer = 0;
    for (final m in _bicim.allMatches(s)) {
      if (m.start > yer) d.insert(s.substring(yer, m.start));
      yer = m.end;
      void koy(String t, Map<String, Object> a) => d.insert(t, attributes: a);
      if (m[1] != null) koy(m[1]!, {AppFlowyRichTextKeys.bold: true});
      if (m[2] != null) koy(m[2]!, {AppFlowyRichTextKeys.italic: true});
      if (m[3] != null) koy(m[3]!, {AppFlowyRichTextKeys.underline: true});
      if (m[4] != null) koy(m[4]!, {AppFlowyRichTextKeys.strikethrough: true});
      if (m[5] != null) {
        koy(m[6]!, {
          AppFlowyRichTextKeys.backgroundColor: renkKodu(VurguRenk.bul(m[5])),
        });
      }
      if (m[7] != null) {
        koy(m[8]!, {
          AppFlowyRichTextKeys.textColor: renkKodu(VurguRenk.bul(m[7])),
        });
      }
      if (m[9] != null) {
        final id = sayfa(m[9]!);
        d.insert(
          baslik(m[9]!),
          attributes: id == null
              ? null
              : {AppFlowyRichTextKeys.href: sayfaAdresi(id)},
        );
      }
    }
    if (yer < s.length) d.insert(s.substring(yer));
    return d;
  }
}
