import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../pdf/pdf_bellegi.dart';
import '../veri/dosyalar.dart';
import 'cizim_belgesi.dart';
import 'kagit.dart';
import 'kursun_dokusu.dart';
import 'murekkep.dart';
import 'ogeler.dart';

/// Çizimdeki resimler. Yüklenince haber verir; bulunamayan resmin yerinde
/// çerçeve kalır.
class ResimBellegi extends ChangeNotifier {
  ResimBellegi(this.dosyalar);

  final Dosyalar dosyalar;

  /// Çizim PDF'in üstündeyse sayfalarının resimleri.
  late final pdf = PdfBellegi(dosyalar, () {
    if (!_bitti) notifyListeners();
  });
  final _resimler = <String, ui.Image?>{};
  final _yuklenen = <String, Future<void>>{};
  bool _bitti = false;

  ui.Image? al(String ad) {
    if (!_resimler.containsKey(ad)) yukle(ad);
    return _resimler[ad];
  }

  bool bozuk(String ad) => _resimler.containsKey(ad) && _resimler[ad] == null;

  Future<void> yukle(String ad) => _yuklenen[ad] ??= _oku(ad);

  Future<void> hepsiniYukle(Iterable<Oge> l, KagitRengi k) => Future.wait([
    for (final o in l)
      if (o is ResimOge) yukle(o.dosya),
    for (final r in {
      for (final o in l)
        if (o is Cizgi && o.gercek && o.tur == CizgiTuru.kursun) o.renk,
    })
      KursunDokusu.yukle(Murekkep.kagitta(r, k)),
  ]);

  void _dokuHazir() {
    if (!_bitti) notifyListeners();
  }

  /// Kurşun kalemin [renk]teki izi; hazırlanana kadar boştur.
  ui.ImageShader? doku(Color renk) => KursunDokusu.al(renk, _dokuHazir);

  Future<void> _oku(String ad) async {
    ui.Image? r;
    try {
      final File f = dosyalar.dosya(ad);
      final b = await ui.ImmutableBuffer.fromUint8List(await f.readAsBytes());
      final k = await ui.instantiateImageCodecWithSize(
        b,
        getTargetSize: (en, boy) => en <= 1800
            ? ui.TargetImageSize(width: en)
            : const ui.TargetImageSize(width: 1800),
      );
      r = (await k.getNextFrame()).image;
      k.dispose();
    } on Object catch (e) {
      debugPrint('Çizimdeki resim açılamadı: $e');
    }
    if (_bitti) {
      r?.dispose();
      return;
    }
    _resimler[ad] = r;
    notifyListeners();
  }

  @override
  void dispose() {
    _bitti = true;
    for (final r in _resimler.values) {
      r?.dispose();
    }
    pdf.dispose();
    super.dispose();
  }
}

/// Kâğıdın kendisi: desen ya da PDF sayfası. [olcek]: bir birimin kaç gerçek
/// piksel olduğu.
void zeminCiz(
  Canvas t,
  CizimSayfa s,
  ResimBellegi resimler, {
  required double olcek,
  Rect? gorunen,
  double kat = 1,
  Color? zemin,
}) {
  final a = s.arka;
  if (a == null) {
    kagitCiz(t, s.boyut, s.kagit, gorunen: gorunen, kat: kat, zemin: zemin);
    return;
  }
  final alan = Offset.zero & s.boyut;
  t.drawRect(alan, Paint()..color = const Color(0xFFFFFFFF));
  final r = resimler.pdf.al(a, s.boyut.width * olcek);
  if (r != null) {
    t.drawImageRect(
      r,
      Offset.zero & Size(r.width.toDouble(), r.height.toDouble()),
      alan,
      Paint()..filterQuality = FilterQuality.medium,
    );
  } else if (resimler.pdf.bozuk(a)) {
    final p = Paint()
      ..color = const Color(0xFFC9C9CE)
      ..strokeWidth = 1;
    t
      ..drawLine(alan.topLeft, alan.bottomRight, p)
      ..drawLine(alan.topRight, alan.bottomLeft, p);
  }
}

Paint _boya(Cizgi c, KagitRengi k, bool dolgu) => Paint()
  ..color = Murekkep.kagitta(c.renk, k).withValues(alpha: c.opaklik)
  ..isAntiAlias = true
  ..style = dolgu ? PaintingStyle.fill : PaintingStyle.stroke
  ..strokeWidth = c.kalinlik
  ..strokeCap = c.tur == CizgiTuru.fosforUclu ? StrokeCap.butt : StrokeCap.round
  ..strokeJoin = c.koseli && c.tur == CizgiTuru.sekil
      ? StrokeJoin.miter
      : StrokeJoin.round;

