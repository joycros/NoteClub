import 'dart:async';

import 'package:flutter/foundation.dart';

import 'ses_motoru.dart';

/// Bir ses dosyasını dinletir. Aynı anda yalnız bir ses çalar; başka ses
/// başlayınca bu durur ama yerini unutmaz.
class SesCalar extends ChangeNotifier {
  SesCalar(this.yol, {this.sure = Duration.zero, SesMotoru? motor})
    : motor = motor ?? SesMotoru.ornek;

  final SesMotoru motor;
  final String yol;
  Duration sure;
  Duration yer = Duration.zero;
  bool caliyor = false;
  bool bozuk = false;
  double hiz = 1;
  static const hizlar = [1.0, 1.5, 2.0, .75];

  Timer? _saat;
  bool _bitti = false;
  Future<void> _sira = Future.value();

  /// Hızlı dokunuşlarda işler birbirine karışmasın diye sıraya girer.
  Future<void> _yap(Future<void> Function() f) => _sira = _sira.then((_) async {
    if (_bitti) return;
    try {
      await f();
    } on Object catch (e) {
      debugPrint('Ses çalınamadı: $e');
      bozuk = true;
      caliyor = false;
      _saat?.cancel();
    }
    if (!_bitti) notifyListeners();
  });

  Future<void> _hazirla() async {
    if ((await motor.konum()).dosya == yol) return;
    final s = await motor.ac(yol);
    if (s > Duration.zero) sure = s;
    bozuk = false;
    if (yer > Duration.zero && yer < sure) await motor.git(yer);
    if (hiz != 1) await motor.hiz(hiz);
  }

  Future<void> cal() => _yap(() async {
    await _hazirla();
    if (yer >= sure && sure > Duration.zero) {
      yer = Duration.zero;
      await motor.git(yer);
    }
    caliyor = await motor.cal();
    if (caliyor) _izle();
  });

  Future<void> dur() => _yap(() async {
    if ((await motor.konum()).dosya == yol) await motor.dur();
    caliyor = false;
    _saat?.cancel();
  });

  Future<void> calDur() => caliyor ? dur() : cal();

  Future<void> git(Duration d) {
    yer = d < Duration.zero
        ? Duration.zero
        : d > sure
        ? sure
        : d;
    notifyListeners();
    return _yap(() async {
      if ((await motor.konum()).dosya == yol) await motor.git(yer);
    });
  }

  Future<void> hizDegis() {
    hiz = hizlar[(hizlar.indexOf(hiz) + 1) % hizlar.length];
    notifyListeners();
    return _yap(() async {
      if ((await motor.konum()).dosya == yol) await motor.hiz(hiz);
    });
  }

  void _izle() {
    _saat?.cancel();
    var soruluyor = false;
    _saat = Timer.periodic(const Duration(milliseconds: 160), (_) {
      if (soruluyor) return;
      soruluyor = true;
      _yap(() async {
        if (!caliyor) return;
        final k = await motor.konum();
        if (k.dosya != yol) {
          caliyor = false;
        } else if (k.bitti) {
          caliyor = false;
          yer = sure;
        } else {
          caliyor = k.caliyor;
          yer = k.yer > sure ? sure : k.yer;
        }
        if (!caliyor) _saat?.cancel();
      }).whenComplete(() => soruluyor = false);
    });
  }

  @override
  void dispose() {
    _bitti = true;
    _saat?.cancel();
    unawaited(motor.kapat(yol).onError((_, _) {}));
    super.dispose();
  }
}
