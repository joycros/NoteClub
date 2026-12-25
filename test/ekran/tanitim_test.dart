@Tags(['ekran'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ornek/ornekler.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';

/// Formüllerin yazı tipleri testte kendiliğinden yüklenmez.
Future<void> _formulYazilari() async {
  final paketler =
      jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())
          as Map<String, Object?>;
  final kok = (paketler['packages']! as List)
      .cast<Map<String, Object?>>()
      .firstWhere((x) => x['name'] == 'flutter_math_fork')['rootUri']!;
  final yer = Directory.fromUri(Uri.parse('$kok/lib/katex_fonts/fonts/'));
  final aileler = <String, List<File>>{};
  for (final f in yer.listSync().whereType<File>()) {
    final ad = f.uri.pathSegments.last.split('-').first;
    (aileler[ad] ??= []).add(f);
  }
  for (final MapEntry(:key, :value) in aileler.entries) {
    final l = FontLoader('packages/flutter_math_fork/$key');
    for (final f in value) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
  }
}

/// Tanıtım sayfası için uygulamanın kendi ekranları; içerik uydurmadır.
/// Resimler TANITIM_CIKTI klasörüne yazılır.
void main() {
  setUpAll(() async {
    await yaziTipleriniYukle();
    await _formulYazilari();
  });
  final yer = Platform.environment['TANITIM_CIKTI'] ?? '/tmp/tanitim';
  const oran = 3.0;

  Future<Depo> hazirla(WidgetTester t) async => (await t.runAsync(() async {
    final d = await depoAc();
    await d.ayarYaz('tema', 'koyu');
    await ornekleriEkle(d);
    for (final (ad, renk, sayfalar) in [
      ('Fizik', VurguRenk.mavi, ['Dalgalar', 'Optik', 'Kuvvet']),
      ('Edebiyat', VurguRenk.pembe, ['Şiir bilgisi', 'Roman özeti']),
      ('Tarifler', VurguRenk.yesil, ['Mercimek çorbası']),
    ]) {
      final k = await d.klasorEkle(ad, renk: renk);
      for (final s in sayfalar) {
        await d.sayfaEkle(SayfaTuru.not, klasorId: k.id, baslik: s);
      }
    }
    for (final (ad, tur) in [
      ('Alışveriş listesi', SayfaTuru.not),
      ('Devre şeması', SayfaTuru.cizim),
      ('Okuma notları', SayfaTuru.not),
    ]) {
      await d.sayfaEkle(tur, baslik: ad);
    }
    final g = DateTime.now();
    DateTime gun(int i) => DateTime(g.year, g.month, g.day + i);
    for (final (ad, i, saat, renk, etkinlik) in [
      ('Fizik ödevini bitir', 0, 17 * 60, VurguRenk.sari, false),
      ('Deney raporunu yaz', 0, 20 * 60, VurguRenk.mavi, false),
      ('Kitapları kütüphaneye bırak', 0, null, VurguRenk.pembe, false),
      ('Doğum günü', 1, 19 * 60, VurguRenk.pembe, true),
      ('Vize konularını tekrar et', 3, 18 * 60, VurguRenk.lila, false),
      ('Proje teslimi', 6, 12 * 60, VurguRenk.yesil, false),
    ]) {
      final x = await d.gorevEkle(
        ad: ad,
        gun: gun(i),
        saat: saat,
        renk: renk,
        etkinlik: etkinlik,
      );
      if (ad.startsWith('Kitap')) await d.gorevTamamla(x.id, true);
    }
    return d;
  }))!;

  Future<void> cek(WidgetTester t, String ad, Size boyut) =>
      t.runAsync(() async {
        final v = RendererBinding.instance.renderViews.first;
        final l = v.debugLayer! as OffsetLayer;
        final i = await l.toImage(Offset.zero & (boyut * oran));
        final b = await i.toByteData(format: ui.ImageByteFormat.png);
        File('$yer/$ad.png').writeAsBytesSync(b!.buffer.asUint8List());
      });

  Future<void> notuAc(WidgetTester t, String ad) async {
    await t.tap(dugme('Kitaplık').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Örnekler').hitTestable().last);
    await t.pumpAndSettle();
    await t.tap(find.textContaining(ad).hitTestable().last);
    for (var i = 0; i < 4; i++) {
      await t.bekle(200);
    }
    await t.pumpAndSettle();
  }

  testWidgets('tanıtım, telefon', (t) async {
    Directory(yer).createSync(recursive: true);
    final d = await hazirla(t);
    Future<void> ac() async {
      await t.pumpWidget(const SizedBox());
      await t.uygulamayiAc(d, oran: oran, alt: 14);
      await t.bekle(300);
    }

    await ac();
    await cek(t, 'ana', telefon);
    await t.tap(dugme('Kitaplık').first);
    await t.pumpAndSettle();
    await cek(t, 'kitaplik', telefon);
    await t.tap(dugme('Görevler'));
    await t.pumpAndSettle();
    await cek(t, 'gorevler', telefon);
    await t.tap(dugme('Takvim'));
    await t.pumpAndSettle();
    await cek(t, 'takvim', telefon);
    await ac();
    await notuAc(t, 'Fizik:');
    await cek(t, 'not', telefon);
    await ac();
    await notuAc(t, 'Çizim örneği');
    await cek(t, 'cizim', telefon);
    await t.tap(dugme('Kalem'));
    await t.pumpAndSettle();
    await cek(t, 'kalem', telefon);
    await t.runAsync(d.kapat);
  });

  testWidgets('tanıtım, tablet', (t) async {
    final d = await hazirla(t);
    const boyut = Size(1280, 800);
    await t.uygulamayiAc(d, boyut: boyut, oran: oran, ust: 28, alt: 14);
    await notuAc(t, 'Çizim örneği');
    await t.tap(dugme('Menü').first);
    await t.pumpAndSettle();
    await t.tap(dugme('Yan yana aç'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).last, 'Düzgün');
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Fizik:').hitTestable().last);
    for (var i = 0; i < 4; i++) {
      await t.bekle(200);
    }
    await t.pumpAndSettle();
    await cek(t, 'tablet', boyut);
    await t.runAsync(d.kapat);
  });
}
