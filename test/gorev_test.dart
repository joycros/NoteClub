import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/gorevler/saat_sec.dart';
import 'package:noteclub/ortak/bicim.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/takvim/ay_izgarasi.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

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

void main() {
  test('hatırlatma saati telefona yerel yazılır', () {
    expect(
      TelefonBildirimleri.yerelAn(DateTime(2026, 1, 5, 7, 3)),
      '2026-01-05 07:03',
    );
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  final simdi = DateTime.now(), bugun = gunBasi(simdi);
  DateTime gun(int n) => DateTime(bugun.year, bugun.month, bugun.day + n);
  late SahteBildirimler b;
  setUp(() => Bildirimler.ornek = b = SahteBildirimler());

  group('kayıt', () {
    test('ekle, düzenle, bitir, sil, geri koy; yeniden açınca aynı', () async {
      final k = geciciKlasor();
      var d = await depoAc(k);
      final g = await d.gorevEkle(
        ad: '  Ödev  ',
        gun: gun(3),
        saat: 17 * 60,
        renk: VurguRenk.lila,
      );
      expect(g.ad, 'Ödev');
      await d.gorevDuzenle(
        g.id,
        ad: 'Fizik ödevi',
        gun: gun(4),
        saat: null,
        renk: VurguRenk.mavi,
      );
      await d.gorevTamamla(g.id, true);
      await d.kapat();
      d = await depoAc(k);
      final y = d.gorev(g.id)!;
      expect(y.ad, 'Fizik ödevi');
      expect(gunFarki(bugun, y.gun), 4);
      expect(y.saat, isNull);
      expect(y.bitti, isTrue);
      await d.gorevSil(y.id);
      expect(d.butunGorevler, isEmpty);
      await d.gorevKoy(y);
      expect(d.gorev(g.id)!.bitti, isTrue);
      await d.kapat();
    });

    test('gruplar: geciken bugünde kalır, etkinlik karışmaz', () async {
      final d = await depoAc();
      final gec = await d.gorevEkle(ad: 'Geciken', gun: gun(-2));
      await d.gorevEkle(ad: 'Akşam', gun: gun(0), saat: 20 * 60);
      await d.gorevEkle(ad: 'Sabah', gun: gun(0), saat: 8 * 60);
      await d.gorevEkle(ad: 'Saatsiz', gun: gun(0));
      await d.gorevEkle(ad: 'Yarın', gun: gun(1));
      await d.gorevEkle(ad: 'Konser', gun: gun(0), etkinlik: true);
      final biten = await d.gorevEkle(ad: 'Biten', gun: gun(0));
      await d.gorevTamamla(biten.id, true);
      var g = d.gorevGruplari(simdi);
      expect(g.bugun.map((x) => x.ad), [
        'Geciken',
        'Sabah',
        'Akşam',
        'Saatsiz',
      ]);
      expect(g.yaklasan.map((x) => x.ad), ['Yarın']);
      expect(g.tamam, 1);
      await d.gorevTamamla(gec.id, true);
      g = d.gorevGruplari(DateTime.now());
      expect(g.tamam, 2, reason: 'Bugün bitirilen geciken de sayılır');
      expect(d.gununIsleri(bugun).last.ad, 'Biten');
      await d.bitenleriSil();
      expect(d.butunGorevler, hasLength(5));
      await d.kapat();
    });

    test('nokta renkleri: en çok üç, bitenler yok', () async {
      final d = await depoAc();
      for (final r in VurguRenk.values.take(5)) {
        await d.gorevEkle(ad: r.ad, gun: gun(1), renk: r);
      }
      final x = await d.gorevEkle(ad: 'x', gun: gun(2));
      await d.gorevTamamla(x.id, true);
      final m = d.gunRenkleri(gun(0), gun(6));
      expect(m[gun(1)], hasLength(3));
      expect(m[gun(2)], isNull);
      await d.kapat();
    });
  });

  group('tarih', () {
    test('ay ızgarası Pazartesi başlar, bütün günleri içerir', () {
      for (var a = 0; a < 60; a++) {
        final ay = DateTime(2024, 1 + a), ilk = AyIzgarasi.ilkGun(ay);
        expect(ilk.weekday, DateTime.monday);
        final n = AyIzgarasi.haftaSayisi(ay);
        final son = DateTime(ilk.year, ilk.month, ilk.day + n * 7 - 1);
        expect(
          gunFarki(DateTime(ay.year, ay.month + 1, 0), son),
          inInclusiveRange(0, 6),
        );
        expect(gunFarki(ilk, ay), inInclusiveRange(0, 6));
      }
    });

    test('hazır saat geçmişe düşmez', () {
      final n = DateTime(2026, 12, 23, 14, 20);
      expect(hazirSaat(n, n), 15 * 60);
      final gec = DateTime(2026, 12, 23, 23, 10);
      expect(hazirSaat(gec, gec), 23 * 60 + 59);
      expect(hazirSaat(gec, DateTime(2026, 12, 24)), 9 * 60);
    });

    test('gün yazıları', () {
      final n = DateTime(2026, 12, 23);
      expect(isGunu(DateTime(2026, 12, 23), simdi: n), 'Bugün');
      expect(isGunu(DateTime(2026, 12, 24), simdi: n), 'Yarın');
      expect(isGunu(DateTime(2027, 1, 8), simdi: n), '8 Ocak, Cuma');
      expect(isGunu(DateTime(2028, 1, 8), simdi: n), '8 Ocak 2028');
      expect(saatYazisi(17 * 60 + 5), '17:05');
      expect(Gorev.gunOku('bozuk'), DateTime(2000));
    });
  });

  group('hatırlatma', () {
    test('ekleme, saat değiştirme, bitirme ve silme izlenir', () async {
      final d = await depoAc();
      final h = Hatirlatici(d, b, dokunuldu: (_) {});
      b.eskiler = {77};
      await h.basla();
      expect(b.eskiler, isEmpty, reason: 'Sahipsiz hatırlatma kalkar');
      Future<void> bekle() =>
          Future<void>.delayed(const Duration(milliseconds: 20));
      final g = await d.gorevEkle(ad: 'A', gun: gun(1), saat: 600);
      await d.gorevEkle(ad: 'Saatsiz', gun: gun(1));
      await d.gorevEkle(ad: 'Geçmiş', gun: gun(-1), saat: 600);
      await bekle();
      expect(b.planli.keys, [g.no]);
      expect(
        b.planli[g.no]!.an,
        DateTime(gun(1).year, gun(1).month, gun(1).day, 10),
      );
      final n = b.olaylar.length;
      await d.ayarYaz('tema', 'koyu');
      await bekle();
      expect(b.olaylar.length, n, reason: 'İlgisiz değişiklik iş çıkarmaz');
      await d.gorevDuzenle(g.id, ad: 'A', gun: gun(2), saat: 60, renk: g.renk);
      await bekle();
      expect(gunFarki(bugun, b.planli[g.no]!.an), 2);
      await d.gorevTamamla(g.id, true);
      await bekle();
      expect(b.planli, isEmpty);
      await d.gorevTamamla(g.id, false);
      await bekle();
      expect(b.planli, hasLength(1));
      await d.gorevSil(g.id);
      await bekle();
      expect(b.planli, isEmpty);
      h.birak();
      await d.kapat();
    });

    test('çok iş varsa en yakınlar kurulur', () async {
      final d = await depoAc();
      for (var i = 0; i < 260; i++) {
        await d.gorevEkle(ad: '$i', gun: gun(260 - i), saat: 600);
      }
      final h = Hatirlatici(d, b, dokunuldu: (_) {});
      await h.basla();
      expect(b.planli, hasLength(Hatirlatici.enCok));
      expect(
        b.planli.values
            .map((x) => x.an)
            .reduce((a, b) => a.isBefore(b) ? a : b)
            .day,
        gun(1).day,
      );
      h.birak();
      await d.kapat();
    });

    test('bildirim sistemi bozuksa görev yine eklenir', () async {
      final d = await depoAc();
      b.bozuk = true;
      final h = Hatirlatici(d, b, dokunuldu: (_) {});
      await h.basla();
      await d.gorevEkle(ad: 'A', gun: gun(1), saat: 600);
      expect(d.butunGorevler, hasLength(1));
      h.birak();
      await d.kapat();
    });
  });

  group('ekranda', () {
    Future<Depo> ac(WidgetTester t) async {
      final d = await t.runAsync(depoAc) as Depo;
      await t.uygulamayiAc(d);
      return d;
    }

    Future<void> kapa(WidgetTester t, Depo d) async {
      await t.pump(const Duration(seconds: 8));
      await t.pumpWidget(const SizedBox());
      await t.bekle();
      await t.runAsync(d.kapat);
    }

    Future<void> yeni(WidgetTester t, String tur, String ad) async {
      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme(tur));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), ad);
      await t.pump();
    }

    testWidgets('görev eklenir, bitirilir, düzenlenir, silinip geri alınır', (
      t,
    ) async {
      final d = await ac(t);
      await yeni(t, 'Görev', 'Fizik ödevi');
      await t.tap(dugme('Ekle').hitTestable().first);
      await t.bekle();
      expect(d.butunGorevler.single.ad, 'Fizik ödevi');
      expect(find.text('Fizik ödevi'), findsOneWidget);
      expect(b.olaylar, isEmpty, reason: 'Saatsiz görev izin istemez');
      await t.tap(dugme('Görevler'));
      await t.pumpAndSettle();
      expect(find.text('Bugün 1 görevin var'), findsOneWidget);
      await t.tap(dugme('Fizik ödevi, bitir').hitTestable());
      await t.bekle();
      expect(find.text('Bugünkü görevler bitti'), findsOneWidget);
      expect(find.text('1 / 1 tamamlandı'), findsOneWidget);
      await t.tap(dugme(RegExp('Fizik ödevi, Bugün, düzenle')));
      await t.pumpAndSettle();
      expect(find.text('Görevi düzenle'), findsOneWidget);
      await t.tap(dugme('Yarın'));
      await t.pump();
      await t.tap(dugme('Kaydet'));
      await t.bekle();
      expect(gunFarki(bugun, d.butunGorevler.single.gun), 1);
      await t.tap(dugme(RegExp('Fizik ödevi, Yarın, düzenle')));
      await t.pumpAndSettle();
      await t.tap(dugme('Sil'));
      await t.bekle();
      expect(d.butunGorevler, isEmpty);
      await t.tap(find.text('Geri al'));
      await t.bekle();
      expect(d.butunGorevler, hasLength(1));
      await kapa(t, d);
    });

    testWidgets('saat seçilince izin istenir, red görevi bozmaz', (t) async {
      final d = await ac(t);
      b.izinVerir = false;
      await yeni(t, 'Etkinlik', 'Konser');
      await t.tap(dugme('Yarın'));
      await t.pump();
      await t.tap(dugme('Saat, yok'));
      await t.pumpAndSettle();
      await t.tap(dugme('Tamam'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ekle').hitTestable().first);
      await t.bekle();
      final g = d.butunGorevler.single;
      expect(g.etkinlik, isTrue);
      expect(g.saat, hazirSaat(DateTime.now(), gun(1)));
      expect(b.olaylar, contains('izin'));
      expect(find.textContaining('Bildirim izni kapalı'), findsOneWidget);
      await kapa(t, d);
    });

    testWidgets('takvimde seçili güne eklenir, bildirim sekmeyi açar', (
      t,
    ) async {
      final d = await ac(t);
      await t.tap(dugme('Takvim'));
      await t.pumpAndSettle();
      await t.tap(dugme('Sonraki ay'));
      await t.pumpAndSettle();
      final hedef = DateTime(bugun.year, bugun.month + 1, 15);
      await t.tap(dugme(RegExp('^${uzunGun(hedef)}\$')));
      await t.pumpAndSettle();
      await yeni(t, 'Görev', 'Proje');
      await t.tap(dugme('Ekle').hitTestable().first);
      await t.bekle();
      expect(gunFarki(hedef, d.butunGorevler.single.gun), 0);
      expect(find.text('Proje'), findsOneWidget);
      b.dokunuldu!('gorevler');
      await t.pumpAndSettle();
      expect(Kabuk.anahtar.currentState!.sekme, Sekme.gorevler);
      await kapa(t, d);
    });
  });
}
