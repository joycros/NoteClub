import 'package:flutter/widgets.dart';

import '../ortak/pencere.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// Uzun ad soruyu birkaç satıra bölmesin.
String _kisa(String ad) {
  final l = ad.characters;
  return l.length <= 60 ? ad : '${l.take(58).toString().trimRight()}…';
}

String _silinsinMi(String ad) => '“${_kisa(ad)}” silinsin mi?';

/// Çöpe atmadan önceki soru: tek sayfa, klasör ya da birden çok öğe için.
/// Açık sayfanın adı henüz listeye yansımadıysa [ad] ile verilir.
Future<bool> copeOnayi(BuildContext context, Secim s, {String? ad}) {
  final d = context.depoOku;
  const geri = 'İstersen çöpten geri getirebilirsin.';
  if (s.adet == 1 && s.klasorler.isEmpty) {
    final p = d.sayfa(s.sayfalar.first);
    final tur = switch (p?.tur ?? SayfaTuru.not) {
      SayfaTuru.not => 'Not çöpe atılacak.',
      SayfaTuru.cizim => 'Çizim çöpe atılacak.',
      SayfaTuru.pdf => 'PDF çöpe atılacak.',
      SayfaTuru.resim => 'Resim sayfası çöpe atılacak.',
      SayfaTuru.ses => 'Ses kaydı çöpe atılacak.',
    };
    return onayla(
      context,
      baslik: _silinsinMi(ad ?? p?.gorunenAd ?? ''),
      metin: '$tur $geri',
      evet: 'Sil',
    );
  }
  if (s.adet == 1) {
    final k = s.klasorler.first;
    final n = d.klasorSayfaSayisi(k);
    return onayla(
      context,
      baslik: _silinsinMi(d.klasorBul(k)?.ad ?? ''),
      metin: n == 0
          ? 'Klasör çöpe atılacak. $geri'
          : 'Klasör, içindeki $n sayfayla birlikte çöpe atılacak. $geri',
      evet: 'Sil',
    );
  }
  final n = d.secimSayfaSayisi(s);
  return onayla(
    context,
    baslik: '${s.adet} öğe silinsin mi?',
    metin: s.klasorler.isEmpty
        ? '$n sayfa çöpe atılacak. $geri'
        : 'Klasörlerin içindekilerle birlikte $n sayfa çöpe atılacak. $geri',
    evet: 'Sil',
  );
}

/// Görev ve etkinlik çöpe gitmez; yalnız "Geri al" görünürken döner.
Future<bool> gorevOnayi(
  BuildContext context,
  String ad, {
  bool etkinlik = false,
}) => onayla(
  context,
  baslik: _silinsinMi(ad),
  metin: etkinlik
      ? 'Etkinlik çöpe gitmez. Yalnız silindikten hemen sonra “Geri al” '
            'ile dönebilir.'
      : 'Görev çöpe gitmez. Yalnız silindikten hemen sonra “Geri al” ile '
            'dönebilir.',
  evet: 'Sil',
);
