import 'dart:math' as math;
import 'dart:ui';

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import 'murekkep.dart';

enum KagitDeseni {
  duz('Düz'),
  noktali('Noktalı'),
  kareli('Kareli'),
  cizgili('Çizgili'),
  cornell('Cornell'),
  koordinat('Koordinat'),
  milimetrik('Milimetrik'),
  izometrik('İzometrik'),
  haftalik('Haftalık'),
  gunluk('Günlük'),
  zihin('Zihin'),
  nota('Nota');

  const KagitDeseni(this._ad);
  final String _ad;
  String get ad => _ad.tr;

  static const arkaPlanlar = [duz, noktali, kareli, cizgili];
  static const sablonlar = [
    cornell,
    koordinat,
    milimetrik,
    izometrik,
    haftalik,
    gunluk,
    zihin,
    nota,
  ];
}

enum Aralik {
  sik('Sık', .72),
  orta('Orta', 1),
  genis('Geniş', 1.4);

  const Aralik(this._ad, this.kat);
  final String _ad;
  String get ad => _ad.tr;
  final double kat;
}

class Kagit {
  const Kagit({
    this.desen = KagitDeseni.duz,
    this.renk = KagitRengi.koyu,
    this.aralik = Aralik.orta,
  });

  /// Tanınmayan değer düz kâğıda döner; sayfa yine açılır.
  factory Kagit.oku(Object? o) {
    if (o is! Map) return const Kagit();
    T bul<T extends Enum>(List<T> l, Object? ad, T yoksa) =>
        l.firstWhere((x) => x.name == ad, orElse: () => yoksa);
    return Kagit(
      desen: bul(KagitDeseni.values, o['d'], KagitDeseni.duz),
      renk: bul(KagitRengi.values, o['r'], KagitRengi.beyaz),
      aralik: bul(Aralik.values, o['a'], Aralik.orta),
    );
  }

  final KagitDeseni desen;
  final KagitRengi renk;
  final Aralik aralik;

  Map<String, Object?> get yaz => {
    'd': desen.name,
    'r': renk.name,
    'a': aralik.name,
  };

  Kagit degistir({KagitDeseni? desen, KagitRengi? renk, Aralik? aralik}) =>
      Kagit(
        desen: desen ?? this.desen,
        renk: renk ?? this.renk,
        aralik: aralik ?? this.aralik,
      );

  @override
  bool operator ==(Object other) =>
      other is Kagit &&
      other.desen == desen &&
      other.renk == renk &&
      other.aralik == aralik;
  @override
  int get hashCode => Object.hash(desen, renk, aralik);
}

final _yazilar = <(String, int, double, bool), Paragraph>{};

void _yazi(
  Canvas c,
  String s,
  Offset o,
  Color renk,
  double boyut, {
  bool orta = false,
}) {
  final p = _yazilar.putIfAbsent((s, renk.toARGB32(), boyut, orta), () {
    final b =
        ParagraphBuilder(
            ParagraphStyle(
              fontFamily: 'Inter',
              fontSize: boyut,
              maxLines: 1,
              textAlign: orta ? TextAlign.center : TextAlign.left,
            ),
          )
          ..pushStyle(TextStyle(color: renk, fontSize: boyut))
          ..addText(s);
    return b.build()..layout(ParagraphConstraints(width: orta ? 80 : 160));
  });
  c.drawParagraph(p, orta ? o.translate(-40, 0) : o);
}

