import 'package:flutter/material.dart';

import '../cizim/cizim_sayfasi.dart';
import '../notlar/not_sayfasi.dart';
import '../resim/resim_sayfasi.dart';
import '../ses/ses_sayfasi.dart';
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
  if (!yeni) await depo.sayfaAcildi(id);
  if (!context.mounted) return;
  await Navigator.of(context).push(switch (s.tur) {
    SayfaTuru.not => NotSayfasi.yol(id, yeni: yeni),
    SayfaTuru.cizim || SayfaTuru.pdf => CizimSayfasi.yol(id, yeni: yeni),
    SayfaTuru.ses => SesSayfasi.yol(id),
    SayfaTuru.resim => ResimSayfasi.yol(id),
  });
}
