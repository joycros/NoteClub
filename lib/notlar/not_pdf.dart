import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:appflowy_editor/appflowy_editor.dart' hide Document, Path;
import 'package:appflowy_editor/appflowy_editor.dart' as af show Document;
import 'package:flutter/material.dart' as m;
import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../kimlik.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import '../ortak/widget_resmi.dart';
import '../veri/depo.dart';
import 'not_gorunumu.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/bilgi_kutusu.dart';
import 'parcalar/formul_parcasi.dart';
import 'parcalar/tablo_islemleri.dart';
import '../cizim/cizim_boyaci.dart';
import '../cizim/cizim_paylas.dart';
import '../cizim/cizim_sayfalari.dart';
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

/// Notu, içindeki resim, tablo ve formüllerle PDF yapar. Paylaşırken A4,
/// yazdırırken seçilen [kagit]. [baski]: koyu kâğıttaki çizimler beyaz kâğıda
/// çevrilir, bütün sayfa mürekkebe boyanmasın.
Future<Uint8List> notPdf({
  required String baslik,
  required af.Document belge,
  required Depo depo,
  PdfPageFormat kagit = PdfPageFormat.a4,
  bool baski = false,
}) async {
  final yazici = await _PdfYazici.hazirla(depo, kagit)
    ..baski = baski;
  return yazici.yaz(baslik, belge);
}

class _PdfYazici {
  _PdfYazici._(
    this.depo,
    this.kagit,
    this.duz,
    this.kalin,
    this.italik,
    this.kalinItalik,
    this.baslikF,
    this._harfler,
  );

  static Future<_PdfYazici> hazirla(Depo depo, PdfPageFormat kagit) async {
    Future<ByteData> oku(String ad) => rootBundle.load('assets/fonts/$ad.ttf');
    final duz = await oku('Inter-400');
    return _PdfYazici._(
      depo,
      kagit,
      pw.Font.ttf(duz),
      pw.Font.ttf(await oku('Inter-700')),
      pw.Font.ttf(await oku('InterItalic-400')),
      pw.Font.ttf(await oku('InterItalic-700')),
      pw.Font.ttf(await oku('Baloo2-700')),
      TtfParser(duz).charToGlyphIndexMap.keys.toSet(),
    );
  }

  final Depo depo;
  final PdfPageFormat kagit;
  bool baski = false;
  final pw.Font duz, kalin, italik, kalinItalik, baslikF;

  /// Yazı tipinde bulunan harfler; olmayanlar (emoji gibi) resim olur.
  final Set<int> _harfler;
  final _harfResimleri = <String, pw.MemoryImage>{};

  /// Küçük kâğıtta kenar boşluğu da küçülür.
  late final _kenar = math.min(48.0, kagit.width * .081);

  /// Kenarlar çıkınca yazıya kalan yer.
  late final _govde = kagit.width - _kenar * 2;
  late final _govdeBoy = kagit.height - _kenar * 2 - 30;

  /// Resim ve çizim en çok bu kadar yer tutar.
  late final _resimBoy = _govdeBoy * .945;

  static const _yazi = PdfColor.fromInt(0xFF161616);
  static const _gri = PdfColor.fromInt(0xFF77777C);
  static const _cizgi = PdfColor.fromInt(0xFFC9C9CE);

