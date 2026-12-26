import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'kalem_izi.dart';
import 'ogeler.dart';

/// Çizgiler ikili düzende saklanır: yazıya göre çok daha küçük ve hızlı.
/// Düzen: sürüm baytı, sonra her öğe için uzunluk (u32) + tür (u8) + içerik.
/// Uzunluk sayesinde bozuk ya da tanınmayan öğe atlanır, kalanı okunur.
const _surum = 1;

class _Yazici {
  final _b = BytesBuilder();
  final _d = ByteData(8);

  void u8(int v) => _b.addByte(v);
  void u32(int v) {
    _d.setUint32(0, v, Endian.little);
    _b.add(_d.buffer.asUint8List(0, 4).sublist(0));
  }

  void f32(double v) {
    _d.setFloat32(0, v, Endian.little);
    _b.add(_d.buffer.asUint8List(0, 4).sublist(0));
  }

  void yazi(String s) {
    final b = utf8.encode(s);
    u32(b.length);
    _b.add(b);
  }

  void bayt(Uint8List b) => _b.add(b);
  Uint8List al() => _b.takeBytes();
}

class _Okuyucu {
  _Okuyucu(Uint8List b) : _d = ByteData.sublistView(b), _b = b;
  final ByteData _d;
  final Uint8List _b;
  int yer = 0;

  int get kalan => _b.length - yer;

  int u8() => _d.getUint8(yer++);
  int u32() {
    yer += 4;
    return _d.getUint32(yer - 4, Endian.little);
  }

  double f32() {
    yer += 4;
    final v = _d.getFloat32(yer - 4, Endian.little);
    if (!v.isFinite) throw const FormatException('Sayı bozuk');
    return v;
  }

  String yazi() {
    final n = u32();
    yer += n;
    return utf8.decode(Uint8List.sublistView(_b, yer - n, yer));
  }
}

Uint8List ogeleriYaz(List<Oge> l) {
  final y = _Yazici()..u8(_surum);
  for (final o in l) {
    final b = _ogeYaz(o);
    y
      ..u32(b.length)
      ..bayt(b);
  }
  return y.al();
}

/// Aynı öğe değişmedikçe bir kez çevrilir; her kayıtta bütün sayfa yeniden
/// hesaplanmaz.
final _bellek = Expando<Uint8List>();

Uint8List _ogeYaz(Oge o) => _bellek[o] ??= _cevir(o);

Uint8List _cevir(Oge o) {
  final y = _Yazici();
  switch (o) {
    case Cizgi():
      y
        ..u8(1)
        ..u8(o.tur.index)
        ..u8(o.hat.index)
        ..u8((o.koseli ? 1 : 0) | (o.kapali ? 2 : 0) | (_ucKodu(o) << 2))
        ..u32(o.renk)
        ..f32(o.kalinlik)
        ..f32(o.opaklik)
        ..u32(o.adet);
      final n = ByteData(o.adet * 9);
      for (var i = 0; i < o.adet; i++) {
        n
          ..setFloat32(i * 9, o.noktalar[i * 3], Endian.little)
          ..setFloat32(i * 9 + 4, o.noktalar[i * 3 + 1], Endian.little)
          ..setUint8(i * 9 + 8, (o.basinc(i).clamp(0, 1) * 255).round());
      }
      y.bayt(n.buffer.asUint8List());
    case ResimOge():
      y
        ..u8(2)
        ..yazi(o.dosya)
        ..f32(o.merkez.dx)
        ..f32(o.merkez.dy)
        ..f32(o.en)
        ..f32(o.boy)
        ..f32(o.aci);
    case YaziOge():
      y
        ..u8(3)
        ..yazi(o.metin)
        ..u32(o.renk)
        ..f32(o.boyut)
        ..f32(o.enFazla)
        ..f32(o.merkez.dx)
        ..f32(o.merkez.dy)
        ..f32(o.aci);
    case BilinmeyenOge():
      return o.kayit;
  }
  return y.al();
}

/// Kaligrafide uç açısı bayrak baytının boş altı bitine sığar: 64 adım, yarım
/// tur. Diğer kalemlerde açı yoktur; ilk bit [Cizgi.gercek] demektir. Eski
/// sürümler bu biti görmezden gelir ama saklar.
int _ucKodu(Cizgi c) => c.tur == CizgiTuru.kaligrafi
    ? (c.uc / math.pi * 64).round() & 63
    : c.gercek
    ? 1
    : 0;

/// Daha yeni sürümün öğesi mi, yoksa bozuk kayıt mı?
bool _yeniSurumun(Uint8List b) =>
    b.isNotEmpty &&
    (b[0] > 3 ||
        b[0] == 1 &&
            b.length > 3 &&
            (b[1] >= CizgiTuru.values.length || b[2] >= HatTuru.values.length));

List<Oge> ogeleriOku(Uint8List b) {
  final l = <Oge>[];
  if (b.isEmpty) return l;
  final o = _Okuyucu(b)..u8();
  while (o.yer + 4 <= b.length) {
    final n = o.u32(), bas = o.yer;
    if (bas + n > b.length) break;
    o.yer = bas + n;
    try {
      final parca = Uint8List.sublistView(b, bas, bas + n);
      if (_yeniSurumun(parca)) {
        l.add(BilinmeyenOge(parca));
        continue;
      }
      final x = _ogeOku(_Okuyucu(parca));
      if (x == null) continue;
      _bellek[x] = parca;
      l.add(x);
    } on Object {
      continue;
    }
  }
  return l;
}

Oge? _ogeOku(_Okuyucu o) {
  switch (o.u8()) {
    case 1:
      final tur = CizgiTuru.values[o.u8()], hat = HatTuru.values[o.u8()];
      final bayrak = o.u8(), renk = o.u32();
      final kalinlik = o.f32(), opaklik = o.f32(), n = o.u32();
      if (n == 0 || n * 9 > o.kalan) return null;
      final p = Float32List(n * 3);
      for (var i = 0; i < n; i++) {
        p[i * 3] = o.f32();
        p[i * 3 + 1] = o.f32();
        p[i * 3 + 2] = o.u8() / 255;
      }
      return Cizgi(
        tur: tur,
        hat: hat,
        renk: renk,
        kalinlik: kalinlik,
        opaklik: opaklik.clamp(0, 1),
        noktalar: p,
        koseli: bayrak & 1 != 0,
        kapali: bayrak & 2 != 0,
        uc: tur == CizgiTuru.kaligrafi ? (bayrak >> 2) / 64 * math.pi : 0,
        gercek: gercekKalemler.contains(tur) && bayrak & 4 != 0,
      );
    case 2:
      return ResimOge(
        dosya: o.yazi(),
        merkez: Offset(o.f32(), o.f32()),
        en: o.f32(),
        boy: o.f32(),
        aci: o.f32(),
      );
    case 3:
      final metin = o.yazi(), renk = o.u32();
      final boyut = o.f32(), en = o.f32();
      return YaziOge(
        metin: metin,
        renk: renk,
        boyut: boyut,
        enFazla: en,
        merkez: Offset(o.f32(), o.f32()),
        aci: o.f32(),
      );
  }
  return null;
}
