import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../veri/depo.dart';
import '../veri/dosyalar.dart';
import '../veri/kimlik.dart';
import '../veri/modeller.dart';
import 'ses_icerigi.dart';
import 'ses_motoru.dart';

/// Biten kaydın dosyası; hiç ses alınamadıysa [dosya] boştur.
typedef BitenKayit = ({String? dosya, Duration sure});

/// Uygulamadaki tek ses kaydı. Hangi sayfada olunduğundan bağımsız sürer.
class KayitDenetimi extends ChangeNotifier {
  KayitDenetimi(this.motor);
  static KayitDenetimi ornek = KayitDenetimi(SesMotoru.ornek);

  final SesMotoru motor;
  static const hamUzanti = 'ham';

  /// Kaydın yazıldığı ses sayfası; notun içine kayıtta boştur.
  String? sayfaId;
  String durum = 'yok';
  Duration sure = Duration.zero;

  /// Son ses düzeyleri (0-1); ekrandaki dalga için.
  final List<double> dalga = [];

  bool get suruyor => durum == 'kayit' || durum == 'durakladi';
  bool get duraklatildi => durum == 'durakladi';

  String? _ham;
  Dosyalar? _dosyalar;
  Future<void> Function(BitenKayit)? _bitince;
  Completer<BitenKayit>? _sonuc;
  Timer? _saat;
  bool _soruyor = false;

  /// Yeni bir ham kayıt adı; dosya temizliği onu sayfada yazılı görür.
  static String hamAd() => '${yeniKimlik()}.$hamUzanti';

  Future<void> basla(
    Depo depo, {
    required String ham,
    required String ad,
    String? sayfaId,
    required Future<void> Function(BitenKayit) bitince,
  }) async {
    if (suruyor) throw StateError('Kayıt sürüyor');
    await depo.dosyalar.kok.create(recursive: true);
    await motor.kayitUnut();
    await motor.kayitBasla(depo.dosyalar.dosya(ham).path, ad);
    _bagla(depo, ham, sayfaId, bitince);
    durum = 'kayit';
    sure = Duration.zero;
    notifyListeners();
  }

  void _bagla(
    Depo depo,
    String ham,
    String? sayfa,
    Future<void> Function(BitenKayit) bitince,
  ) {
    _ham = ham;
    _dosyalar = depo.dosyalar;
    sayfaId = sayfa;
    _bitince = bitince;
    _sonuc = Completer();
    dalga.clear();
    _saat?.cancel();
    _saat = Timer.periodic(const Duration(milliseconds: 120), (_) => _sor());
  }

  Future<void> _sor() async {
    if (_soruyor) return;
    _soruyor = true;
    try {
      final d = await motor.kayitDurum();
      if (!suruyor) return;
      durum = d.durum;
      sure = d.sure;
      if (durum == 'kayit') {
        // Kısık sesler de görünsün diye karekök alınır.
        final x = d.seviye / 32767;
        dalga.add(x <= 0 ? 0 : _kok(x));
        if (dalga.length > 160) dalga.removeRange(0, dalga.length - 160);
      }
      // Bildirimden bitirildi ya da telefon kaydı kesti.
      if (!suruyor) await _tamamla();
      notifyListeners();
    } finally {
      _soruyor = false;
    }
  }

  static double _kok(double x) {
    var y = x;
    for (var i = 0; i < 12; i++) {
      y = (y + x / y) / 2;
    }
    return y.clamp(0, 1);
  }

  Future<void> duraklat() async {
    await motor.kayitDuraklat();
    await _sor();
  }

  Future<void> surdur() async {
    await motor.kayitSurdur();
    await _sor();
  }

  /// Kaydı bitirir, sayfaya yazılınca döner.
  Future<BitenKayit> bitir() async {
    final s = _sonuc;
    if (s == null) return (dosya: null, sure: Duration.zero);
    if (suruyor) {
      await motor.kayitBitir();
      if (suruyor) {
        durum = 'bitti';
        await _tamamla();
        notifyListeners();
      }
    }
    return s.future;
  }

