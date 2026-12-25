import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../kimlik.dart';
import '../dil/dil.dart';
import '../notlar/not_paylas.dart';
import '../ortak/pencere.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/yazdir.dart';
import '../veri/depo.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'kagit.dart';
import 'murekkep.dart';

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

/// Kâğıda basılacak hali: zemin beyaz olur, koyu kâğıttaki açık mürekkepler
/// koyulaşır. [desen] kapalıysa kâğıdın çizgileri de basılmaz.
CizimSayfa _baskiHali(CizimSayfa s, {required bool desen}) => s.degistir(
  kagit: s.kagit.degistir(
    renk: KagitRengi.beyaz,
    desen: desen ? null : KagitDeseni.duz,
  ),
);

/// Çizimi [kagit]a, her sayfası bir kâğıda gelecek şekilde yerleştirir.
Future<Uint8List> cizimBaskisi(
  List<CizimSayfa> sayfalar,
  ResimBellegi resimler,
  PdfPageFormat kagit, {
  required String baslik,
  required bool desen,
}) async {
  final d = pw.Document(title: baslik, creator: uygulamaAdi);
  for (final s in sayfalar) {
    final r = await kagitResmi(
      s.arka == null ? _baskiHali(s, desen: desen) : s,
      resimler,
      en: 1820,
      // Ekrandaki beyaz kâğıt hafif kırıktır; yazıcı onu nokta nokta basar.
      zemin: const Color(0xFFFFFFFF),
    );
    final png = await r.toByteData(format: ui.ImageByteFormat.png);
    r.dispose();
    final m = pw.MemoryImage(png!.buffer.asUint8List());
    final yer = kagidaSigdir(kagit, s.boyut.width, s.boyut.height);
    d.addPage(
      pw.Page(
        pageFormat: kagit,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Stack(
          children: [
            pw.Positioned(
              left: yer.left,
              top: yer.bottom,
              child: pw.Image(
                m,
                width: yer.width,
                height: yer.height,
                fit: pw.BoxFit.fill,
              ),
            ),
          ],
        ),
      ),
    );
  }
  return d.save();
}

/// Son seçim: kâğıdın deseni de yazdırılsın mı?
const yazdirDeseni = 'yazdir_desen';

/// Çizimi ya da üstüne yazılmış PDF'i telefonun yazdırma ekranına verir.
Future<void> cizimiYazdir(
  BuildContext context,
  CizimBelgesi b,
  ResimBellegi resimler, {
  required String ad,
}) async {
  final l = paylasilacaklar(b);
  final desenli = l.any(
    (s) => s.arka == null && s.kagit.desen != KagitDeseni.duz,
  );
  var desen = true;
  if (desenli) {
    final depo = context.depoOku;
    final secilen = await altPencere<bool>(
      context,
      icerik: (_) => _BaskiSecenegi(depo.ayar(yazdirDeseni) != 'hayir'),
    );
    if (secilen == null || !context.mounted) return;
    desen = secilen;
    await depo.ayarYaz(yazdirDeseni, desen ? 'evet' : 'hayir');
    if (!context.mounted) return;
  }
  // Desenli boş kâğıt yazdırılabilir; düz boş kâğıtta basılacak bir şey yok.
  if (l.every((s) => s.bos && s.arka == null) && !(desenli && desen)) {
    return bildir(context, 'Yazdırılacak bir şey yok'.tr);
  }
  await yazdir(
    context,
    ad: dosyaAdi(ad),
    uret: (k) => cizimBaskisi(l, resimler, k, baslik: ad, desen: desen),
    paylas: () async {
      final f = File(
        p.join((await paylasimKlasoru()).path, '${dosyaAdi(ad)}.pdf'),
      );
      await f.writeAsBytes(
        await cizimPdf(b, resimler, baslik: ad),
        flush: true,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: 'application/pdf')],
          subject: ad,
        ),
      );
    },
  );
}

class _BaskiSecenegi extends StatefulWidget {
  const _BaskiSecenegi(this.desen);
  final bool desen;

  @override
  State<_BaskiSecenegi> createState() => _BaskiSecenegiState();
}

class _BaskiSecenegiState extends State<_BaskiSecenegi> {
  late bool _desen = widget.desen;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PencereBasligi('Yazdır'.tr),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
                child: Text(
                  'Kâğıt desenini de yazdır'.tr,
                  style: TextStyle(fontSize: 16, color: context.renk.yazi),
                ),
              ),
            ),
            Anahtar(
              acik: _desen,
              etiket: 'Kâğıt desenini de yazdır'.tr,
              onDegis: (x) => setState(() => _desen = x),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AnaDugme('Yazdır'.tr, onTap: () => Navigator.pop(context, _desen)),
      ],
    ),
  );
}