/// Kendi mantığıyla çizilen kalemin izini boyar. [doku] kurşunun kâğıttaki
/// pütürüdür; boşsa düz boyanır.
void izCiz(Canvas t, Cizgi c, Color renk, ui.ImageShader? doku) {
  final alfa = renk.a * c.opaklik;
  for (final k in c.katlar) {
    t.drawPath(
      k.yol,
      Paint()
        // Dokunun rengi kendindedir, buradan yalnız saydamlık alınır.
        ..color = (doku == null ? renk : const Color(0xFF000000)).withValues(
          alpha: alfa * k.ton,
        )
        ..shader = doku
        ..isAntiAlias = true
        ..style = k.dolgu ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = c.kalinlik
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

void ogeCiz(Canvas t, Oge o, KagitRengi k, ResimBellegi resimler) {
  switch (o) {
    case Cizgi(gercek: true):
      final r = Murekkep.kagitta(o.renk, k);
      izCiz(t, o, r, o.tur == CizgiTuru.kursun ? resimler.doku(r) : null);
    case Cizgi():
      t.drawPath(o.cizim.yol, _boya(o, k, o.cizim.dolgu));
    case ResimOge():
      t
        ..save()
        ..translate(o.merkez.dx, o.merkez.dy)
        ..rotate(o.aci);
      final yer = Rect.fromCenter(
        center: Offset.zero,
        width: o.en,
        height: o.boy,
      );
      final r = resimler.al(o.dosya);
      if (r != null) {
        t.drawImageRect(
          r,
          Offset.zero & Size(r.width.toDouble(), r.height.toDouble()),
          yer,
          Paint()..filterQuality = FilterQuality.medium,
        );
      } else if (resimler.bozuk(o.dosya)) {
        final p = Paint()
          ..color = k.kalin
          ..style = PaintingStyle.stroke;
        t
          ..drawRect(yer, p)
          ..drawLine(yer.topLeft, yer.bottomRight, p)
          ..drawLine(yer.topRight, yer.bottomLeft, p);
      }
      t.restore();
    case BilinmeyenOge():
      break;
    case YaziOge():
      t
        ..save()
        ..translate(o.merkez.dx, o.merkez.dy)
        ..rotate(o.aci)
        ..scale(o.boyut / 20)
        ..drawParagraph(
          o.paragraf(Murekkep.kagitta(o.renk, k)),
          Offset(-o.en / 2, -o.boy / 2) * (20 / o.boyut),
        )
        ..restore();
  }
}

/// Seçili öğenin altındaki açık mavi hale.
void haleCiz(Canvas t, Oge o) {
  if (o is! Cizgi) return;
  t.drawPath(
    o.cizim.yol,
    Paint()
      ..color = const Color(0xFFBCD2FF)
      ..style = o.cizim.dolgu ? PaintingStyle.stroke : PaintingStyle.stroke
      ..strokeWidth = (o.cizim.dolgu ? 0 : o.kalinlik) + 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
}

/// Çok çizgili kâğıtta her karede binlerce yol çizmemek için bitmiş çizgiler
/// bir resme alınır. Yakınlaşınca resim bırakılır: o zaman ekranda az çizgi
/// vardır ve hepsi yeniden, net çizilir.
class KagitOnbellegi {
  KagitOnbellegi(this._yenile);

  final VoidCallback _yenile;
  static const esik = 9000;
  static const _enCokEn = 2100.0;

  final _kayit = <String, _Kayit>{};
  final _nokta = Expando<int>();
  bool _bitti = false;

  int _agirlik(List<Oge> l) => _nokta[l] ??= l.fold<int>(
    0,
    // Tonu değişen kalem birkaç kat boyanır, o kadar ağırdır.
    (n, o) =>
        n +
        switch (o) {
          Cizgi(gercek: true, tur: CizgiTuru.firca || CizgiTuru.kursun) =>
            o.adet * 4 + 24,
          Cizgi(gercek: true) => o.adet * 2 + 8,
          Cizgi() => o.adet + 8,
          _ => 20,
        },
  );

  /// Kâğıttaki öğeleri boyar. [olcek]: bir birimin kaç gerçek piksel olduğu.
  void ciz(
    Canvas t,
    CizimSayfa s,
    ResimBellegi resimler, {
    required Rect gorunen,
    required double olcek,
    Set<Oge> gizli = const {},
  }) {
    void tek(Iterable<Oge> l) {
      for (final o in l) {
        if (gizli.contains(o) || !o.sinir.overlaps(gorunen)) continue;
        ogeCiz(t, o, s.kagit.renk, resimler);
      }
    }

    if (_agirlik(s.ogeler) < esik || gizli.isNotEmpty) {
      _kayit.remove(s.id)?.birak();
      return tek(s.ogeler);
    }
    final k = _kayit[s.id];
    final r = k?.resim;
    if (k == null || r == null || !_ustuneEklendi(k.ogeler, s.ogeler)) {
      _hazirla(s, resimler, olcek);
      return tek(s.ogeler);
    }
    if (k.renk != s.kagit.renk) {
      _hazirla(s, resimler, olcek);
      return tek(s.ogeler);
    }
    if (olcek > k.olcek * 1.3) return tek(s.ogeler);
    t.drawImageRect(
      r,
      Offset.zero & Size(r.width.toDouble(), r.height.toDouble()),
      Offset.zero & s.boyut,
      Paint()..filterQuality = FilterQuality.medium,
    );
    tek(s.ogeler.skip(k.ogeler.length));
    if (_agirlik(s.ogeler) - _agirlik(k.ogeler) > esik ~/ 3) {
      _hazirla(s, resimler, olcek);
    }
  }

  static bool _ustuneEklendi(List<Oge> eski, List<Oge> yeni) {
    if (identical(eski, yeni)) return true;
    if (yeni.length < eski.length) return false;
    for (var i = eski.length - 1; i >= 0; i--) {
      if (!identical(eski[i], yeni[i])) return false;
    }
    return true;
  }

  void _hazirla(CizimSayfa s, ResimBellegi resimler, double olcek) {
    final k = _kayit[s.id] ??= _Kayit();
    if (k.calisiyor) return;
    k.calisiyor = true;
    Future<void>.delayed(const Duration(milliseconds: 120), () async {
      if (_bitti) return;
      final kat = math.min(_enCokEn / s.boyut.width, math.max(olcek, 1.5));
      final c = ui.PictureRecorder();
      final t = Canvas(c)..scale(kat);
      for (final o in s.ogeler) {
        ogeCiz(t, o, s.kagit.renk, resimler);
      }
      final p = c.endRecording();
      try {
        final r = await p.toImage(
          (s.boyut.width * kat).ceil(),
          (s.boyut.height * kat).ceil(),
        );
        if (_bitti || !identical(_kayit[s.id], k)) return r.dispose();
        k.resim?.dispose();
        k
          ..resim = r
          ..ogeler = s.ogeler
          ..renk = s.kagit.renk
          ..olcek = kat;
        _yenile();
      } on Object catch (e) {
        debugPrint('Kâğıt resmi hazırlanamadı: $e');
      } finally {
        p.dispose();
        k.calisiyor = false;
      }
    });
  }

  /// Ekranda olmayan kâğıtların resmini bırakır.
  void ayikla(Set<String> gorunen) {
    _kayit.removeWhere((id, k) {
      if (gorunen.contains(id)) return false;
      k.birak();
      return true;
    });
  }

  void dispose() {
    _bitti = true;
    for (final k in _kayit.values) {
      k.birak();
    }
    _kayit.clear();
  }
}

class _Kayit {
  ui.Image? resim;
  List<Oge> ogeler = const [];
  KagitRengi? renk;
  double olcek = 0;
  bool calisiyor = false;

  void birak() {
    resim?.dispose();
    resim = null;
  }
}

/// Bir kâğıdı olduğu gibi resme çevirir (paylaşma ve önizleme için).
Future<ui.Image> kagitResmi(
  CizimSayfa s,
  ResimBellegi resimler, {
  required double en,
  Rect? bolge,
  Color? zemin,
}) async {
  await resimler.hepsiniYukle(s.ogeler, s.kagit.renk);
  if (s.arka case final a?) await resimler.pdf.bekle(a, en);
  final b = bolge ?? (Offset.zero & s.boyut);
  final kat = en / b.width;
  final c = ui.PictureRecorder();
  final t = Canvas(c)
    ..scale(kat)
    ..translate(-b.left, -b.top)
    ..clipRect(Offset.zero & s.boyut);
  zeminCiz(t, s, resimler, olcek: kat, zemin: zemin);
  for (final o in s.ogeler) {
    ogeCiz(t, o, s.kagit.renk, resimler);
  }
  final p = c.endRecording();
  try {
    return await p.toImage((b.width * kat).round(), (b.height * kat).round());
  } finally {
    p.dispose();
  }
}
