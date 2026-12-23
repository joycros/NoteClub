import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import '../pdf/pdf_bellegi.dart';
import '../veri/kimlik.dart';
import 'cizim_kodu.dart';
import 'kagit.dart';
import 'ogeler.dart';

/// Kâğıtta A4'ün 210 mm'si 420 birimdir; telefonda bir birim yaklaşık bir
/// ekran birimine denk gelir.
const a4 = Size(420, 594);

class CizimSayfa {
  const CizimSayfa({
    required this.id,
    this.kagit = const Kagit(),
    this.boyut = a4,
    this.ogeler = const [],
    this.arka,
  });

  factory CizimSayfa.yeni(Kagit k, {Size boyut = a4}) =>
      CizimSayfa(id: yeniKimlik(), kagit: k, boyut: boyut);

  final String id;
  final Kagit kagit;
  final Size boyut;
  final List<Oge> ogeler;

  /// Doluysa kâğıt deseni yerine PDF sayfası görünür.
  final PdfArka? arka;

  bool get bos => ogeler.isEmpty;

  CizimSayfa degistir({String? id, Kagit? kagit, List<Oge>? ogeler}) =>
      CizimSayfa(
        id: id ?? this.id,
        kagit: kagit ?? this.kagit,
        boyut: boyut,
        ogeler: ogeler ?? this.ogeler,
        arka: arka,
      );
}

/// Çizimin bütünü. Değişmez; her değişiklik yeni bir belge üretir.
class CizimBelgesi {
  CizimBelgesi(this.sayfalar) : assert(sayfalar.isNotEmpty);

  factory CizimBelgesi.yeni(Kagit k) => CizimBelgesi([CizimSayfa.yeni(k)]);

  /// Kayıttan okur. Eksik ya da bozuk sayfa boş açılır, diğerleri kalır.
  factory CizimBelgesi.oku(
    String yapi,
    Map<String, Uint8List> veriler, {
    required Kagit yoksa,
  }) {
    final l = <CizimSayfa>[];
    try {
      final m = jsonDecode(yapi) as Map;
      for (final s in m['sayfalar'] as List) {
        final id = (s as Map)['id'] as String;
        final b = s['b'] as List?, p = s['p'] as List?;
        l.add(
          CizimSayfa(
            id: id,
            kagit: Kagit.oku(s['k']),
            boyut: b == null
                ? a4
                : Size((b[0] as num).toDouble(), (b[1] as num).toDouble()),
            ogeler: veriler[id] == null ? const [] : ogeleriOku(veriler[id]!),
            arka: p == null ? null : PdfArka(p[0] as String, p[1] as int),
          ),
        );
      }
    } on Object {
      if (l.isEmpty) {
        for (final e in veriler.entries) {
          l.add(
            CizimSayfa(id: e.key, kagit: yoksa, ogeler: ogeleriOku(e.value)),
          );
        }
      }
    }
    return l.isEmpty ? CizimBelgesi.yeni(yoksa) : CizimBelgesi(l);
  }

  final List<CizimSayfa> sayfalar;

  bool get bos => sayfalar.every((s) => s.bos && s.arka == null);

  static bool kilitOku(String yapi) {
    try {
      return (jsonDecode(yapi) as Map)['kilit'] == true;
    } on Object {
      return false;
    }
  }

  /// Sayfa sırası, kâğıtlar ve kullanılan dosyalar; çizgiler ayrı yazılır.
  String yapi({bool kilitli = false}) => jsonEncode({
    'v': 1,
    if (kilitli) 'kilit': true,
    'sayfalar': [
      for (final s in sayfalar)
        {
          'id': s.id,
          'k': s.kagit.yaz,
          if (s.boyut != a4) 'b': [s.boyut.width, s.boyut.height],
          if (s.arka case final a?) 'p': [a.dosya, a.sayfa],
        },
    ],
    'dosyalar': {
      for (final s in sayfalar) ...[
        ?s.arka?.dosya,
        for (final o in s.ogeler)
          if (o is ResimOge) o.dosya,
      ],
    }.toList(),
  });

  /// Aramada bulunacak yazılar.
  String get ozet => [
    for (final s in sayfalar)
      for (final o in s.ogeler)
        if (o is YaziOge) o.metin,
  ].join('\n');

  CizimBelgesi sayfaDegistir(CizimSayfa yeni) =>
      CizimBelgesi([for (final s in sayfalar) s.id == yeni.id ? yeni : s]);
}
