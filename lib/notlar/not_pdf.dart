import 'dart:ui' as ui;

import 'package:appflowy_editor/appflowy_editor.dart' hide Document, Path;
import 'package:appflowy_editor/appflowy_editor.dart' as af show Document;
import 'package:flutter/material.dart' as m;
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../dil/dil.dart';
import '../ortak/surum.dart';
import '../ortak/renkler.dart';
import '../ortak/widget_resmi.dart';
import '../veri/depo.dart';
import 'not_gorunumu.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
import 'parcalar/formul_parcasi.dart';
import 'parcalar/tablo_islemleri.dart';
import '../cizim/cizim_onizleme.dart';
import 'parcalar/cizim_parcasi.dart';
import 'parcalar/resim_parcasi.dart';
import 'parcalar/ses_parcasi.dart';

/// Tablonun hücreleri, satır satır.
List<List<Node?>> tabloHucreleri(Node t) {
  int s(Node n, String ad) => (n.attributes[ad] as num?)?.toInt() ?? 0;
  final sutun = s(t, TableBlockKeys.colsLen);
  final satir = s(t, TableBlockKeys.rowsLen);
  final l = List.generate(satir, (_) => List<Node?>.filled(sutun, null));
  for (final h in t.children) {
    final x = s(h, TableCellBlockKeys.colPosition);
    final y = s(h, TableCellBlockKeys.rowPosition);
    if (x < sutun && y < satir) l[y][x] = h;
  }
  return l;
}

/// Notu, içindeki resim, tablo ve formüllerle A4 PDF yapar.
Future<Uint8List> notPdf({
  required String baslik,
  required af.Document belge,
  required Depo depo,
}) async {
  final yazici = await _PdfYazici.hazirla(depo);
  return yazici.yaz(baslik, belge);
}

class _PdfYazici {
  _PdfYazici._(
    this.depo,
    this.duz,
    this.kalin,
    this.italik,
    this.kalinItalik,
    this.baslikF,
    this._harfler,
  );

  static Future<_PdfYazici> hazirla(Depo depo) async {
    Future<ByteData> oku(String ad) => rootBundle.load('assets/fonts/$ad.ttf');
    final duz = await oku('Inter-400');
    return _PdfYazici._(
      depo,
      pw.Font.ttf(duz),
      pw.Font.ttf(await oku('Inter-700')),
      pw.Font.ttf(await oku('InterItalic-400')),
      pw.Font.ttf(await oku('InterItalic-700')),
      pw.Font.ttf(await oku('Baloo2-700')),
      TtfParser(duz).charToGlyphIndexMap.keys.toSet(),
    );
  }

  final Depo depo;
  final pw.Font duz, kalin, italik, kalinItalik, baslikF;

  /// Yazı tipinde bulunan harfler; olmayanlar (emoji gibi) resim olur.
  final Set<int> _harfler;
  final _harfResimleri = <String, pw.MemoryImage>{};

  static const _yazi = PdfColor.fromInt(0xFF161616);
  static const _gri = PdfColor.fromInt(0xFF77777C);
  static const _cizgi = PdfColor.fromInt(0xFFC9C9CE);

