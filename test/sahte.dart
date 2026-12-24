import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/tara/kenar_bul.dart';
import 'package:noteclub/yedek/yedek.dart';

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
  @override
  Future<bool> depolamaIzniGerek() async => false;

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
    String? klasor,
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

  /// Netlemede takılan kamera: hızlı kipte açılmadıkça çekim hiç bitmez.
  bool takilir = false;
  bool hizli = false;
  late Future<void> Function(GriResim) kare;

  @override
  Future<KameraGoruntusu> ac(
    Future<void> Function(GriResim) k, {
    bool hizli = false,
  }) async {
    this.hizli = hizli;
    if (yok) throw const KameraHatasi(yok: true);
    kare = k;
    acik = true;
    return (doku: 0, en: 960.0, boy: 1280.0, ceyrek: 0, isik: true);
  }

  @override
  Future<void> cek(String yol) async {
    if (cekilemez) throw const FileSystemException('kamera');
    if (takilir && !hizli) return Completer<void>().future;
    File(yol).writeAsBytesSync(foto!);
  }

  @override
  Future<void> isik(bool a) async => isikAcik = a;
  @override
  Future<void> kapat() async => acik = false;
}

/// Anahtar deposu ve parmak okuyucusu olmayan kilit tarafı.
class SahteKilit extends KilitKapisi {
  bool parmak_ = false;
  String parmakSonucu = 'vazgec';
  bool telefonKilitli = true;
  bool telefonOnayi = true;
  int parmakSoruldu = 0;
  bool? gizli;
  VoidCallback? disari;

  @override
  void disariyiDinle(VoidCallback f) => disari = f;
  @override
  Future<String> ozet(String sifre) async =>
      'o:${sifre.split('').reversed.join()}';
  @override
  Future<bool> dogrula(String sifre, String kayit) async =>
      await ozet(sifre) == kayit;
  @override
  Future<bool> parmakVar() async => parmak_;
  @override
  Future<String> parmak(String baslik) async {
    parmakSoruldu++;
    return parmakSonucu;
  }

  @override
  Future<bool> telefonKilidiVar() async => telefonKilitli;
  @override
  Future<bool> telefonKilidi(String baslik) async => telefonOnayi;
  @override
  Future<void> gizle(bool g) async => gizli = g;
}

/// Yedeği gerçek zip yerine düz klasör olarak tutar.
class SahteYedek extends YedekKapisi {
  SahteYedek(this.klasor);
  final Directory klasor;
  bool? otomatikAcik;
  Object? hata;
  int icerideSayisi = 0;
  YedekBilgisi bilgi = (veri: 7, sayfa: 1, zaman: DateTime(2026, 12, 23, 23));
  List<IcYedek> yedekler = const [];

  @override
  Future<void> otomatik(bool acik) async => otomatikAcik = acik;
  @override
  Future<YedekDurumu> durum() async => (
    son: DateTime.now().subtract(const Duration(days: 1)),
    hata: null,
    yedekler: yedekler,
  );
  @override
  Future<String> belgelere() async {
    if (hata != null) throw hata!;
    return 'content://yedek/1';
  }

  @override
  Future<void> iceride() async => icerideSayisi++;

  @override
  Future<YedekBilgisi> coz(String yol, String hedef) async {
    if (hata != null) throw hata!;
    kopyala(Directory(yol), Directory(hedef));
    return bilgi;
  }

  static void kopyala(Directory a, Directory b) {
    if (b.existsSync()) b.deleteSync(recursive: true);
    b.createSync(recursive: true);
    for (final e in a.listSync(recursive: true)) {
      final y = '${b.path}${e.path.substring(a.path.length)}';
      if (e is Directory) Directory(y).createSync(recursive: true);
      if (e is File) {
        File(y).parent.createSync(recursive: true);
        e.copySync(y);
      }
    }
  }
}

/// Telefonun bildirimleri; kurulanları aklında tutar.
class SahteBildirimler implements Bildirimler {
  final planli = <int, Hatirlatma>{};
  final olaylar = <String>[];
  bool izin = false;
  bool izinVerir = true;
  bool bozuk = false;
  Set<int> eskiler = {};
  ValueChanged<String?>? dokunuldu;

  @override
  Future<void> kur(ValueChanged<String?> d) async {
    if (bozuk) throw Exception('yok');
    dokunuldu = d;
  }

  @override
  Future<bool> izinVar() async => izin;
  @override
  Future<bool> izinIste() async {
    olaylar.add('izin');
    return izin = izinVerir;
  }

  @override
  Future<void> ayarlariAc() async => olaylar.add('ayarlar');
  @override
  Future<Set<int>> bekleyenler() async => {...eskiler, ...planli.keys};
  @override
  Future<void> planla(Hatirlatma h) async {
    planli[h.no] = h;
    olaylar.add('planla ${h.no}');
  }

  @override
  Future<void> iptal(int no) async {
    planli.remove(no);
    eskiler.remove(no);
    olaylar.add('iptal $no');
  }
}
