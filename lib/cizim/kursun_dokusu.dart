import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Kâğıdın pütürü. Kurşun, kâğıdın yüksek yerlerine tutunur, çukurlarda
/// boşluk kalır; doku kâğıda aittir, çizgiyle birlikte dönmez.
abstract final class KursunDokusu {
  static const _boy = 384;

  /// Bir kâğıt birimine düşen doku noktası.
  static const _siklik = 4.0;
  static const _enCok = 12;

  static final _hazir = <int, ImageShader>{};
  static final _bekleyen = <int, List<VoidCallback>>{};
  static Future<Float32List>? _tane;

  /// Yeni bir renk hazır olunca değişir; paneldeki örnekler bunu izler.
  static final degisti = ValueNotifier(0);

  /// [renk] için doku; daha hazır değilse boş döner, bitince [hazir] çağrılır.
  static ImageShader? al(Color renk, VoidCallback hazir) {
    final r = renk.toARGB32() | 0xFF000000;
    final s = _hazir.remove(r);
    // Son kullanılan sona geçer; dolunca baştaki atılır.
    if (s != null) return _hazir[r] = s;
    final b = _bekleyen[r];
    if (b != null) {
      if (!b.contains(hazir)) b.add(hazir);
      return null;
    }
    _bekleyen[r] = [hazir];
    unawaited(_uret(r));
    return null;
  }

  static Future<void> yukle(Color renk) {
    final c = Completer<void>();
    if (al(renk, c.complete) != null) return Future.value();
    return c.future;
  }

  static Future<void> _uret(int r) async {
    try {
      // Bir kez hesaplanır, ekranı bekletmesin diye ayrı işlemcide.
      final t = await (_tane ??= Isolate.run(() => taneler(_boy)));
      final b = Uint8List(_boy * _boy * 4);
      final k = r >> 16 & 255, y = r >> 8 & 255, m = r & 255;
      for (var i = 0; i < t.length; i++) {
        final a = t[i];
        b[i * 4] = (k * a).round();
        b[i * 4 + 1] = (y * a).round();
        b[i * 4 + 2] = (m * a).round();
        b[i * 4 + 3] = (255 * a).round();
      }
      final d = await ImmutableBuffer.fromUint8List(b);
      final o = ImageDescriptor.raw(
        d,
        width: _boy,
        height: _boy,
        pixelFormat: PixelFormat.rgba8888,
      );
      final kod = await o.instantiateCodec();
      final resim = (await kod.getNextFrame()).image;
      kod.dispose();
      o.dispose();
      d.dispose();
      const s = 1 / _siklik;
      _hazir[r] = ImageShader(
        resim,
        TileMode.repeated,
        TileMode.repeated,
        Float64List.fromList([
          s, 0, 0, 0, //
          0, s, 0, 0, //
          0, 0, 1, 0, //
          0, 0, 0, 1,
        ]),
        filterQuality: FilterQuality.medium,
      );
      if (_hazir.length > _enCok) _hazir.remove(_hazir.keys.first);
    } on Object catch (e) {
      // Dokusuz da yazılır: kurşun düz renkle görünür.
      debugPrint('Kurşun dokusu hazırlanamadı: $e');
      _tane = null;
    } finally {
      for (final f in _bekleyen.remove(r) ?? const <VoidCallback>[]) {
        f();
      }
      degisti.value++;
    }
  }

  /// Kenarları birleşen, hep aynı çıkan pütür: 0 çukur, 1 tepe.
  static Float32List taneler(int n) {
    final ince = _gurultu(n, n * 5 ~/ 12, 11), orta = _gurultu(n, n ~/ 8, 23);
    final iri = _gurultu(n, n ~/ 32, 37);
    final l = Float32List(n * n);
    for (var i = 0; i < l.length; i++) {
      final v = ince[i] * .68 + orta[i] * .22 + iri[i] * .1;
      final t = ((v - .28) / .42).clamp(0.0, 1.0);
      l[i] = .3 + .7 * t * t * (3 - 2 * t);
    }
    return l;
  }

  static Float32List _gurultu(int n, int hucre, int tohum) {
    final s = math.Random(tohum);
    final k = Float32List(hucre * hucre);
    for (var i = 0; i < k.length; i++) {
      k[i] = s.nextDouble();
    }
    final l = Float32List(n * n);
    for (var y = 0; y < n; y++) {
      final v = y * hucre / n, y0 = v.floor(), ty = v - y0;
      final wy = ty * ty * (3 - 2 * ty), y1 = (y0 + 1) % hucre;
      for (var x = 0; x < n; x++) {
        final u = x * hucre / n, x0 = u.floor(), tx = u - x0;
        final wx = tx * tx * (3 - 2 * tx), x1 = (x0 + 1) % hucre;
        final a = k[y0 * hucre + x0] * (1 - wx) + k[y0 * hucre + x1] * wx;
        final b = k[y1 * hucre + x0] * (1 - wx) + k[y1 * hucre + x1] * wx;
        l[y * n + x] = a * (1 - wy) + b * wy;
      }
    }
    return l;
  }
}
