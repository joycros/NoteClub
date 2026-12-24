import 'dart:io';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../cizim/cizim_belgesi.dart';
import '../cizim/kagit.dart';
import '../cizim/murekkep.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/cihaz.dart';
import '../ortak/hata.dart';
import '../ortak/pencere.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';
import '../veri/modeller.dart';
import 'pdf_bellegi.dart';
import 'pdf_motoru.dart';

/// PDF dosyasından sayfa yapar. Dosya uygulamanın içine taşınır ve bir daha
/// değiştirilmez; çizilenler ayrı durur.
Future<Sayfa> pdfSayfasiYap(
  Depo depo,
  File dosya, {
  required String baslik,
  String? klasorId,
}) async {
  final ad = await depo.dosyalar.tasi(dosya, uzanti: 'pdf');
  try {
    final boyutlar = await PdfMotoru.ornek.bilgi(depo.dosyalar.dosya(ad).path);
    final b = CizimBelgesi([
      for (final (i, x) in boyutlar.indexed)
        CizimSayfa(
          id: yeniKimlik(),
          kagit: const Kagit(renk: KagitRengi.beyaz),
          // Bütün sayfalar aynı ende durur; boyu kendi oranına göre çıkar.
          boyut: Size(
            a4.width,
            (a4.width * x.height / x.width).clamp(20, a4.width * 20),
          ),
          arka: PdfArka(ad, i),
        ),
    ]);
    final s = await depo.sayfaEkle(
      SayfaTuru.pdf,
      klasorId: klasorId,
      baslik: baslik,
      ek: {'sayfa': boyutlar.length},
    );
    await depo.cizimKaydet(
      s.id,
      sayfaId: s.id,
      yapi: b.yapi(),
      degisen: const {},
      kalan: [for (final x in b.sayfalar) x.id],
    );
    return s;
  } on Object {
    await depo.dosyalar.sil(ad);
    rethrow;
  }
}

/// Telefondan PDF seçtirir. Tek PDF seçilirse hemen açılır.
Future<void> pdfEkle(BuildContext context, {String? klasorId}) async {
  final depo = context.depoOku;
  final List<GelenDosya> l;
  try {
    l = await Cihaz.ornek.dosyaSec(const ['application/pdf'], coklu: true);
  } on Object catch (e) {
    debugPrint('Dosya alınamadı: $e');
    if (context.mounted) bildir(context, 'Dosya alınamadı'.tr);
    return;
  }
  if (l.isEmpty) return;
  final eklenen = <Sayfa>[];
  String? hata;
  for (final g in l) {
    try {
      eklenen.add(
        await pdfSayfasiYap(depo, g.dosya, baslik: g.ad, klasorId: klasorId),
      );
    } on PdfHatasi catch (e) {
      hata = e.yazi;
    } on Object catch (e) {
      if (!kayitHatasi(e)) rethrow;
      hata = kayitHatasiYazisi;
    }
  }
  if (!context.mounted) return;
  if (hata != null) bildir(context, hata);
  if (eklenen.length == 1) return sayfaAc(context, eklenen.single.id);
  if (eklenen.isNotEmpty && hata == null) {
    bildir(context, '{0} PDF eklendi'.trp([eklenen.length]));
  }
}
