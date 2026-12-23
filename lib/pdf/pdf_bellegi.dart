import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../veri/dosyalar.dart';
import 'pdf_motoru.dart';

/// Çizim kâğıdının arkasındaki PDF sayfası.
@immutable
class PdfArka {
  const PdfArka(this.dosya, this.sayfa);
  final String dosya;
  final int sayfa;

  @override
  bool operator ==(Object other) =>
      other is PdfArka && other.dosya == dosya && other.sayfa == sayfa;
  @override
  int get hashCode => Object.hash(dosya, sayfa);
}

/// PDF sayfalarının resimleri. İstenen genişlik yoksa eldeki verilir, netini
/// arkada hazırlar. Uzun süredir kullanılmayanlar bırakılır; yüzlerce sayfalık
/// PDF telefonun belleğini doldurmaz.
class PdfBellegi {
  PdfBellegi(this.dosyalar, this._yenile);

  final Dosyalar dosyalar;
  final VoidCallback _yenile;

  static const enCokBayt = 96 << 20;
  static const _enler = [320, 1080, 2100];

  final _resimler = <PdfArka, ui.Image>{};
  final _istenen = <PdfArka, int>{};
  final _bozuk = <PdfArka>{};
  bool _calisiyor = false;
  bool _bitti = false;

  static int _uygun(double en) =>
      _enler.firstWhere((x) => x >= en * .85, orElse: () => _enler.last);

  bool bozuk(PdfArka a) => _bozuk.contains(a);

  ui.Image? al(PdfArka a, double en) {
    final r = _resimler.remove(a);
    // Sona alınır: en son kullanılan en geç bırakılır.
    if (r != null) _resimler[a] = r;
    final hedef = _uygun(en);
    if (!_bozuk.contains(a) && (r == null || r.width < hedef)) {
      if ((_istenen[a] ?? 0) < hedef) {
        _istenen
          ..remove(a)
          ..[a] = hedef;
        _siradaki();
      }
    }
    return r;
  }

  /// Paylaşırken: istenen genişlikte, hazır olunca döner.
  Future<ui.Image?> bekle(PdfArka a, double en) async {
    final hedef = _uygun(en);
    final var_ = _resimler[a];
    if (var_ != null && var_.width >= hedef) return var_;
    try {
      final r = await PdfMotoru.ornek.ciz(
        dosyalar.dosya(a.dosya).path,
        a.sayfa,
        hedef,
      );
      if (_bitti) {
        r.dispose();
        return null;
      }
      _koy(a, r);
      return r;
    } on Object catch (e) {
      debugPrint('PDF sayfası çizilemedi: $e');
      _bozuk.add(a);
      return null;
    }
  }

  void _koy(PdfArka a, ui.Image r) {
    _resimler.remove(a)?.dispose();
    _resimler[a] = r;
    var toplam = _resimler.values.fold<int>(
      0,
      (n, x) => n + x.width * x.height * 4,
    );
    while (toplam > enCokBayt && _resimler.length > 2) {
      final ilk = _resimler.keys.first;
      final x = _resimler.remove(ilk)!;
      toplam -= x.width * x.height * 4;
      x.dispose();
    }
  }

  Future<void> _siradaki() async {
    if (_calisiyor) return;
    _calisiyor = true;
    // Hızlı kaydırırken geçilen sayfalar yerine son görünen önce gelsin.
    await Future<void>.delayed(const Duration(milliseconds: 16));
    while (_istenen.isNotEmpty && !_bitti) {
      final a = _istenen.keys.last, en = _istenen.remove(a)!;
      while (_istenen.length > 12) {
        _istenen.remove(_istenen.keys.first);
      }
      await bekle(a, en.toDouble());
      if (!_bitti) _yenile();
    }
    _calisiyor = false;
  }

  void dispose() {
    _bitti = true;
    _istenen.clear();
    for (final r in _resimler.values) {
      r.dispose();
    }
    _resimler.clear();
    unawaited(PdfMotoru.ornek.birak());
  }
}
