import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../ortak/surum.dart';
import '../dil/dil.dart';
import '../notlar/not_paylas.dart';
import '../ortak/pencere.dart';
import '../ortak/simgeler.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';

/// Sondaki boş kâğıtlar paylaşılmaz; ortadaki boşlar sırayı bozmasın diye
/// kalır.
List<CizimSayfa> paylasilacaklar(CizimBelgesi b) {
  final l = [...b.sayfalar];
  while (l.length > 1 && l.last.bos && l.last.arka == null) {
    l.removeLast();
  }
  return l;
}

Future<List<int>> cizimPdf(
  CizimBelgesi b,
  ResimBellegi resimler, {
  required String baslik,
}) async {
  final d = pw.Document(title: baslik, creator: uygulamaAdi);
  for (final s in paylasilacaklar(b)) {
    // A4'te yaklaşık 220 nokta/inç: baskıda da net, dosya küçük kalır.
    final r = await kagitResmi(s, resimler, en: 1820);
    final png = await r.toByteData(format: ui.ImageByteFormat.png);
    r.dispose();
    final m = pw.MemoryImage(png!.buffer.asUint8List());
    final en = PdfPageFormat.a4.width;
    d.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(en, en * s.boyut.height / s.boyut.width),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(m, fit: pw.BoxFit.fill),
      ),
    );
  }
  return d.save();
}

Future<void> cizimiPaylas(
  BuildContext context,
  CizimBelgesi b,
  ResimBellegi resimler, {
  required String ad,
  required int sayfa,
  File? ozgun,
}) async {
  final is_ = await altPencere<String>(
    context,
    icerik: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: PencereBasligi('Paylaş'.tr),
          ),
          MenuSatiri(
            simge: S.pdf,
            ad: ozgun == null ? 'PDF olarak'.tr : 'Çizimlerle birlikte PDF'.tr,
            onTap: () => Navigator.pop(context, 'pdf'),
          ),
          if (ozgun != null)
            MenuSatiri(
              simge: S.pdf,
              ad: 'Özgün PDF'.tr,
              onTap: () => Navigator.pop(context, 'ozgun'),
            ),
          MenuSatiri(
            simge: S.resim,
            ad: b.sayfalar.length > 1
                ? 'Bu sayfa resim olarak'.tr
                : 'Resim olarak'.tr,
            onTap: () => Navigator.pop(context, 'resim'),
          ),
        ],
      ),
    ),
  );
  if (is_ == null || !context.mounted) return;
  try {
    final yol = p.join((await paylasimKlasoru()).path, dosyaAdi(ad));
    final XFile f;
    if (is_ == 'ozgun') {
      await ozgun!.copy('$yol.pdf');
      f = XFile('$yol.pdf', mimeType: 'application/pdf');
    } else if (is_ == 'pdf') {
      await File(
        '$yol.pdf',
      ).writeAsBytes(await cizimPdf(b, resimler, baslik: ad), flush: true);
      f = XFile('$yol.pdf', mimeType: 'application/pdf');
    } else {
      final r = await kagitResmi(b.sayfalar[sayfa], resimler, en: 1820);
      final png = await r.toByteData(format: ui.ImageByteFormat.png);
      r.dispose();
      await File(
        '$yol.png',
      ).writeAsBytes(png!.buffer.asUint8List(), flush: true);
      f = XFile('$yol.png', mimeType: 'image/png');
    }
    await SharePlus.instance.share(ShareParams(files: [f], subject: ad));
  } on Object catch (e, iz) {
    debugPrint('Paylaşılamadı: $e\n$iz');
    if (context.mounted) bildir(context, 'Paylaşılamadı'.tr);
  }
}
