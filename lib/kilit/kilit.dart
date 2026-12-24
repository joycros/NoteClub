import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// Kilidin Android tarafı. Denemelerde sahtesi konur.
class KilitKapisi {
  static KilitKapisi ornek = KilitKapisi();
  static const _kanal = MethodChannel('noteclub/kilit');

  /// Uygulama kendi açtığı galeri, dosya ya da paylaşma ekranına geçerken.
  void disariyiDinle(VoidCallback f) => _kanal.setMethodCallHandler((c) async {
    if (c.method == 'disari') f();
  });

  /// Şifrenin geri çevrilemeyen özeti.
  Future<String> ozet(String sifre) async =>
      (await _kanal.invokeMethod<String>('ozet', sifre))!;

  Future<bool> dogrula(String sifre, String kayit) async =>
      await _kanal.invokeMethod<bool>('dogrula', {
        'sifre': sifre,
        'kayit': kayit,
      }) ??
      false;

  Future<bool> parmakVar() => _evet('parmakVar');

  /// "tamam", "vazgec" ya da çok yanlış denenince "cok".
  Future<String> parmak(String baslik) async =>
      await _kanal.invokeMethod<String>('parmak', baslik) ?? 'vazgec';

  Future<bool> telefonKilidiVar() => _evet('telefonKilidiVar');

  Future<bool> telefonKilidi(String baslik) async =>
      await _kanal.invokeMethod<bool>('telefonKilidi', baslik) ?? false;

  Future<void> gizle(bool gizli) async {
    try {
      await _kanal.invokeMethod<void>('gizle', gizli);
    } on MissingPluginException {
      // Denemelerde Android tarafı yoktur.
    }
  }

  Future<bool> _evet(String is_) async {
    try {
      return await _kanal.invokeMethod<bool>(is_) ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}

enum Deneme { dogru, yanlis, bekle }

/// Uygulama kilidi ile tek tek kilitlenen sayfa ve klasörlerin ortak beyni.
/// Şifre tektir; ayarların yanında yalnız özeti durur.
class Kilit extends ChangeNotifier with WidgetsBindingObserver {
  Kilit(this.depo, {DateTime Function()? saat}) : _saat = saat ?? DateTime.now {
    ornek = this;
    _alan = depo.alan.id;
    _kapali = acik;
    WidgetsBinding.instance.addObserver(this);
    KilitKapisi.ornek.disariyiDinle(() => _disarida = true);
    depo.addListener(_depoDegisti);
    gizlemeyiUydur();
  }

  static Kilit? ornek;

  final Depo depo;
  final DateTime Function() _saat;

  static const sureler = [0, 30, 60, 180, 300];

  /// "Hemen", "30 saniye", "3 dakika".
  static String? sureAdi(int sn, {bool sonra = false}) => switch (sn) {
    0 => 'Hemen'.tr,
    30 => sonra ? '30 saniye sonra'.tr : '30 saniye'.tr,
    60 => sonra ? '1 dakika sonra'.tr : '1 dakika'.tr,
    180 => sonra ? '3 dakika sonra'.tr : '3 dakika'.tr,
    300 => sonra ? '5 dakika sonra'.tr : '5 dakika'.tr,
    _ => null,
  };
  static const bekleme = Duration(seconds: 30);

  /// Uygulamanın açtığı ekranda bundan uzun kalınırsa yine şifre sorulur.
  static const disariSiniri = Duration(minutes: 10);

  bool get sifreVar => (depo.ayar('kilit_sifre') ?? '').isNotEmpty;
  bool get acik => sifreVar && depo.ayar('kilit_acik') == '1';
  bool get parmakIzi => depo.ayar('kilit_parmak') != '0';
  bool get onizlemeGizli => depo.ayar('kilit_onizleme') != '0';
  int get hane => depo.ayar('kilit_hane') == '6' ? 6 : 4;
  int get sure => int.tryParse(depo.ayar('kilit_sure') ?? '') ?? 30;

  /// Bütün ekranı kaplayan kilit açık mı?
  bool get kapali => _kapali;
  bool _kapali = false;

  /// Şifresi girilmiş kilitli klasörler; içinden çıkınca unutulur.
  final Set<String> _acikKlasorler = {};

  late String _alan;

  void _depoDegisti() {
    if (depo.alan.id != _alan) {
      _alan = depo.alan.id;
      _acikKlasorler.clear();
    }
    gizlemeyiUydur();
  }

  bool? _gizli;

  void gizlemeyiUydur() {
    final g = (acik && onizlemeGizli) || _kilitliSayfaAcik;
    if (g == _gizli) return;
    _gizli = g;
    unawaited(KilitKapisi.ornek.gizle(g));
  }

  // Sayfa ve klasör kilitleri

  bool _sayfaSorulur(Sayfa? s) =>
      s != null && (s.kilitli || klasorSorulur(s.klasorId));

  bool klasorSorulur(String? id) =>
      depo.kilitliUstler(id).any((k) => !_acikKlasorler.contains(k));

  bool sayfaSorulur(String id) => _sayfaSorulur(depo.sayfa(id));

  /// Seçilenlerde şifresi henüz girilmemiş bir şey var mı?
  bool sorulur(Secim s) {
    if (s.sayfalar.any(sayfaSorulur) || s.klasorler.any(klasorSorulur)) {
      return true;
    }
    // İçinde ayrıca kilitlenmiş bir şey olan klasör de sorulur.
    for (final k in s.klasorler) {
      final altlar = depo.altKlasorler(k);
      if (altlar.any(klasorSorulur) || depo.kilitliSayfaVar(altlar)) {
        return true;
      }
    }
    return false;
  }

  void klasorAcildi(String id) {
    _acikKlasorler.addAll(depo.kilitliUstler(id));
    notifyListeners();
  }

  /// Bu klasörün yolunda olmayanlar yeniden kilitlenir.
  void yalnizYol(String? klasorId) {
    final n = _acikKlasorler.length;
    _acikKlasorler.retainAll(depo.kilitliUstler(klasorId));
    if (n != _acikKlasorler.length) notifyListeners();
  }

  bool get _kilitliSayfaAcik => acikSayfalar.any((id) {
    final s = depo.sayfa(id);
    return s != null && depo.sayfaKilitli(s);
  });

  /// Uygulama kilidi kapalıyken kilitli bir sayfa açık kalmışsa, şifreyi
  /// bilmeyen kişi o sayfayı kapatıp uygulamayı kullanabilir.
  bool get sayfadanCikilabilir => !acik;

  // Arka plan

  DateTime? _cikis;
  final Stopwatch _sayac = Stopwatch();
  bool _disarida = false;
  bool _muaf = false;
  AppLifecycleState? _son;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final onceki = _son;
    _son = state;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden when onceki != AppLifecycleState.paused:
        if (_cikis != null) return;
        _cikis = _saat();
        _sayac
          ..reset()
          ..start();
        _muaf = _disarida;
        _disarida = false;
      case AppLifecycleState.hidden:
      case AppLifecycleState.inactive:
      case AppLifecycleState.resumed:
        // İlk kare çizilmeden karar verilir; notlar bir an bile görünmez.
        _donus();
        if (state == AppLifecycleState.resumed) _disarida = false;
      case AppLifecycleState.detached:
        break;
    }
  }

