import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as resim;

import '../dil/dil.dart';
import 'kenar_bul.dart';

enum TaramaHali {
  belge('Belge'),
  ozgun('Özgün'),
  siyahBeyaz('Siyah beyaz');

  const TaramaHali(this._ad);
  final String _ad;
  String get ad => _ad.tr;
}

/// Dört köşeyi düz dikdörtgene taşıyan 3x3 dönüşüm; satır satır 9 sayı.
List<double> donusumBul(List<ui.Offset> k, List<ui.Offset> h) {
  final a = List.generate(8, (_) => List.filled(9, 0.0));
  for (var i = 0; i < 4; i++) {
    final x = k[i].dx, y = k[i].dy, u = h[i].dx, v = h[i].dy;
    a[i * 2] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u];
    a[i * 2 + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v];
  }
  for (var s = 0; s < 8; s++) {
    var p = s;
    for (var i = s + 1; i < 8; i++) {
      if (a[i][s].abs() > a[p][s].abs()) p = i;
    }
    final t = a[s];
    a[s] = a[p];
    a[p] = t;
    final b = a[s][s];
    if (b.abs() < 1e-12) throw StateError('Köşeler düz değil');
    for (var j = s; j < 9; j++) {
      a[s][j] /= b;
    }
    for (var i = 0; i < 8; i++) {
      if (i == s) continue;
      final f = a[i][s];
      if (f == 0) continue;
      for (var j = s; j < 9; j++) {
        a[i][j] -= f * a[s][j];
      }
    }
  }
  return [for (final r in a) r[8], 1];
}

/// Belgenin düzelince kaplayacağı boyut. A4'e çok yakınsa tam A4 oranı olur.
ui.Size duzBoyut(List<ui.Offset> k, {double enCok = 2300}) {
  double u(int a, int b) => (k[a] - k[b]).distance;
  var en = math.max(u(0, 1), u(3, 2)), boy = math.max(u(0, 3), u(1, 2));
  const a4 = 1.41421;
  final o = boy / en;
  if ((o / a4 - 1).abs() < .09) boy = en * a4;
  if ((o * a4 - 1).abs() < .09) boy = en / a4;
  final kat = math.min(1.0, enCok / math.max(en, boy));
  en *= kat;
  boy *= kat;
  return ui.Size(
    math.max(8, en.roundToDouble()),
    math.max(8, boy.roundToDouble()),
  );
}

