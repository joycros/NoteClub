import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../dil/dil.dart';
import '../ortak/pencere.dart';
import '../ortak/simgeler.dart';
import '../ortak/yazdir.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'not_icerigi.dart';
import 'not_pdf.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
import 'parcalar/cizim_parcasi.dart';
import 'parcalar/formul_parcasi.dart';
import 'parcalar/resim_parcasi.dart';
import 'parcalar/ses_parcasi.dart';

/// Notu düz yazı olarak yazar: kutucuklar, maddeler ve tablo okunur kalır.
String belgeMetni(Document d) {
  final b = <String>[];
  void gez(Iterable<Node> l, int derinlik) {
    var sira = 0;
    for (final n in l) {
      final bosluk = '  ' * derinlik;
      final yazi = n.delta?.toPlainText() ?? '';
      if (n.type != NumberedListBlockKeys.type) sira = 0;
      switch (n.type) {
        case TodoListBlockKeys.type:
          final t = n.attributes[TodoListBlockKeys.checked] == true;
          b.add('$bosluk${t ? '☑' : '☐'} $yazi');
        case BulletedListBlockKeys.type:
          b.add('$bosluk• $yazi');
        case NumberedListBlockKeys.type:
          b.add('$bosluk${++sira}. $yazi');
        case QuoteBlockKeys.type:
          b.add('$bosluk“$yazi”');
        case HeadingBlockKeys.type:
          b.addAll([if (b.isNotEmpty) '', '$bosluk$yazi']);
        case AcKapa.tur:
          b.add('$bosluk▸ $yazi');
        case BilgiKutusu.tur:
          b.add('$boslukⓘ ${yazi.replaceAll('\n', '\n$bosluk  ')}');
        case DividerBlockKeys.type:
          b.add('$bosluk———');
        case ResimParcasi.tur:
          b.add('{0}[Resim]'.trp([bosluk]));
        case SesParcasi.tur:
          b.add('{0}[Ses: {1}]'.trp([bosluk, sesYazisi(n)]));
        case CizimParcasi.tur:
          for (final c in CizimParcasi.hepsi(n)) {
            final a = c.aciklama;
            b.add('{0}[Çizim]'.trp([bosluk]) + (a.isEmpty ? '' : ' $a'));
          }
        case FormulParcasi.tur:
          b.add('$bosluk${formulYazisi(n)}');
        case TableBlockKeys.type:
          for (final satir in tabloHucreleri(n)) {
            b.add(
              bosluk +
                  satir
                      .map(
                        (h) => (h?.children ?? const <Node>[])
                            .map((c) => c.delta?.toPlainText() ?? '')
                            .join(' ')
                            .replaceAll('\n', ' '),
                      )
                      .join('\t'),
            );
          }
          continue;
        default:
          b.add('$bosluk$yazi');
      }
      gez(n.children, derinlik + 1);
    }
  }

  gez(d.root.children, 0);
  return b.join('\n').trim();
}

/// Paylaşılacak dosyaya, içinde yasak harf olmayan okunur bir ad verir.
String dosyaAdi(String ad) {
  final s = ad
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final kisa = String.fromCharCodes(s.runes.take(60)).trim();
  return kisa.isEmpty || kisa.startsWith('.') ? 'Not'.tr : kisa;
}

/// Paylaşma ekranı için geçici klasör; her seferinde öncekiler silinir.
Future<Directory> paylasimKlasoru() async {
  final k = Directory(p.join((await getTemporaryDirectory()).path, 'paylas'));
  if (k.existsSync()) await k.delete(recursive: true);
  return k.create(recursive: true);
}

Future<void> notuPaylas(BuildContext context, Sayfa s) async {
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
            ad: 'PDF olarak'.tr,
            onTap: () => Navigator.pop(context, 'pdf'),
          ),
          MenuSatiri(
            simge: S.notKagidi,
            ad: 'Yazı olarak'.tr,
            onTap: () => Navigator.pop(context, 'yazi'),
          ),
        ],
      ),
    ),
  );
  if (is_ == null || !context.mounted) return;
  final depo = context.depoOku;
  try {
    final d = belgeOku(await depo.icerikOku(s.id));
    if (is_ == 'yazi') {
      final metin = [
        if (s.baslik.isNotEmpty) s.baslik,
        belgeMetni(d),
      ].join('\n\n').trim();
      if (metin.isEmpty) {
        if (context.mounted) {
          bildir(context, 'Not boş, paylaşılacak yazı yok'.tr);
        }
        return;
      }
      await SharePlus.instance.share(
        ShareParams(text: metin, subject: s.gorunenAd),
      );
      return;
    }
    await _pdfPaylas(depo, s, d);
  } on Object catch (e, iz) {
    debugPrint('Paylaşılamadı: $e\n$iz');
    if (context.mounted) bildir(context, 'Paylaşılamadı'.tr);
  }
}

Future<void> _pdfPaylas(Depo depo, Sayfa s, Document d) async {
  final b = await notPdf(baslik: s.gorunenAd, belge: d, depo: depo);
  final f = File(
    p.join((await paylasimKlasoru()).path, '${dosyaAdi(s.gorunenAd)}.pdf'),
  );
  await f.writeAsBytes(b, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(f.path, mimeType: 'application/pdf')],
      subject: s.gorunenAd,
    ),
  );
}

/// Notu telefonun yazdırma ekranına verir; kâğıt boyu orada seçilir.
Future<void> notuYazdir(BuildContext context, Sayfa s) async {
  final depo = context.depoOku;
  final Document d;
  try {
    d = belgeOku(await depo.icerikOku(s.id));
  } on Object catch (e) {
    debugPrint('Yazdırılacak not okunamadı: $e');
    if (context.mounted) bildir(context, 'Yazdırma ekranı açılamadı'.tr);
    return;
  }
  if (!context.mounted) return;
  final bos = d.root.children.every(
    (n) => n.children.isEmpty && n.delta != null && n.delta!.isEmpty,
  );
  if (s.baslik.trim().isEmpty && bos) {
    return bildir(context, 'Yazdırılacak bir şey yok'.tr);
  }
  await yazdir(
    context,
    ad: dosyaAdi(s.gorunenAd),
    uret: (k) => notPdf(
      baslik: s.gorunenAd,
      belge: d,
      depo: depo,
      kagit: k,
      baski: true,
    ),
    paylas: () => _pdfPaylas(depo, s, d),
  );
}
