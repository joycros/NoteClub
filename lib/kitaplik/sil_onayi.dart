import 'package:flutter/widgets.dart';

import '../dil/dil.dart';
import '../ortak/pencere.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// Uzun ad soruyu birkaç satıra bölmesin.
String _kisa(String ad) {
  final l = ad.characters;
  return l.length <= 60 ? ad : '${l.take(58).toString().trimRight()}…';
}

String _silinsinMi(String ad) => '“{0}” silinsin mi?'.trp([_kisa(ad)]);

/// Çöpe atmadan önceki soru: tek sayfa, klasör ya da birden çok öğe için.
/// Açık sayfanın adı henüz listeye yansımadıysa [ad] ile verilir.
Future<bool> copeOnayi(BuildContext context, Secim s, {String? ad}) {
  final d = context.depoOku;
  final geri = 'İstersen çöpten geri getirebilirsin.'.tr;
  if (s.adet == 1 && s.klasorler.isEmpty) {
    final p = d.sayfa(s.sayfalar.first);
    final tur = switch (p?.tur ?? SayfaTuru.not) {
      SayfaTuru.not => 'Not çöpe atılacak.'.tr,
      SayfaTuru.cizim => 'Çizim çöpe atılacak.'.tr,
      SayfaTuru.pdf => 'PDF çöpe atılacak.'.tr,
      SayfaTuru.resim => 'Resim sayfası çöpe atılacak.'.tr,
      SayfaTuru.ses => 'Ses kaydı çöpe atılacak.'.tr,
    };
    return onayla(
      context,
      baslik: _silinsinMi(ad ?? p?.gorunenAd ?? ''),
      metin: '$tur $geri',
      evet: 'Sil'.tr,
    );
  }
  if (s.adet == 1) {
    final k = s.klasorler.first;
    final n = d.klasorSayfaSayisi(k);
    return onayla(
      context,
      baslik: _silinsinMi(d.klasorBul(k)?.ad ?? ''),
      metin: n == 0
          ? 'Klasör çöpe atılacak. {0}'.trp([geri])
          : 'Klasör, içindeki {0} sayfayla birlikte çöpe atılacak. {1}'.trp([
              n,
              geri,
            ]),
      evet: 'Sil'.tr,
    );
  }
  final n = d.secimSayfaSayisi(s);
  return onayla(
    context,
    baslik: '{0} öğe silinsin mi?'.trp([s.adet]),
    metin: s.klasorler.isEmpty
        ? '{0} sayfa çöpe atılacak. {1}'.trp([n, geri])
        : 'Klasörlerin içindekilerle birlikte {0} sayfa çöpe atılacak. '
                  '{1}'
              .trp([n, geri]),
    evet: 'Sil'.tr,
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
      ? 'Etkinlik çöpe gitmez. Yalnız silindikten hemen sonra “Geri '
                'al” ile dönebilir.'
            .tr
      : 'Görev çöpe gitmez. Yalnız silindikten hemen sonra “Geri al” '
                'ile dönebilir.'
            .tr,
  evet: 'Sil'.tr,
);
