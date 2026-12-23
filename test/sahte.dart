import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/tara/kenar_bul.dart';

/// Mikrofonu ve hoparlörü olmayan ses tarafı; süre elle ilerletilir.
class SahteSes implements SesMotoru {
  String? kayit;
  String durum = 'yok';
  Duration kayitSure = Duration.zero;
  bool mikrofonDolu = false;
  bool cevrilemez = false;
  final bozuklar = <String>{};

  String? acik;
  Duration sure = const Duration(minutes: 1);
  Duration yer = Duration.zero;
  bool caliyor = false;
  double kat = 1;

  @override
  Future<void> kayitBasla(String yol, String ad) async {
    if (mikrofonDolu) throw const FileSystemException('mikrofon');
    kayit = yol;
    durum = 'kayit';
    kayitSure = Duration.zero;
    File(yol).writeAsBytesSync(Uint8List(5000));
  }

  @override
  Future<void> kayitDuraklat() async => durum = 'durakladi';
  @override
  Future<void> kayitSurdur() async => durum = 'kayit';
  @override
  Future<void> kayitBitir() async => durum = 'bitti';
  @override
  Future<void> kayitUnut() async {
    kayit = null;
    durum = 'yok';
  }

  @override
  Future<KayitDurumu> kayitDurum() async =>
      (yol: kayit, durum: durum, sure: kayitSure, seviye: 9000);

  @override
  Future<Duration> cevir(String ham, String hedef) async {
    if (cevrilemez) throw const FileSystemException('dolu');
    File(ham).copySync(hedef);
    return kayitSure > Duration.zero ? kayitSure : const Duration(seconds: 7);
  }

  @override
  Future<Duration> ac(String yol) async {
    if (bozuklar.any(yol.contains) ||
        (!yol.startsWith('content:') && !File(yol).existsSync())) {
      throw PlatformException(code: 'bozuk');
    }
    acik = yol;
    yer = Duration.zero;
    caliyor = false;
    return sure;
  }

  @override
  Future<bool> cal() async => caliyor = true;
  @override
  Future<void> dur() async => caliyor = false;
  @override
  Future<void> git(Duration y) async => yer = y;
  @override
  Future<void> hiz(double k) async => kat = k;
  @override
  Future<CalmaDurumu> konum() async =>
      (dosya: acik, yer: yer, caliyor: caliyor, bitti: yer >= sure);
  @override
  Future<void> kapat([String? yalniz]) async {
    if (yalniz != null && yalniz != acik) return;
    acik = null;
    caliyor = false;
  }
}

/// İzinleri ve seçilen dosyaları denemenin belirlediği telefon.
class SahteCihaz extends Cihaz {
  final izinler = <Izin, IzinDurumu>{
    for (final i in Izin.values) i: IzinDurumu.var_,
  };
  List<GelenDosya> secilecek = [];
  List<TelefonSesi> sesler = [];
  GelenDosya? alinacak;
  int ayar = 0;

  @override
  Future<bool> izinVar(Izin i) async => izinler[i] == IzinDurumu.var_;
  @override
  Future<IzinDurumu> izinIste(Izin i) async => izinler[i]!;
  @override
  Future<void> ayarlariAc() async => ayar++;
  @override
  Future<List<GelenDosya>> dosyaSec(
    List<String> turler, {
    bool coklu = false,
  }) async => secilecek;
  @override
  Future<List<TelefonSesi>> telefondakiSesler() async => sesler;
  @override
  Future<GelenDosya> sesAl(TelefonSesi s) async => alinacak!;
}

/// PDF sayfası yerine düz renkli kâğıt çizer.
class SahtePdf implements PdfMotoru {
  List<ui.Size> sayfalar = const [ui.Size(595, 842)];
  PdfHatasi? hata;
  final cizilen = <(int, int)>[];
  void Function(ui.Canvas, ui.Size, int)? ressam;

  @override
  Future<List<ui.Size>> bilgi(String yol) async {
    if (hata != null) throw hata!;
    return sayfalar;
  }

  @override
  Future<ui.Image> ciz(String yol, int sayfa, int en) async {
    if (hata != null) throw hata!;
    cizilen.add((sayfa, en));
    final s = sayfalar[sayfa];
    final b = ui.Size(en.toDouble(), (en * s.height / s.width).ceilToDouble());
    final k = ui.PictureRecorder(), c = ui.Canvas(k);
    c.drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
    c.scale(en / s.width);
    ressam?.call(c, s, sayfa);
    return k.endRecording().toImage(b.width.toInt(), b.height.toInt());
  }

  @override
  Future<void> birak() async {}
}

class SahteKamera implements Kamera {
  bool yok = false;
  bool acik = false;
  bool isikAcik = false;
  Uint8List? foto;
  bool cekilemez = false;
  late Future<void> Function(GriResim) kare;

  @override
  Future<KameraGoruntusu> ac(Future<void> Function(GriResim) k) async {
    if (yok) throw const KameraHatasi(yok: true);
    kare = k;
    acik = true;
    return (doku: 0, en: 960.0, boy: 1280.0, ceyrek: 0, isik: true);
  }

  @override
  Future<void> cek(String yol) async {
    if (cekilemez) throw const FileSystemException('kamera');
    File(yol).writeAsBytesSync(foto!);
  }

  @override
  Future<void> isik(bool a) async => isikAcik = a;
  @override
  Future<void> kapat() async => acik = false;
}
