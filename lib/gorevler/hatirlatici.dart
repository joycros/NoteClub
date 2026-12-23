import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../ortak/bicim.dart';
import '../ortak/pencere.dart';
import '../veri/depo.dart';

/// Telefona kurulacak tek bir hatırlatma.
@immutable
class Hatirlatma {
  const Hatirlatma({
    required this.no,
    required this.an,
    required this.baslik,
    required this.metin,
    required this.etkinlik,
  });

  final int no;
  final DateTime an;
  final String baslik;
  final String metin;
  final bool etkinlik;

  @override
  bool operator ==(Object other) =>
      other is Hatirlatma &&
      other.no == no &&
      other.an == an &&
      other.baslik == baslik &&
      other.metin == metin;
  @override
  int get hashCode => Object.hash(no, an, baslik, metin);
}

/// Telefonun bildirim tarafı. Denemelerde sahtesi konur.
abstract class Bildirimler {
  static Bildirimler ornek = TelefonBildirimleri();

  Future<void> kur(ValueChanged<String?> dokunuldu);
  Future<bool> izinVar();
  Future<bool> izinIste();
  Future<void> ayarlariAc();
  Future<Set<int>> bekleyenler();
  Future<void> planla(Hatirlatma h);
  Future<void> iptal(int no);
}

class TelefonBildirimleri implements Bildirimler {
  final _p = FlutterLocalNotificationsPlugin();
  AndroidFlutterLocalNotificationsPlugin? get _a => _p
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> kur(ValueChanged<String?> dokunuldu) async {
    await _p.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('bildirim'),
      ),
      onDidReceiveNotificationResponse: (r) => dokunuldu(r.payload),
    );
    // Uygulama kapalıyken bildirime dokunulduysa.
    final a = await _p.getNotificationAppLaunchDetails();
    if (a?.didNotificationLaunchApp ?? false) {
      dokunuldu(a!.notificationResponse?.payload);
    }
  }

  @override
  Future<bool> izinVar() async => await _a?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> izinIste() async =>
      await _a?.requestNotificationsPermission() ?? false;

  @override
  Future<void> ayarlariAc() async => _a?.openAppNotificationSettings();

  @override
  Future<Set<int>> bekleyenler() async => {
    for (final b in await _p.pendingNotificationRequests()) b.id,
  };

  @override
  Future<void> iptal(int no) => _p.cancel(id: no);

  @override
  Future<void> planla(Hatirlatma h) async {
    final tam = await _a?.canScheduleExactNotifications() ?? false;
    await _p.zonedSchedule(
      id: h.no,
      title: h.baslik,
      body: h.metin,
      payload: h.etkinlik ? 'takvim' : 'gorevler',
      // Mutlak an verilir; telefonun saat dilimi ayrıca izlenir.
      scheduledDate: tz.TZDateTime.from(h.an, tz.UTC),
      androidScheduleMode: tam
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'hatirlatma',
          'Hatırlatmalar',
          channelDescription: 'Saatli görev ve etkinlikler',
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
      ),
    );
  }
}

/// Görevlerle telefondaki hatırlatmaları eşit tutar. Her değişiklikten sonra
/// farkı hesaplar; silinen, biten ya da saati değişen işin eski hatırlatması
/// kalmaz.
class Hatirlatici with WidgetsBindingObserver {
  Hatirlatici(this.depo, this.bildirimler, {required this.dokunuldu});

  final Depo depo;
  final Bildirimler bildirimler;
  final ValueChanged<String?> dokunuldu;

  /// Android bir uygulamaya sınırlı sayıda alarm verir; en yakınlar kurulur,
  /// uygulama açıldıkça sıradakiler eklenir.
  static const enCok = 200;

  Map<int, Hatirlatma> _kurulu = {};
  bool _hazir = false;
  bool _calisiyor = false;
  bool _yeniden = false;
  Duration? _dilim;
  DateTime _gun = DateTime.now();
  Timer? _geceyarisi;