/// Kâğıdı ve çizgilerini boyar. Çizgiler hep vektördür, yakınlaşınca net
/// kalır. [gorunen] dışındaki çizgiler atlanır. [ornek] küçük karede daha
/// belirgin çizgi ister, yazıları koymaz.
void kagitCiz(
  Canvas c,
  Size b,
  Kagit k, {
  Rect? gorunen,
  double kat = 1,
  bool ornek = false,

  /// Verilirse kâğıdın renginin yerine boyanır.
  Color? zemin,
}) {
  final alan = Offset.zero & b;
  final g = (gorunen ?? alan).intersect(alan);
  c.drawRect(alan, Paint()..color = zemin ?? k.renk.zemin);
  if (g.isEmpty) return;
  final ince = Paint()
    ..color = ornek ? Color.lerp(k.renk.ince, k.renk.kalin, .55)! : k.renk.ince
    ..strokeWidth = 1 * kat;
  final kalin = Paint()
    ..color = k.renk.kalin
    ..strokeWidth = 1.2 * kat;
  final silik = Paint()
    ..color = Color.lerp(k.renk.ince, k.renk.zemin, ornek ? 0 : .45)!
    ..strokeWidth = .7 * kat;
  final a = k.aralik.kat;
  void yaz(String s, Offset o, double boyut, {bool orta = false}) {
    if (!ornek) _yazi(c, s, o, k.renk.kalin, boyut, orta: orta);
  }

  void yatay(double bas, double adim, double son, Paint p, {double sol = 0}) {
    final x0 = math.max(sol, g.left), x1 = g.right;
    if (x1 <= x0) return;
    final i0 = math.max(0, ((g.top - bas) / adim).floor());
    for (var y = bas + i0 * adim; y <= math.min(son, g.bottom); y += adim) {
      c.drawLine(Offset(x0, y), Offset(x1, y), p);
    }
  }

  void dikey(double bas, double adim, Paint p) {
    final i0 = math.max(0, ((g.left - bas) / adim).floor());
    for (var x = bas + i0 * adim; x < math.min(b.width, g.right); x += adim) {
      c.drawLine(Offset(x, g.top), Offset(x, g.bottom), p);
    }
  }

  switch (k.desen) {
    case KagitDeseni.duz:
      break;
    case KagitDeseni.noktali:
      final s = 24 * a;
      final p = Paint()..color = Color.lerp(k.renk.ince, k.renk.kalin, .45)!;
      for (
        var y = s * math.max(1, (g.top / s).floor());
        y < math.min(b.height, g.bottom + 2);
        y += s
      ) {
        for (
          var x = s * math.max(.5, (g.left / s).floor() + .5);
          x < math.min(b.width, g.right + 2);
          x += s
        ) {
          c.drawCircle(Offset(x, y), 1.1 * kat, p);
        }
      }
    case KagitDeseni.kareli:
      final s = 24 * a;
      dikey(s, s, ince);
      yatay(s, s, b.height, ince);
    case KagitDeseni.cizgili:
      yatay(56, 28 * a, b.height - 12, ince);
    case KagitDeseni.cornell:
      const ust = 73.0;
      final alt = b.height - 118;
      c.drawRect(
        Rect.fromLTRB(0, alt, b.width, b.height),
        Paint()..color = Color.lerp(k.renk.zemin, k.renk.kalin, .08)!,
      );
      yatay(28 * a, 28 * a, alt - 4, ince);
      c
        ..drawLine(const Offset(0, ust), Offset(b.width, ust), kalin)
        ..drawLine(Offset(0, alt), Offset(b.width, alt), kalin)
        ..drawLine(const Offset(125, ust), Offset(125, alt), kalin);
      yaz('Konu'.tr, const Offset(15, 46), 14);
      yaz('Sorular'.tr, const Offset(15, 84), 14);
      yaz('Notlar'.tr, const Offset(141, 84), 14);
      yaz('Özet'.tr, Offset(15, alt + 12), 14);
    case KagitDeseni.koordinat:
      final s = 20 * a;
      final o = Offset(
        (b.width / 2 / s).round() * s,
        (b.height / 2 / s).round() * s,
      );
      dikey(o.dx % s, s, ince);
      yatay(o.dy % s, s, b.height, ince);
      final e = Paint()
        ..color = k.renk.kalin
        ..strokeWidth = 1.8 * kat
        ..strokeCap = StrokeCap.round;
      const u = 14.0;
      c
        ..drawLine(Offset(u, o.dy), Offset(b.width - u, o.dy), e)
        ..drawLine(Offset(o.dx, u), Offset(o.dx, b.height - u), e);
      for (final y in const [-6.0, 6.0]) {
        c
          ..drawLine(
            Offset(b.width - u, o.dy),
            Offset(b.width - u - 9, o.dy + y),
            e,
          )
          ..drawLine(Offset(o.dx, u), Offset(o.dx + y, u + 9), e);
      }
      yaz('x', Offset(b.width - 22, o.dy + 7), 14);
      yaz('y', Offset(o.dx + 12, 8), 14);
    case KagitDeseni.milimetrik:
      final s = 6 * a;
      dikey(s, s, silik);
      yatay(s, s, b.height, silik);
      dikey(s * 5, s * 5, ince);
      yatay(s * 5, s * 5, b.height, ince);
    case KagitDeseni.izometrik:
      final s = 28 * a, h = s * math.sqrt(3);
      dikey(s, s, silik);
      c
        ..save()
        ..clipRect(alan);
      final yon = b.width * s / h;
      final son = b.height + yon;
      final y0 = math.max(0, ((g.top - yon) / (2 * s * s / h)).floor());
      final adim = 2 * s * s / h;
      for (
        var y = y0 * adim - (yon / adim).ceil() * adim;
        y < math.min(son, g.bottom + yon);
        y += adim
      ) {
        c
          ..drawLine(Offset(0, y), Offset(b.width, y + yon), ince)
          ..drawLine(Offset(0, y + yon), Offset(b.width, y), ince);
      }
      c.restore();
    case KagitDeseni.haftalik:
      const ust = 44.0;
      final w = b.width / 7;
      for (var i = 0; i < 7; i++) {
        if (i > 0) {
          c.drawLine(Offset(w * i, 0), Offset(w * i, b.height), ince);
        }
        yaz(gunler[i], Offset(w * (i + .5), 16), 10, orta: true);
      }
      c.drawLine(const Offset(0, ust), Offset(b.width, ust), kalin);
      final satir = (6 / a).round();
      for (var i = 1; i < satir; i++) {
        final y = ust + (b.height - ust) / satir * i;
        c.drawLine(Offset(0, y), Offset(b.width, y), ince);
      }
    case KagitDeseni.gunluk:
      const ust = 44.0;
      const ilk = 7, son = 23;
      final h = (b.height - ust) / (son - ilk + 1);
      yaz('Tarih'.tr, const Offset(15, 14), 14);
      c
        ..drawLine(const Offset(0, ust), Offset(b.width, ust), kalin)
        ..drawLine(const Offset(62, ust), Offset(62, b.height), kalin);
      for (var i = 0; i <= son - ilk; i++) {
        final y = ust + h * i;
        if (i > 0) c.drawLine(Offset(0, y), Offset(b.width, y), ince);
        final saat = '${ilk + i}'.padLeft(2, '0');
        yaz('$saat:00', Offset(13, y + h / 2 - 8), 13);
      }
    case KagitDeseni.zihin:
      final o = b.center(Offset.zero), r = 58.0 * a;
      final p = Paint()
        ..color = k.renk.kalin
        ..strokeWidth = 1.4 * kat
        ..style = PaintingStyle.stroke;
      c
        ..drawCircle(o, r, p)
        ..drawLine(Offset(0, o.dy), Offset(o.dx - r, o.dy), p)
        ..drawLine(Offset(o.dx + r, o.dy), Offset(b.width, o.dy), p)
        ..drawLine(Offset(o.dx, 0), Offset(o.dx, o.dy - r), p)
        ..drawLine(Offset(o.dx, o.dy + r), Offset(o.dx, b.height), p);
    case KagitDeseni.nota:
      final s = 8 * a,
          p = Paint()
            ..color = Color.lerp(k.renk.ince, k.renk.kalin, .5)!
            ..strokeWidth = 1 * kat;
      for (var y = 48.0; y + s * 4 < b.height - 24; y += s * 4 + 40 * a) {
        for (var i = 0; i < 5; i++) {
          c.drawLine(Offset(24, y + i * s), Offset(b.width - 24, y + i * s), p);
        }
      }
  }
}
