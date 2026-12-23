import 'package:flutter/material.dart';

import '../cizim/cizim_sayfasi.dart';
import '../notlar/not_sayfasi.dart';
import '../ortak/pencere.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// Sayfayı türüne uygun ekranda açar.
Future<void> sayfaAc(
  BuildContext context,
  String id, {
  bool yeni = false,
}) async {
  final depo = context.depoOku;
  final s = depo.sayfa(id);
  if (s == null) return;
  switch (s.tur) {
    case SayfaTuru.not:
      if (!yeni) await depo.sayfaAcildi(id);
      if (!context.mounted) return;
      await Navigator.of(context).push(NotSayfasi.yol(id, yeni: yeni));
    case SayfaTuru.cizim:
      if (!yeni) await depo.sayfaAcildi(id);
      if (!context.mounted) return;
      await Navigator.of(context).push(CizimSayfasi.yol(id, yeni: yeni));
    case _:
      bildir(context, '${s.tur.ad} sayfaları sonraki sürümlerde açılacak');
  }
}