  Future<void> basla() async {
    WidgetsBinding.instance.addObserver(this);
    _geceyarisiniBekle();
    try {
      await bildirimler.kur(dokunuldu);
      _hazir = true;
      // Kaydı olmayan eski hatırlatmalar (örneğin yedekten dönünce) kalkar.
      final gerekli = hesapla(DateTime.now()).keys.toSet();
      for (final no in await bildirimler.bekleyenler()) {
        if (!gerekli.contains(no)) await bildirimler.iptal(no);
      }
    } on Object catch (e) {
      // Bildirim kurulamasa da uygulama çalışır.
      debugPrint('Bildirimler kurulamadı: $e');
      return;
    }
    depo.addListener(_degisti);
    await esitle();
  }

  void birak() {
    WidgetsBinding.instance.removeObserver(this);
    depo.removeListener(_degisti);
    _geceyarisi?.cancel();
  }

  void _degisti() => unawaited(esitle());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _gunuDenetle();
    _degisti();
  }

  void _gunuDenetle() {
    final n = DateTime.now();
    if (gunFarki(_gun, n) != 0) {
      _gun = n;
      depo.gunDegisti();
    }
    _geceyarisiniBekle();
  }

  void _geceyarisiniBekle() {
    _geceyarisi?.cancel();
    final n = DateTime.now();
    _geceyarisi = Timer(
      DateTime(n.year, n.month, n.day + 1, 0, 0, 1).difference(n),
      _gunuDenetle,
    );
  }

  Map<int, Hatirlatma> hesapla(DateTime simdi) {
    final l = [
      for (final g in depo.butunGorevler)
        if (!g.bitti && g.an != null && g.an!.isAfter(simdi))
          Hatirlatma(
            no: g.no,
            an: g.an!,
            baslik: g.ad,
            metin:
                '${g.etkinlik ? 'Etkinlik' : 'Görev'}, ${saatYazisi(g.saat!)}',
            etkinlik: g.etkinlik,
          ),
    ]..sort((a, b) => a.an.compareTo(b.an));
    return {for (final h in l.take(enCok)) h.no: h};
  }

  Future<void> esitle() async {
    if (!_hazir) return;
    if (_calisiyor) {
      _yeniden = true;
      return;
    }
    _calisiyor = true;
    try {
      do {
        _yeniden = false;
        final dilim = DateTime.now().timeZoneOffset;
        // Saat dilimi değiştiyse hepsi yeni yerel saate göre yeniden kurulur.
        if (dilim != _dilim) _kurulu = {};
        _dilim = dilim;
        final yeni = hesapla(DateTime.now());
        for (final e in _kurulu.entries) {
          // Zamanı geçmiş olan ekranda duruyor olabilir, ona dokunulmaz.
          if (!yeni.containsKey(e.key) &&
              (e.value.an.isAfter(DateTime.now()) || !_duruyor(e.key))) {
            await bildirimler.iptal(e.key);
          }
        }
        for (final h in yeni.values) {
          if (_kurulu[h.no] != h) await bildirimler.planla(h);
        }
        _kurulu = yeni;
      } while (_yeniden);
    } on Object catch (e) {
      debugPrint('Hatırlatmalar kurulamadı: $e');
      _kurulu = {};
    } finally {
      _calisiyor = false;
    }
  }

  /// İş hâlâ kayıtlı ve bitmemiş mi?
  bool _duruyor(int no) =>
      depo.butunGorevler.any((g) => g.no == no && !g.bitti);
}

/// Saatli iş kaydedilince izin istenir. Reddedilirse iş yine kayıtlıdır;
/// yalnız ne olacağı söylenir.
Future<void> bildirimIzniSor(BuildContext context) async {
  final b = Bildirimler.ornek;
  try {
    if (await b.izinVar() || await b.izinIste()) return;
    if (!context.mounted) return;
    bildir(
      context,
      'Kaydedildi. Bildirim izni kapalı, hatırlatma gelmez.',
      eylem: 'Ayarlar',
      onEylem: b.ayarlariAc,
    );
  } on Object catch (e) {
    debugPrint('Bildirim izni sorulamadı: $e');
  }
}
