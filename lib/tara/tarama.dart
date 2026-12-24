import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ortak/surum.dart';
import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/bicim.dart';
import '../ortak/hata.dart';
import '../ortak/pencere.dart';
import '../pdf/pdf_ekle.dart';
import '../pdf/pdf_motoru.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';
import 'tara_sayfasi.dart';

/// Düzeltilmiş tek sayfa; geçici klasörde JPEG olarak durur.
typedef TarananSayfa = ({File dosya, int en, int boy});

/// Taramanın geçici klasörü. Yarım kalan eski taramalar silinir.
Future<Directory> taramaKlasoru() async {
  final k = Directory(p.join((await getTemporaryDirectory()).path, 'tarama'));
  if (k.existsSync()) await k.delete(recursive: true);
  return k.create(recursive: true);
}

String geciciAd() => '${yeniKimlik()}.jpg';

/// Büyük fotoğraf belleği doldurmasın diye en çok [enCok] noktaya küçülterek
/// açar; fotoğrafın yönü düzeltilir.
Future<ui.Image> fotografAc(File f, {int enCok = 2900}) async {
  final b = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes());
  final k = await ui.instantiateImageCodecWithSize(
    b,
    getTargetSize: (en, boy) {
      final n = en > boy ? en : boy;
      if (n <= enCok) return ui.TargetImageSize(width: en, height: boy);
      return en > boy
          ? const ui.TargetImageSize(width: 2900)
          : const ui.TargetImageSize(height: 2900);
    },
  );
  final r = (await k.getNextFrame()).image;
  k.dispose();
  return r;
}

/// Taranan sayfaları tek PDF yapar.
Future<File> taramaPdf(List<TarananSayfa> l, Directory k, String baslik) async {
  final d = pw.Document(title: baslik, creator: uygulamaAdi);
  for (final s in l) {
    final o = s.boy / s.en;
    // Dik sayfa A4 eninde, yatık sayfa A4 boyunda olur.
    final en = o >= 1 ? PdfPageFormat.a4.width : PdfPageFormat.a4.height;
    final m = pw.MemoryImage(await s.dosya.readAsBytes());
    d.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(en, en * o),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(m, fit: pw.BoxFit.fill),
      ),
    );
  }
  final f = File(p.join(k.path, '${yeniKimlik()}.pdf'));
  return f.writeAsBytes(await d.save(), flush: true);
}

/// + menüsünden: tarar, sonuçla yeni PDF sayfası açar.
Future<void> taramaSayfasiAc(BuildContext context, {String? klasorId}) async {
  final depo = context.depoOku, yol = Navigator.of(context);
  final l = await yol.push(TaraSayfasi.yol());
  if (l == null || l.isEmpty) return;
  final t = DateTime.now();
  final ad = 'Tarama, {0}'.trp([gunAyYazisi(t)]);
  try {
    final f = await taramaPdf(l, l.first.dosya.parent, ad);
    final s = await pdfSayfasiYap(depo, f, baslik: ad, klasorId: klasorId);
    if (context.mounted) await sayfaAc(context, s.id, yeni: true);
  } on Object catch (e) {
    debugPrint('Tarama yazılamadı: $e');
    if (!context.mounted) return;
    bildir(
      context,
      kayitHatasi(e)
          ? kayitHatasiYazisi
          : e is PdfHatasi
          ? e.yazi
          : 'Tarama yazılamadı'.tr,
    );
  }
}