  Future<void> _tamamla() async {
    _saat?.cancel();
    final ham = _ham!, d = _dosyalar!, f = _bitince!, s = _sonuc!;
    durum = 'yaziliyor';
    notifyListeners();
    BitenKayit r = (dosya: null, sure: Duration.zero);
    try {
      r = await cevir(motor, d, ham);
      await f(r);
      await d.sil(ham);
    } on Object catch (e) {
      // Ham dosya durur; uygulama yeniden açılınca kurtarılır.
      debugPrint('Kayıt yazılamadı: $e');
      s.completeError(e);
      s.future.ignore();
    }
    await motor.kayitUnut();
    durum = 'yok';
    sayfaId = null;
    _ham = null;
    _bitince = null;
    if (!s.isCompleted) s.complete(r);
    notifyListeners();
  }

  /// Ham kaydı m4a yapar. Çevrilemezse ama içinde ses varsa olduğu gibi
  /// saklanır; hiç ses yoksa dosya boş döner.
  static Future<BitenKayit> cevir(
    SesMotoru motor,
    Dosyalar d,
    String ham,
  ) async {
    final f = d.dosya(ham);
    if (!f.existsSync() || f.lengthSync() < 64) {
      return (dosya: null, sure: Duration.zero);
    }
    final ad = '${yeniKimlik()}.m4a';
    try {
      final sure = await motor.cevir(f.path, d.dosya(ad).path);
      return (dosya: ad, sure: sure);
    } on Object catch (e) {
      debugPrint('Kayıt çevrilemedi: $e');
    }
    final duz = await d.ekle(f, uzanti: 'aac');
    var sure = Duration.zero;
    try {
      sure = await motor.ac(d.dosya(duz).path);
      await motor.kapat();
    } on Object {
      await d.sil(duz);
      rethrow;
    }
    return (dosya: duz, sure: sure);
  }

  /// Ses sayfasının kaydı bitince sayfaya yazan iş.
  static Future<void> Function(BitenKayit) sayfayaYaz(Depo depo, String id) =>
      (k) async {
        if (depo.sayfa(id) != null) {
          await depo.sesDegistir(id, (i) => i.kayitBitti(k.dosya, k.sure));
        } else if (k.dosya != null) {
          // Sayfa bu sırada kalıcı silinmiş; ses kaybolmasın.
          await depo.sesSayfasiEkle(
            SesIcerigi(dosya: k.dosya, sure: k.sure),
            baslik: 'Kurtarılan kayıt'.tr,
          );
        }
      };

  /// Uygulama açılırken: süren kayda yeniden bağlanır, yarım kalmış kayıtları
  /// (telefon kapandı, uygulama kapatıldı) sayfalarına yazar.
  Future<void> kurtar(Depo depo) async {
    if (!depo.dosyalar.kok.existsSync()) return;
    final hamlar = [
      await for (final f in depo.dosyalar.kok.list())
        if (f is File && p.extension(f.path) == '.$hamUzanti')
          p.basename(f.path),
    ];
    if (hamlar.isEmpty) return;
    final d = await motor.kayitDurum();
    for (final ham in hamlar) {
      if (ham == _ham) continue;
      final Sayfa? s = depo.hamKayitli(ham);
      final yaz = s == null ? sayfayaYaz(depo, '') : sayfayaYaz(depo, s.id);
      if (d.yol != null && p.basename(d.yol!) == ham) {
        _bagla(depo, ham, s?.id, yaz);
        durum = 'kayit';
        sure = d.sure;
        await _sor();
        continue;
      }
      try {
        await yaz(await cevir(motor, depo.dosyalar, ham));
        await depo.dosyalar.sil(ham);
      } on Object catch (e) {
        debugPrint('Kayıt kurtarılamadı: $e');
      }
    }
  }

  @override
  void dispose() {
    _saat?.cancel();
    super.dispose();
  }
}

/// "Ses kaydı, 24 Aralık 13.05"
String kayitAdi(DateTime t) => 'Ses kaydı, {0} {1}'.trp([
  gunAyYazisi(t),
  saatYazisi(t.hour * 60 + t.minute),
]);
