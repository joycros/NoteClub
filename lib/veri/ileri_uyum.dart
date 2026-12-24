import 'dart:convert';

import '../cizim/kagit.dart';

/// Daha yeni bir NoteClub'ın eklediği, bu sürümün tanımadığı bilgiler sayfa
/// burada düzenlenip kaydedilince silinmesin diye korunur.

/// Bu sürümün yazdığı bütün alan adları. Burada olmayan alan yenidir.
const _bilinen = {
  // Resim ve ses sayfaları
  'v', 'resimler', 'dosya', 'en', 'boy', 'aciklama',
  'ham', 'sure', 'notlar', 'isaretler', 'an', 'metin',
  // Çizimler
  'kilit', 'sayfalar', 'dosyalar', 'id', 'k', 'b', 'p', 'd', 'r', 'a',
  // Sayfanın ek bilgileri
  'adet', 'sayfa',
};

/// [yeni] kaydına, [eski] kayıttaki tanınmayan alanları ekler. Bozuk kayıtta
/// yenisi olduğu gibi döner.
String bilinmeyeniKoru(String? eski, String yeni) {
  if (eski == null || eski.isEmpty) return yeni;
  try {
    final e = jsonDecode(eski);
    if (!_varMi(e)) return yeni;
    return jsonEncode(_birlestir(e, jsonDecode(yeni)));
  } on Object {
    return yeni;
  }
}

Map<String, Object?> ekiKoru(
  Map<String, Object?> eski,
  Map<String, Object?> yeni,
) => {
  for (final e in eski.entries)
    if (!_bilinen.contains(e.key)) e.key: e.value,
  ...yeni,
};

bool _varMi(Object? o) => switch (o) {
  final Map<Object?, Object?> m => m.entries.any(
    (e) => !_bilinen.contains(e.key) || _varMi(e.value) || _yeniDesen(e),
  ),
  final List<Object?> l => l.any(_varMi),
  _ => false,
};

bool _yeniDesen(MapEntry<Object?, Object?> e) =>
    e.key == 'd' &&
    e.value is String &&
    KagitDeseni.values.every((d) => d.name != e.value);

Object? _birlestir(Object? eski, Object? yeni) {
  if (eski is Map && yeni is Map) {
    return {
      for (final e in yeni.entries)
        e.key:
            e.key == 'd' &&
                e.value == KagitDeseni.duz.name &&
                eski['d'] is String &&
                _yeniDesen(MapEntry('d', eski['d']))
            ? eski['d']
            : _birlestir(eski[e.key], e.value),
      for (final e in eski.entries)
        if (!_bilinen.contains(e.key) && !yeni.containsKey(e.key))
          e.key: e.value,
    };
  }
  if (eski is List && yeni is List) {
    final eskiler = {
      for (final x in eski)
        if (x is Map && x['id'] != null) x['id']: x,
    };
    return [
      for (final y in yeni)
        y is Map && eskiler.containsKey(y['id'])
            ? _birlestir(eskiler[y['id']], y)
            : y,
    ];
  }
  return yeni;
}