  Future<Uint8List> yaz(String baslik, af.Document belge) async {
    final parcalar = <pw.Widget>[
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 10),
        child: await _satir(
          Delta()..insert(baslik),
          boyut: 24,
          font: baslikF,
          en: _govde,
        ),
      ),
      ...await _parcalar(belge.root.children, 0),
    ];
    final d = pw.Document(title: baslik, creator: uygulamaAdi)
      ..addPage(
        pw.MultiPage(
          pageFormat: kagit,
          margin: pw.EdgeInsets.fromLTRB(_kenar, _kenar, _kenar, _kenar + 4),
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
      final sol = derinlik * 20.0, en = _govde - sol;
      switch (n.type) {
        case HeadingBlockKeys.type:
          final k = (n.attributes[HeadingBlockKeys.level] as num? ?? 1).toInt();
          s.add(
            _kutu(
              await _satir(
                d,
                boyut: const [18.0, 15.5, 13.5][(k - 1).clamp(0, 2)],
                font: baslikF,
                en: en,
              ),
              sol: sol,
              ust: 8,
            ),
          );
        case TodoListBlockKeys.type:
          final t = n.attributes[TodoListBlockKeys.checked] == true;
          s.addAll(await _isaretli(d, _tik(t), sol, silik: t));
        case BulletedListBlockKeys.type:
          s.addAll(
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
          s.addAll(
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
          s.addAll(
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
          for (final x in _bol(d, en - 15)) {
            s.add(
              _kutu(
                pw.Container(
                  padding: _sagdan(d)
                      ? const pw.EdgeInsets.only(right: 12)
                      : const pw.EdgeInsets.only(left: 12),
                  decoration: pw.BoxDecoration(
                    border: _sagdan(d)
                        ? const pw.Border(right: _alintiCizgisi)
                        : const pw.Border(left: _alintiCizgisi),
                  ),
                  child: await _satir(x, renk: _gri, en: en - 15),
                ),
                sol: sol,
              ),
            );
          }
        case BilgiKutusu.tur:
          final z = renkBul(n.attributes[BilgiKutusu.renk]);
          for (final x in _bol(d, en - 24)) {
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
                  child: await _satir(x, en: en - 24),
                ),
                sol: sol,
                ust: 4,
              ),
            );
          }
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
                en: en,
              ),
              sol: sol,
            ),
          );
        case CizimParcasi.tur:
          for (final r in await _cizim(n, en).onError((_, _) => const [])) {
            s.add(_kutu(r, sol: sol, ust: 5));
          }
        case ResimParcasi.tur:
          final r = await _resim(n).onError((_, _) => null);
          if (r != null) s.add(_kutu(r, sol: sol, ust: 5));
        case TableBlockKeys.type:
          s.add(_kutu(await _tablo(n, en), sol: sol, ust: 5));
          continue;
        default:
          if (n.delta != null) s.add(_kutu(await _satir(d, en: en), sol: sol));
      }
      s.addAll(await _parcalar(n.children, derinlik + 1));
    }
    return s;
  }

  pw.Widget _kutu(pw.Widget c, {double sol = 0, double ust = 0}) => pw.Padding(
    padding: pw.EdgeInsets.fromLTRB(sol, ust + 2.5, 0, 2.5),
    child: c,
  );

  Future<List<pw.Widget>> _isaretli(
    Delta d,
    pw.Widget isaret,
    double sol, {
    bool silik = false,
  }) async {
    final en = _govde - sol - 20, sagdan = _sagdan(d);
    return [
      for (final (i, x) in _bol(d, en).indexed)
        _kutu(
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: _yonle(sagdan, [
              pw.SizedBox(
                width: 20,
                child: i > 0
                    ? null
                    : pw.Align(
                        alignment: sagdan
                            ? pw.Alignment.topRight
                            : pw.Alignment.topLeft,
                        child: isaret,
                      ),
              ),
              pw.Expanded(
                child: await _satir(x, renk: silik ? _gri : null, en: en),
              ),
            ]),
          ),
          sol: sol,
        ),
    ];
  }

  /// Madde, kutu ve tablo satırı iki sayfaya bölünemez; bir sayfaya sığmayacak
  /// kadar uzun yazı satır sonlarından parçalara ayrılır.
  List<Delta> _bol(Delta d, double en, {double boyut = 11.5}) {
    final s = d.toPlainText();
    if (s.length < 400 && !s.contains('\n')) return [d];
    final t = m.TextPainter(
      textDirection: m.TextDirection.ltr,
      text: m.TextSpan(
        text: s,
        style: m.TextStyle(fontFamily: arayuzYazi, fontSize: boyut),
      ),
    )..layout(maxWidth: en);
    final l = <Delta>[];
    var bas = 0, satir = 0;
    final satirlar = t.computeLineMetrics().length;
    // Yarım sayfaya sığan bölünmez.
    final cok = math.max(4, _govdeBoy * .55 ~/ (boyut * 1.56));
    if (satirlar > cok) {
      for (var i = 0; i < s.length;) {
        final son = t.getLineBoundary(m.TextPosition(offset: i)).end;
        i = son <= i ? i + 1 : son;
        // Satır sonu karakteri kendi satırında kalır.
        if (i < s.length && s[i] == '\n') i++;
        if (++satir >= cok * .75 && i < s.length) {
          l.add(d.slice(bas, i));
          bas = i;
          satir = 0;
        }
      }
    }
    t.dispose();
    return [...l, d.slice(bas)];
  }

  static const _alintiCizgisi = pw.BorderSide(color: _cizgi, width: 2.5);

  /// Satırın yönü kendi yazısından; boşsa ya da harfsizse dilden.
  bool _sagdan(Delta d) {
    final s = d.toPlainText();
    return RegExp(r'\p{L}', unicode: true).hasMatch(s)
        ? yaziYonu(s) == m.TextDirection.rtl
        : Dil.simdi.sagdan;
  }

  List<pw.Widget> _yonle(bool sagdan, List<pw.Widget> l) =>
      sagdan ? l.reversed.toList() : l;

  bool _uzun(List<Delta> l) =>
      l.length > 20 || l.fold(0, (a, d) => a + d.toPlainText().length) > 400;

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

  Future<pw.Widget> _tablo(Node n, double en) async {
    final satirlar = <pw.TableRow>[];
    for (final satir in tabloHucreleri(n)) {
      final hucreEni = en / satir.length - 13;
      // Her hücrenin yazısı, bir sayfaya sığan parçalar halinde.
      final yazilar = [
        for (final x in satir)
          [
            for (final c in x?.children ?? const <Node>[])
              ..._bol(c.delta ?? Delta(), hucreEni),
          ],
      ];
      final boy = yazilar.fold(1, (a, l) => math.max(a, l.length));
      // Kısa satırlar tek parçadır; uzunu alt alta satırlara bölünür.
      final uzun = yazilar.any((l) => l.length > 1 && _uzun(l));
      for (var p = 0; p < (uzun ? boy : 1); p++) {
        final h = <pw.Widget>[];
        for (final (i, x) in satir.indexed) {
          final baslik = x != null && baslikHucresi(x);
          final z = renkBul(x?.attributes[Tablo.zemin]);
          h.add(
            pw.Container(
              color: z != null
                  ? _renk(m.Color.lerp(m.Colors.white, z.acikTon, .38)!)
                  : baslik
                  ? const PdfColor.fromInt(0xFFF1F1F3)
                  : null,
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final c
                      in uzun ? yazilar[i].skip(p).take(1) : yazilar[i])
                    await _satir(c, font: baslik ? kalin : null, en: hucreEni),
                ],
              ),
            ),
          );
        }
        satirlar.add(pw.TableRow(children: _yonle(Dil.simdi.sagdan, h)));
      }
    }
    return pw.Table(
      border: pw.TableBorder.all(color: _cizgi, width: .8),
      children: satirlar,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      defaultColumnWidth: const pw.FlexColumnWidth(),
    );
  }

  /// Kâğıtta kaydırılamaz: çizimin bütün kâğıtları alt alta gelir, açıklama
  /// sonuncunun altındadır. Yan yana iki çizim kâğıtta da yan yanadır.
  Future<List<pw.Widget>> _cizim(Node n, double en) async {
    const ara = 12.0;
    final l = CizimParcasi.hepsi(n);
    final kutuEni = l.length == 1 ? en * l.first.oran : (en - ara) / 2;
    final sutunlar = [
      for (final c in l)
        await _cizimKagitlari(c, kutuEni).onError((_, _) => const []),
    ];
    if (l.length == 1) {
      return [for (final w in sutunlar.first) pw.Center(child: w)];
    }
    final cok = sutunlar.fold(0, (a, s) => math.max(a, s.length));
    return [
      for (var i = 0; i < cok; i++)
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: _yonle(Dil.simdi.sagdan, [
            for (final (x, s) in sutunlar.indexed) ...[
              if (x > 0) pw.SizedBox(width: ara),
              pw.Expanded(
                child: pw.Center(child: i < s.length ? s[i] : pw.SizedBox()),
              ),
            ],
          ]),
        ),
    ];
  }

  Future<List<pw.Widget>> _cizimKagitlari(NotCizimi c, double kutuEni) async {
    final l = await cizimKagitlari(depo, c.kimlik);
    if (l == null) return const [];
    final bellek = ResimBellegi(depo.dosyalar);
    final resimler = <pw.Widget>[];
    // Açıklama, kâğıtla aynı sayfada kalsın diye yeri baştan ayrılır.
    final yazi = c.aciklama.isEmpty
        ? null
        : pw.Container(
            width: kutuEni,
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.only(top: 5),
            child: await _satir(
              Delta()..insert(c.aciklama),
              en: kutuEni,
              boyut: 9.5,
              renk: _gri,
              ortada: true,
            ),
          );
    final enCokBoy =
        _resimBoy -
        (yazi == null
            ? 0
            : 20 + 14.0 * (c.aciklama.length * 5.5 / kutuEni).ceil());
    try {
      for (final (i, k) in l.indexed) {
        final oran = k.boyut.height / k.boyut.width;
        var en = kutuEni, boy = en * oran;
        if (boy > enCokBoy) {
          en *= enCokBoy / boy;
          boy = enCokBoy;
        }
        // 220 nokta/inçe yakın: baskıda net, dosya küçük kalır.
        final r = await kagitResmi(
          baski && k.arka == null ? baskiHali(k, desen: true) : k,
          bellek,
          zemin: baski ? const m.Color(0xFFFFFFFF) : null,
          en: math.min(math.max(200, en * 3), 8000 / oran),
        );
        final b = await r.toByteData(format: ui.ImageByteFormat.png);
        r.dispose();
        final resim = pw.Container(
          foregroundDecoration: pw.BoxDecoration(
            border: pw.Border.all(color: _cizgi, width: .6),
          ),
          child: pw.Image(
            pw.MemoryImage(b!.buffer.asUint8List()),
            width: en,
            height: boy,
            fit: pw.BoxFit.fill,
          ),
        );
        resimler.add(
          yazi == null || i < l.length - 1
              ? resim
              : pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [resim, yazi],
                ),
        );
      }
    } finally {
      bellek.dispose();
    }
    return resimler;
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
    final enCokEn = _govde, enCokBoy = _resimBoy;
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
    final k = r.en > _govde ? _govde / r.en : 1.0;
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
    required double en,
    double boyut = 11.5,
    pw.Font? font,
    PdfColor? renk,
    bool ortada = false,
  }) async {
    if (d.isEmpty) return pw.SizedBox(height: boyut * 1.35);
    if (_yabanciYazi(d.toPlainText())) {
      return _resimSatirlari(d, en, boyut, font, renk ?? _yazi, ortada: ortada);
    }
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
      textAlign: ortada ? pw.TextAlign.center : null,
      text: pw.TextSpan(children: l),
      // Bir sayfadan uzun paragraf sonraki sayfada sürer.
      overflow: pw.TextOverflow.span,
    );
  }

  /// Yazı tipimizde bulunmayan bir alfabeyle mi yazılmış?
  bool _yabanciYazi(String s) => s.runes.any(
    (r) =>
        !_harfler.contains(r) &&
        _harfYaDaIsaret.hasMatch(String.fromCharCode(r)),
  );
  static final _harfYaDaIsaret = RegExp(r'[\p{L}\p{M}]', unicode: true);

  /// Arapça, Hintçe, Tayca gibi yazılarda harfler birbirine bağlanır ya da üst
  /// üste biner; PDF bunu yapamaz. Satırları telefon kendi yazı tipiyle dizer,
  /// her satır ayrı resim olur, böylece uzun paragraf sayfalara bölünür.
  Future<pw.Widget> _resimSatirlari(
    Delta d,
    double en,
    double boyut,
    pw.Font? font,
    PdfColor renk, {
    bool ortada = false,
  }) async {
    const kat = 4.0;
    final baslik = font == baslikF, sagdan = _sagdan(d);
    m.TextStyle stil(Attributes a) {
      final adres = a[AppFlowyRichTextKeys.href] as String?;
      final web = adres != null && adres.startsWith('http');
      final yaziRengi = renkBul(a[AppFlowyRichTextKeys.textColor]);
      final vurgu = renkBul(a[AppFlowyRichTextKeys.backgroundColor]);
      return m.TextStyle(
        fontFamily: baslik ? baslikYazi : arayuzYazi,
        fontSize: boyut,
        height: 1.55,
        fontWeight:
            baslik || font == kalin || a[AppFlowyRichTextKeys.bold] == true
            ? m.FontWeight.w700
            : null,
        fontStyle: a[AppFlowyRichTextKeys.italic] == true
            ? m.FontStyle.italic
            : null,
        color:
            yaziRengi?.koyuTon ??
            (web ? VurguRenk.mavi.koyuTon : m.Color(renk.toInt())),
        backgroundColor: vurgu == null
            ? null
            : m.Color.lerp(m.Colors.white, vurgu.acikTon, .5),
        decoration: m.TextDecoration.combine([
          if (a[AppFlowyRichTextKeys.underline] == true || web)
            m.TextDecoration.underline,
          if (a[AppFlowyRichTextKeys.strikethrough] == true)
            m.TextDecoration.lineThrough,
        ]),
      );
    }

    final t = m.TextPainter(
      textDirection: sagdan ? m.TextDirection.rtl : m.TextDirection.ltr,
      locale: Dil.simdi.yer,
      textAlign: ortada ? m.TextAlign.center : m.TextAlign.start,
      text: m.TextSpan(
        children: [
          for (final x in d.whereType<TextInsert>())
            m.TextSpan(text: x.text, style: stil(x.attributes ?? const {})),
        ],
      ),
    )..layout(minWidth: en, maxWidth: en);
    final l = <pw.Widget>[];
    var ust = 0.0;
    for (final s in t.computeLineMetrics()) {
      final k = ui.PictureRecorder();
      final c = m.Canvas(k)
        ..scale(kat)
        ..clipRect(m.Rect.fromLTWH(0, 0, en, s.height))
        ..translate(0, -ust);
      t.paint(c, m.Offset.zero);
      final r = await k.endRecording().toImage(
        (en * kat).ceil(),
        (s.height * kat).ceil(),
      );
      final b = await r.toByteData(format: ui.ImageByteFormat.png);
      r.dispose();
      l.add(
        pw.Image(
          pw.MemoryImage(b!.buffer.asUint8List()),
          width: en,
          height: s.height,
          fit: pw.BoxFit.fill,
        ),
      );
      ust += s.height;
    }
    t.dispose();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: l,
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
