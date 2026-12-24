import 'dart:convert';

import '../dil/dil.dart';
import '../veri/depo.dart';

/// Ana sayfanın bölümleri.
enum AnaBolum {
  bugun('Bugün'),
  kaldiginYer('Kaldığın yer'),
  kitaplik('Kitaplık'),
  sabitlenenler('Sabitlenenler');

  const AnaBolum(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

typedef BolumAyari = ({AnaBolum bolum, bool acik});

const _anahtar = 'ana_bolumler';

extension AnaBolumAyari on Depo {
  /// Kullanıcının seçtiği sıra. Eksik ya da bozuk kayıt tamamlanır.
  List<BolumAyari> get anaBolumler {
    final l = <BolumAyari>[];
    try {
      for (final m in jsonDecode(ayar(_anahtar) ?? '[]') as List) {
        final b = AnaBolum.values.where((b) => b.name == (m as Map)['b']);
        if (b.isNotEmpty && !l.any((x) => x.bolum == b.first)) {
          l.add((bolum: b.first, acik: (m as Map)['a'] != false));
        }
      }
    } on Object {
      l.clear();
    }
    for (final b in AnaBolum.values) {
      if (!l.any((x) => x.bolum == b)) l.add((bolum: b, acik: true));
    }
    return l;
  }

  Future<void> anaBolumleriYaz(List<BolumAyari> l) => ayarYaz(
    _anahtar,
    jsonEncode([
      for (final b in l) {'b': b.bolum.name, 'a': b.acik},
    ]),
  );

  Future<void> anaBolumleriSifirla() => ayarYaz(_anahtar, '[]');
}
