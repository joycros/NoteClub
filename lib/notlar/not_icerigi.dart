import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';

import 'parcalar/cizim_parcasi.dart';
import 'parcalar/formul_parcasi.dart';

/// Kayıtlı yazıyı belgeye çevirir. Kayıt bozuksa yazı kaybolmasın diye
/// ham metin tek paragraf olarak gösterilir.
Document belgeOku(String icerik) {
  if (icerik.trim().isEmpty) return Document.blank(withInitialText: true);
  try {
    final d = Document.fromJson(
      Map<String, dynamic>.from(jsonDecode(icerik) as Map),
    );
    if (d.root.children.isEmpty) return Document.blank(withInitialText: true);
    return d;
  } on Object {
    return Document.blank()..insert([0], [paragraphNode(text: icerik)]);
  }
}

String belgeYaz(Document d) => jsonEncode(d.toJson());

/// Listede ve aramada kullanılacak düz yazı.
String belgeOzeti(Document d) {
  final b = StringBuffer();
  void gez(Node n) {
    final yazi =
        (n.delta?.toPlainText() ??
                switch (n.type) {
                  FormulParcasi.tur => formulYazisi(n),
                  // Çizim, altındaki açıklamasıyla aranıp bulunur.
                  CizimParcasi.tur => [
                    for (final c in CizimParcasi.hepsi(n))
                      if (c.aciklama.isNotEmpty) c.aciklama,
                  ].join('\n'),
                  _ => '',
                })
            .trim();
    if (yazi.isNotEmpty) {
      if (b.isNotEmpty) b.write('\n');
      b.write(yazi);
    }
    n.children.forEach(gez);
  }

  d.root.children.forEach(gez);
  return b.toString();
}

/// Kullanıcı hiçbir şey eklemediyse doğru döner.
bool belgeBos(Document d) =>
    belgeOzeti(d).isEmpty &&
    d.root.children.every(
      (n) => n.type == ParagraphBlockKeys.type && n.children.isEmpty,
    );