/// Seçilen dörtgeni düz bir sayfaya çevirir.
Future<ui.Image> duzelt(ui.Image r, Dortgen d) async {
  final k = [for (final p in d.k) ui.Offset(p.dx * r.width, p.dy * r.height)];
  final b = duzBoyut(k);
  final m = donusumBul(k, [
    ui.Offset.zero,
    ui.Offset(b.width, 0),
    ui.Offset(b.width, b.height),
    ui.Offset(0, b.height),
  ]);
  final c = ui.PictureRecorder();
  ui.Canvas(c)
    ..clipRect(ui.Offset.zero & b)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
    ..transform(
      Float64List.fromList([
        m[0], m[3], 0, m[6], //
        m[1], m[4], 0, m[7], //
        0, 0, 1, 0, //
        m[2], m[5], 0, m[8],
      ]),
    )
    ..drawImage(
      r,
      ui.Offset.zero,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  final p = c.endRecording();
  try {
    return await p.toImage(b.width.round(), b.height.round());
  } finally {
    p.dispose();
  }
}

typedef HamResim = ({Uint8List veri, int en, int boy});

/// Taranmış sayfayı seçilen hale getirip JPEG yapar.
Future<Uint8List> taramaJpeg(ui.Image r, TaramaHali hal) async {
  final v = (await r.toByteData())!.buffer.asUint8List();
  return compute(_isle, (r: (veri: v, en: r.width, boy: r.height), hal: hal));
}

Uint8List _isle(({HamResim r, TaramaHali hal}) g) {
  final v = Uint8List.fromList(g.r.veri);
  if (g.hal != TaramaHali.ozgun) {
    belgeTemizle(
      v,
      g.r.en,
      g.r.boy,
      siyahBeyaz: g.hal == TaramaHali.siyahBeyaz,
    );
  }
  return resim.encodeJpg(
    resim.Image.fromBytes(
      width: g.r.en,
      height: g.r.boy,
      bytes: v.buffer,
      numChannels: 4,
    ),
    quality: 86,
  );
}

/// Gölgeyi ve sarılığı alır: her noktanın çevresindeki kâğıt rengi bulunur ve
/// o renk beyaza çekilir. Kalem renkleri kalır.
void belgeTemizle(Uint8List v, int en, int boy, {required bool siyahBeyaz}) {
  // Kâğıt rengi 1/24 küçüklükteki karelerin parlak noktalarından okunur.
  final kare = math.max(12, math.max(en, boy) ~/ 64);
  final ke = (en / kare).ceil(), kb = (boy / kare).ceil();
  final kagit = [for (var c = 0; c < 3; c++) Float32List(ke * kb)];
  final sayim = List.generate(3, (_) => Int32List(256));
  for (var ky = 0; ky < kb; ky++) {
    for (var kx = 0; kx < ke; kx++) {
      for (final s in sayim) {
        s.fillRange(0, 256, 0);
      }
      var n = 0;
      final y1 = math.min(boy, (ky + 1) * kare);
      final x1 = math.min(en, (kx + 1) * kare);
      for (var y = ky * kare; y < y1; y += 2) {
        for (var x = kx * kare; x < x1; x += 2) {
          final i = (y * en + x) * 4;
          for (var c = 0; c < 3; c++) {
            sayim[c][v[i + c]]++;
          }
          n++;
        }
      }
      for (var c = 0; c < 3; c++) {
        var t = 0, d = 255;
        while (d > 0 && t + sayim[c][d] < n * .2) {
          t += sayim[c][d--];
        }
        kagit[c][ky * ke + kx] = d.toDouble();
      }
    }
  }
  // Koyu resim ya da şekil olan yerler kâğıt sanılmasın: komşuların parlağı
  // alınır, sonra yumuşatılır.
  for (var c = 0; c < 3; c++) {
    kagit[c] = _yay(kagit[c], ke, kb, enParlak: true);
    kagit[c] = _yay(kagit[c], ke, kb, enParlak: true);
    kagit[c] = _yay(kagit[c], ke, kb, enParlak: false);
    kagit[c] = _yay(kagit[c], ke, kb, enParlak: false);
  }
  for (var y = 0; y < boy; y++) {
    final fy = ((y + .5) / kare - .5).clamp(0.0, kb - 1.0);
    final y0 = fy.floor(), y1 = math.min(kb - 1, y0 + 1);
    final ty = fy - y0;
    for (var x = 0; x < en; x++) {
      final fx = ((x + .5) / kare - .5).clamp(0.0, ke - 1.0);
      final x0 = fx.floor(), x1 = math.min(ke - 1, x0 + 1);
      final tx = fx - x0;
      final i = (y * en + x) * 4;
      var gri = 0.0;
      for (var c = 0; c < 3; c++) {
        final k = kagit[c];
        final p =
            (k[y0 * ke + x0] * (1 - tx) + k[y0 * ke + x1] * tx) * (1 - ty) +
            (k[y1 * ke + x0] * (1 - tx) + k[y1 * ke + x1] * tx) * ty;
        var o = v[i + c] / math.max(40, p);
        // Kâğıt tam beyaza, yazı biraz daha koyuya çekilir.
        o = ((o - .12) / .8).clamp(0, 1);
        v[i + c] = (o * 255).round();
        gri += o * const [.299, .587, .114][c];
      }
      if (siyahBeyaz) {
        final o = ((gri - .52) * 5 + .5).clamp(0.0, 1.0);
        v[i] = v[i + 1] = v[i + 2] = (o * 255).round();
      }
    }
  }
}

Float32List _yay(Float32List k, int en, int boy, {required bool enParlak}) {
  final y = Float32List(k.length);
  for (var j = 0; j < boy; j++) {
    for (var i = 0; i < en; i++) {
      var t = 0.0, n = 0, m = 0.0;
      for (var b = math.max(0, j - 1); b <= math.min(boy - 1, j + 1); b++) {
        for (var a = math.max(0, i - 1); a <= math.min(en - 1, i + 1); a++) {
          final d = k[b * en + a];
          t += d;
          n++;
          if (d > m) m = d;
        }
      }
      y[j * en + i] = enParlak ? m : t / n;
    }
  }
  return y;
}

/// Resmi kenar aramak için griye çevirir.
Future<GriResim> griYap(ui.Image r, {int enCok = 480}) async {
  final k = math.min(1.0, enCok / math.max(r.width, r.height));
  final en = (r.width * k).round(), boy = (r.height * k).round();
  final c = ui.PictureRecorder();
  ui.Canvas(c).drawImageRect(
    r,
    ui.Offset.zero & ui.Size(r.width.toDouble(), r.height.toDouble()),
    ui.Offset.zero & ui.Size(en.toDouble(), boy.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final p = c.endRecording();
  final kucuk = await p.toImage(en, boy);
  p.dispose();
  final v = (await kucuk.toByteData())!.buffer.asUint8List();
  kucuk.dispose();
  final g = Uint8List(en * boy);
  for (var i = 0; i < g.length; i++) {
    g[i] = (v[i * 4] * 77 + v[i * 4 + 1] * 150 + v[i * 4 + 2] * 29) >> 8;
  }
  return GriResim(en, boy, g);
}