  void _donus() {
    final c = _cikis;
    if (c == null) return;
    _cikis = null;
    _sayac.stop();
    // Saat geri alınmışsa süre bilinemez, kilitlenir.
    final duvar = _saat().difference(c);
    final gecen = duvar > _sayac.elapsed ? duvar : _sayac.elapsed;
    if (!duvar.isNegative) {
      if (_muaf && gecen < disariSiniri) return;
      if (gecen < Duration(seconds: sure)) return;
    }
    if (acik || _acikKlasorler.isNotEmpty || _kilitliSayfaAcik) kapat();
  }

  void kapat() {
    if (_kapali || !sifreVar) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _kapali = true;
    notifyListeners();
  }

  void ac() {
    if (!_kapali) return;
    _kapali = false;
    notifyListeners();
  }

  /// Şifre girilmeden uygulamaya dönülür; açık kilitli yerler kapanır.
  void kilitliYerleriKapat() {
    _acikKlasorler.clear();
    for (final id in acikSayfalar.toList()) {
      final s = depo.sayfa(id);
      if (s != null && depo.sayfaKilitli(s)) acikSayfayiKapat(id);
    }
    ac();
  }

  /// Kilit açıkken geri tuşu arkadaki sayfalara değil telefona gider.
  @override
  Future<bool> didPopRoute() async {
    if (!_kapali) return false;
    await SystemNavigator.pop();
    return true;
  }

  // Şifre

  Duration get kalanBekleme {
    final b = int.tryParse(depo.ayar('kilit_bekle') ?? '') ?? 0;
    if (b == 0) return Duration.zero;
    final k = DateTime.fromMillisecondsSinceEpoch(b).difference(_saat());
    if (k.isNegative) return Duration.zero;
    // Telefonun saati geri alınırsa bekleme uzayıp gitmesin.
    return k > bekleme ? bekleme : k;
  }

  Future<Deneme> dene(String sifre) async {
    if (kalanBekleme > Duration.zero) return Deneme.bekle;
    if (await KilitKapisi.ornek.dogrula(sifre, depo.ayar('kilit_sifre')!)) {
      await _sifirla();
      return Deneme.dogru;
    }
    final n = (int.tryParse(depo.ayar('kilit_yanlis') ?? '') ?? 0) + 1;
    if (n < 5) {
      await depo.ayarYaz('kilit_yanlis', '$n');
      return Deneme.yanlis;
    }
    await depo.ayarYaz('kilit_yanlis', '0');
    await depo.ayarYaz(
      'kilit_bekle',
      '${_saat().add(bekleme).millisecondsSinceEpoch}',
    );
    return Deneme.bekle;
  }

  Future<void> _sifirla() async {
    await depo.ayarYaz('kilit_yanlis', '0');
    await depo.ayarYaz('kilit_bekle', '0');
  }

  Future<void> sifreKoy(String sifre) async {
    final o = await KilitKapisi.ornek.ozet(sifre);
    await depo.ayarYaz('kilit_hane', '${math.max(4, sifre.length)}');
    await depo.ayarYaz('kilit_sifre', o);
    await _sifirla();
    notifyListeners();
  }

  Future<void> ayarla(String ad, String deger) async {
    await depo.ayarYaz('kilit_$ad', deger);
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    depo.removeListener(_depoDegisti);
    if (ornek == this) ornek = null;
    super.dispose();
  }
}
