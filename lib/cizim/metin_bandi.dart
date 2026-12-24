import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'ogeler.dart';

/// Fosforlunun üstünden geçtiği yazı satırı: üst ve alt kenarı, kâğıt birimi.
class MetinBandi {
  const MetinBandi(this.ust, this.alt);
  final double ust;
  final double alt;

  double get orta => (ust + alt) / 2;
  double get boy => alt - ust;
}

/// Çizimdeki yazı kutusunun, [p] noktasındaki satırı. Döndürülmüş yazıda
/// satır yatay olmadığı için aranmaz.
MetinBandi? yaziBandi(Iterable<Oge> ogeler, ui.Offset p) {
  for (final o in ogeler.toList().reversed) {
    if (o is! YaziOge || o.aci.abs() > .03 || !o.yakin(p, 6)) continue;
    final satir = o.boyut * 1.3, ust = o.merkez.dy - o.boy / 2;
    final son = math.max(0, (o.boy / satir).round() - 1);
    final i = ((p.dy - ust) / satir).floor().clamp(0, son);
    return MetinBandi(ust + i * satir, ust + (i + 1) * satir);
  }
  return null;
}

final _baytlar = Expando<Future<ByteData?>>();

/// PDF sayfasının resminde [p] noktasındaki yazı satırını arar. PDF'in içinden
/// yazı okunamaz; satır, mürekkebin dolu olduğu sıralardan anlaşılır.
Future<MetinBandi?> pdfBandi(ui.Image r, ui.Size sayfa, ui.Offset p) async {
  final b = await (_baytlar[r] ??= r.toByteData());
  if (b == null) return null;
  return bantBul(b, r.width, r.height, sayfa, p);
}

MetinBandi? bantBul(ByteData b, int en, int boy, ui.Size sayfa, ui.Offset p) {
  final k = en / sayfa.width;
  int kis(double v, int ust) => v.round().clamp(0, ust);
  final x0 = kis((p.dx - 80) * k, en), x1 = kis((p.dx + 80) * k, en);
  final y0 = kis((p.dy - 45) * k, boy), y1 = kis((p.dy + 45) * k, boy);
  if (x1 - x0 < 8 || y1 - y0 < 8) return null;
  int isik(int x, int y) {
    final i = (y * en + x) * 4;
    return (b.getUint8(i) * 3 + b.getUint8(i + 1) * 6 + b.getUint8(i + 2)) ~/
        10;
  }

  // Zemin en çok görülen ton; koyu zeminli PDF'te de çalışır.
  final sayim = List.filled(16, 0);
  for (var y = y0; y < y1; y += 2) {
    for (var x = x0; x < x1; x += 2) {
      sayim[isik(x, y) >> 4]++;
    }
  }
  final zemin = sayim.indexOf(sayim.reduce(math.max)) * 16 + 8;
  final enAz = math.max(2, (x1 - x0) ~/ 120);
  bool dolu(int y) {
    var n = 0;
    for (var x = x0; x < x1; x++) {
      if ((isik(x, y) - zemin).abs() > 60 && ++n >= enAz) return true;
    }
    return false;
  }

  // Harflerin üstündeki noktalar satırdan ayrılmasın diye küçük boşluk geçer.
  final bosluk = math.max(1, (1.6 * k).round());
  final bantlar = <(int, int)>[];
  int? bas;
  var son = 0;
  for (var y = y0; y < y1; y++) {
    if (dolu(y)) {
      bas ??= y;
      son = y + 1;
    } else if (bas != null && y - son >= bosluk) {
      bantlar.add((bas, son));
      bas = null;
    }
  }
  if (bas != null) bantlar.add((bas, son));
  MetinBandi? en1;
  var uzak = 10.0;
  for (final (a, z) in bantlar) {
    final ust = a / k, alt = z / k;
    // Pencereden taşan ya da yazı olamayacak kadar ince/kalın yerler: resim,
    // çizgi, tablo kenarı.
    if (a == y0 || z == y1 || alt - ust < 4 || alt - ust > 48) continue;
    final u = p.dy < ust
        ? ust - p.dy
        : p.dy > alt
        ? p.dy - alt
        : 0.0;
    if (u < uzak) {
      uzak = u;
      en1 = MetinBandi(ust - 1.5, alt + 1.5);
    }
  }
  return en1;
}