  Future<Uint8List> yaz(String baslik, af.Document belge) async {
    final parcalar = <pw.Widget>[
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: await _satir(Delta()..insert(baslik), boyut: 24, font: baslikF),
      ),
      ...await _parcalar(belge.root.children, 0),
    ];
    final d = pw.Document(title: baslik, creator: uygulamaAdi)
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 52),
          maxPages: 2000,
          theme: pw.ThemeData.withFont(
            base: duz,
            bold: kalin,
            italic: italik,
            boldItalic: kalinItalik,
          ),
          footer: (c) => pw.Container(
            alignment: pw.Alignment.centerRight,
            padding: const pw.EdgeInsets.only(top: 12),
            child: pw.Text(
              '${c.pageNumber} / ${c.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: _gri),
            ),
          ),
          build: (_) => parcalar,
        ),
      );
    return d.save();
  }

  Future<List<pw.Widget>> _parcalar(Iterable<Node> l, int derinlik) async {
    final s = <pw.Widget>[];
    var sira = 0;
    for (final n in l) {
      if (n.type != NumberedListBlockKeys.type) sira = 0;
      final d = n.delta ?? Delta();
      final sol = derinlik * 20.0;
      switch (n.type) {
        case HeadingBlockKeys.type:
          final k = (n.attributes[HeadingBlockKeys.level] as num? ?? 1).toInt();
          s.add(
            _kutu(
              await _satir(
                d,
                boyut: const [18.0, 15.5, 13.5][(k - 1).clamp(0, 2)],
                font: baslikF,
              ),
              sol: sol,
              ust: 8,
            ),
          );
        case TodoListBlockKeys.type:
          final t = n.attributes[TodoListBlockKeys.checked] == true;
          s.add(await _isaretli(d, _tik(t), sol, silik: t));
        case BulletedListBlockKeys.type:
          s.add(
            await _isaretli(
              d,
              pw.Container(
                width: 4,
                height: 4,
                margin: const pw.EdgeInsets.only(left: 3, top: 6),
                decoration: const pw.BoxDecoration(
                  color: _yazi,
                  shape: pw.BoxShape.circle,
                ),
              ),
              sol,
            ),
          );
        case NumberedListBlockKeys.type:
          sira++;
          s.add(
            await _isaretli(
              d,
              pw.Text(
                '$sira.',
                style: const pw.TextStyle(fontSize: 11.5, color: _gri),
              ),
              sol,
            ),
          );
        case AcKapa.tur:
          s.add(
            await _isaretli(
              d,
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 4, left: 2),
                child: pw.CustomPaint(
                  size: const PdfPoint(7, 7),
                  painter: (c, b) => c
                    ..setFillColor(_gri)
                    ..moveTo(0, b.y)
                    ..lineTo(b.x, b.y)
                    ..lineTo(b.x / 2, 0)
                    ..fillPath(),
                ),
              ),
              sol,
            ),
          );
        case QuoteBlockKeys.type:
          s.add(
            _kutu(
              pw.Container(
                padding: const pw.EdgeInsets.only(left: 12),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    left: pw.BorderSide(color: _cizgi, width: 2.5),
                  ),
                ),
                child: await _satir(d, renk: _gri),
              ),
              sol: sol,
            ),
          );
        case BilgiKutusu.tur:
          final z = renkBul(n.attributes[BilgiKutusu.renk]);
          s.add(
            _kutu(
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: pw.BoxDecoration(
                  color: z == null
                      ? const PdfColor.fromInt(0xFFF1F1F3)
                      : _renk(m.Color.lerp(m.Colors.white, z.acikTon, .3)!),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: await _satir(d),
              ),
              sol: sol,
              ust: 4,
            ),
          );
        case DividerBlockKeys.type:
          s.add(
            _kutu(
              pw.Divider(color: _cizgi, height: 14, thickness: .8),
              sol: sol,
            ),
          );
        case FormulParcasi.tur:
          s.add(_kutu(await _formul(formulYazisi(n)), sol: sol, ust: 6));
        case SesParcasi.tur:
          s.add(
            _kutu(
              await _satir(
                Delta()..insert('{0}[Ses: {1}]'.trp(['', sesYazisi(n)])),
              ),
              sol: sol,
            ),
          );
        case CizimParcasi.tur:
          final r = await _cizim(n).onError((_, _) => null);
          if (r != null) s.add(_kutu(r, sol: sol, ust: 5));
        case ResimParcasi.tur:
          final r = await _resim(n).onError((_, _) => null);
          if (r != null) s.add(_kutu(r, sol: sol, ust: 5));
        case TableBlockKeys.type:
          s.add(_kutu(await _tablo(n), sol: sol, ust: 5));
          continue;
        default:
          if (n.delta != null) s.add(_kutu(await _satir(d), sol: sol));
      }
      s.addAll(await _parcalar(n.children, derinlik + 1));
    }
    return s;
  }

  pw.Widget _kutu(pw.Widget c, {double sol = 0, double ust = 0}) => pw.Padding(
    padding: pw.EdgeInsets.fromLTRB(sol, ust + 2.5, 0, 2.5),
    child: c,
  );

  Future<pw.Widget> _isaretli(
    Delta d,
    pw.Widget isaret,
    double sol, {
    bool silik = false,
  }) async => _kutu(
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 20,
          child: pw.Align(alignment: pw.Alignment.topLeft, child: isaret),
        ),
        pw.Expanded(child: await _satir(d, renk: silik ? _gri : null)),
      ],
    ),
    sol: sol,
  );

  pw.Widget _tik(bool tamam) => pw.Container(
    width: 11,
    height: 11,
    margin: const pw.EdgeInsets.only(top: 2.5),
    decoration: pw.BoxDecoration(
      color: tamam ? const PdfColor.fromInt(0xFF2B79EE) : null,
      border: pw.Border.all(
        color: tamam ? const PdfColor.fromInt(0xFF2B79EE) : _gri,
        width: 1,
      ),
      borderRadius: pw.BorderRadius.circular(3),
    ),
    child: tamam
        ? pw.CustomPaint(
            size: const PdfPoint(9, 9),
            painter: (c, b) => c
              ..setStrokeColor(PdfColors.white)
              ..setLineWidth(1.4)
              ..moveTo(b.x * .2, b.y * .5)
              ..lineTo(b.x * .42, b.y * .26)
              ..lineTo(b.x * .82, b.y * .76)
              ..strokePath(),
          )
        : null,
  );

  Future<pw.Widget> _tablo(Node n) async {
    final satirlar = <pw.TableRow>[];
    for (final satir in tabloHucreleri(n)) {
      final h = <pw.Widget>[];
      for (final x in satir) {
        final baslik = x != null && baslikHucresi(x);
        final z = renkBul(x?.attributes[Tablo.zemin]);
        h.add(
          pw.Container(
            color: z != null
                ? _renk(m.Color.lerp(m.Colors.white, z.acikTon, .38)!)
                : baslik
                ? const PdfColor.fromInt(0xFFF1F1F3)
                : null,
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final c in x?.children ?? const <Node>[])
                  await _satir(c.delta ?? Delta(), font: baslik ? kalin : null),
              ],
            ),
          ),
        );
      }
      satirlar.add(pw.TableRow(children: h));
    }
    return pw.Table(
      border: pw.TableBorder.all(color: _cizgi, width: .8),
      children: satirlar,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      defaultColumnWidth: const pw.FlexColumnWidth(),
    );
  }

  Future<pw.Widget?> _cizim(Node n) async {
    final r = await cizimResmi(depo, CizimParcasi.kimlik(n), 1400);
    if (r == null) return null;
    final b = await r.resim.toByteData(format: ui.ImageByteFormat.png);
    const enCokEn = 499.0, enCokBoy = 680.0;
    var en = enCokEn, boy = en * r.resim.height / r.resim.width;
    if (boy > enCokBoy) {
      en *= enCokBoy / boy;
      boy = enCokBoy;
    }
    r.resim.dispose();
    return pw.Image(
      pw.MemoryImage(b!.buffer.asUint8List()),
      width: en,
      height: boy,
    );
  }

  Future<pw.Widget?> _resim(Node n) async {
    final f = depo.dosyalar.dosya(
      n.attributes[ResimParcasi.dosya] as String? ?? '',
    );
    if (!f.existsSync()) return null;
    // Telefonun açabildiği her biçim PNG'ye çevrilir, böylece HEIC de olur.
    final kod = await ui.instantiateImageCodec(
      await f.readAsBytes(),
      targetWidth: 1400,
      allowUpscaling: false,
    );
    final kare = (await kod.getNextFrame()).image;
    final b = await kare.toByteData(format: ui.ImageByteFormat.png);
    final oran = (n.attributes[ResimParcasi.oran] as num?)?.toDouble() ?? 1;
    const enCokEn = 499.0, enCokBoy = 680.0;
    var en = enCokEn * oran.clamp(.2, 1);
    var boy = en * kare.height / kare.width;
    if (boy > enCokBoy) {
      en *= enCokBoy / boy;
      boy = enCokBoy;
    }
    kare.dispose();
    return pw.Align(
      alignment: pw.Alignment.centerLeft,
      child: pw.Image(
        pw.MemoryImage(b!.buffer.asUint8List()),
        width: en,
        height: boy,
      ),
    );
  }

  Future<pw.Widget> _formul(String yazi) async {
    final r = await widgetResmi(
      m.Padding(
        padding: const m.EdgeInsets.all(3),
        child: Math.tex(
          yazi,
          textStyle: const m.TextStyle(
            fontSize: 17,
            color: m.Color(0xFF161616),
          ),
          onErrorFallback: (_) => m.Text(
            yazi,
            style: const m.TextStyle(fontSize: 14, color: m.Color(0xFF161616)),
          ),
        ),
      ),
      oran: 4,
      enCokEn: 2000,
    );
    final k = r.en > 499 ? 499 / r.en : 1.0;
    return pw.Center(
      child: pw.Image(
        pw.MemoryImage(r.png),
        width: r.en * k,
        height: r.boy * k,
      ),
    );
  }

  Future<pw.Widget> _satir(
    Delta d, {
    double boyut = 11.5,
    pw.Font? font,
    PdfColor? renk,
  }) async {
    if (d.isEmpty) return pw.SizedBox(height: boyut * 1.35);
    final l = <pw.InlineSpan>[];
    for (final t in d.whereType<TextInsert>()) {
      final a = t.attributes ?? const {};
      final k = a[AppFlowyRichTextKeys.bold] == true;
      final i = a[AppFlowyRichTextKeys.italic] == true;
      final adres = a[AppFlowyRichTextKeys.href] as String?;
      final web = adres != null && adres.startsWith('http') ? adres : null;
      final yaziRengi = renkBul(a[AppFlowyRichTextKeys.textColor]);
      final vurgu = renkBul(a[AppFlowyRichTextKeys.backgroundColor]);
      final stil = pw.TextStyle(
        font: font ?? (k ? (i ? kalinItalik : kalin) : (i ? italik : duz)),
        fontSize: boyut,
        lineSpacing: 3.2,
        color: yaziRengi != null
            ? _renk(yaziRengi.koyuTon)
            : web != null
            ? _renk(VurguRenk.mavi.koyuTon)
            : renk ?? _yazi,
        background: vurgu == null
            ? null
            : pw.BoxDecoration(
                color: _renk(m.Color.lerp(m.Colors.white, vurgu.acikTon, .5)!),
              ),
        decoration: pw.TextDecoration.combine([
          if (a[AppFlowyRichTextKeys.underline] == true || web != null)
            pw.TextDecoration.underline,
          if (a[AppFlowyRichTextKeys.strikethrough] == true)
            pw.TextDecoration.lineThrough,
        ]),
      );
      l.addAll(await _parcala(t.text, stil, boyut, web));
    }
    return pw.RichText(
      text: pw.TextSpan(children: l),
      // Bir sayfadan uzun paragraf sonraki sayfada sürer.
      overflow: pw.TextOverflow.span,
    );
  }

  Future<List<pw.InlineSpan>> _parcala(
    String s,
    pw.TextStyle stil,
    double boyut,
    String? adres,
  ) async {
    final l = <pw.InlineSpan>[];
    final b = StringBuffer();
    void bosalt() {
      if (b.isEmpty) return;
      l.add(
        pw.TextSpan(
          text: '$b',
          style: stil,
          annotation: adres == null ? null : pw.AnnotationUrl(adres),
        ),
      );
      b.clear();
    }

    for (final h in s.characters) {
      if (h == '\n' || h.runes.every(_harfler.contains)) {
        b.write(h);
        continue;
      }
      bosalt();
      final r = _harfResimleri[h] ??= pw.MemoryImage(await _harfPng(h));
      final en = boyut * 1.2 * r.width! / r.height!;
      l.add(
        pw.WidgetSpan(
          baseline: -boyut * .24,
          child: pw.Image(r, width: en, height: boyut * 1.2),
        ),
      );
    }
    bosalt();
    return l;
  }

  /// Yazı tipimizde olmayan harfi telefonun kendi yazı tipiyle çizer.
  Future<Uint8List> _harfPng(String h) async {
    final t = m.TextPainter(
      textDirection: m.TextDirection.ltr,
      text: m.TextSpan(
        text: h,
        style: const m.TextStyle(fontSize: 64, color: m.Color(0xFF161616)),
      ),
    )..layout();
    final k = ui.PictureRecorder();
    t.paint(m.Canvas(k), m.Offset.zero);
    final r = await k.endRecording().toImage(
      t.width.ceil().clamp(1, 400),
      t.height.ceil().clamp(1, 400),
    );
    final b = await r.toByteData(format: ui.ImageByteFormat.png);
    r.dispose();
    t.dispose();
    return b!.buffer.asUint8List();
  }

  PdfColor _renk(m.Color c) => PdfColor.fromInt(c.toARGB32());
}
