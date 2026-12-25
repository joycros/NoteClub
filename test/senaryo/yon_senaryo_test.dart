import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/cizim/cizim_alani.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/veri/modeller.dart';

import '../yardimci.dart';
import 'senaryo.dart';

/// Sağdan sola yazılan diller: Arapça ve Urduca.
void main() {
  setUpAll(yaziTipleriniYukle);
  tearDown(() => Dil.simdi = Dil.tr);

  Future<Depo> ac(WidgetTester t, String dil, {Size boyut = telefon}) async {
    final d = (await t.runAsync(depoAc))!;
    await t.runAsync(() => d.ayarYaz('dil', dil));
    await t.uygulamayiAc(d, boyut: boyut);
    return d;
  }

  TextDirection yon(WidgetTester t, Finder f) =>
      Directionality.of(t.element(f));

  for (final (i, dil) in ['ar', 'ur'].indexed) {
    ekranda(
      'YO${'${i * 3 + 1}'.padLeft(2, '0')}',
      'Uygulama ${dil == 'ar' ? 'Arapça' : 'Urduca'} açılır, alt menüde '
          'sekmeler arasında gezilir',
      'Menü düğmesi sağda, ilk sekme en sağdadır; yazılar sağa yaslanır',
      (t) async {
        final d = await ac(t, dil);
        expect(yon(t, find.byType(Kabuk)), TextDirection.rtl);
        final en = telefon.width;
        expect(t.getCenter(dugme('Menü'.tr)).dx, greaterThan(en / 2));
        final x = [
          for (final s in ['Ana sayfa', 'Kitaplık', 'Görevler', 'Takvim'])
            t.getCenter(dugme(s.tr)).dx,
        ];
        expect(x, [...x]..sort((a, b) => b.compareTo(a)));
        for (final s in ['Kitaplık', 'Görevler', 'Takvim', 'Ana sayfa']) {
          await t.tap(dugme(s.tr));
          await t.pumpAndSettle();
        }
        await t.runAsync(d.kapat);
      },
    );

    ekranda(
      'YO${'${i * 3 + 2}'.padLeft(2, '0')}',
      '${dil == 'ar' ? 'Arapça' : 'Urduca'} uygulamada nota önce o dilde, '
          'sonra İngilizce bir satır yazılır',
      'O dildeki satır sağdan, İngilizce satır soldan başlar; geri düğmesi '
          'sağdadır',
      (t) async {
        final d = await ac(t, dil);
        final yabanci = 'Ayarlar'.tr;
        final belge = Document.blank()
          ..insert(
            [0],
            [paragraphNode(text: yabanci), paragraphNode(text: 'English line')],
          );
        await t.runAsync(() async {
          await d.sayfaEkle(
            SayfaTuru.not,
            baslik: 'Yon',
            icerik: belgeYaz(belge),
          );
        });
        await t.pumpAndSettle();
        await t.tap(dugme('Kitaplık'.tr));
        await t.pumpAndSettle();
        await t.tap(find.text('Yon').last);
        await t.bekle(200);
        await t.pumpAndSettle();
        final en = telefon.width;
        expect(t.getCenter(dugme('Geri'.tr).last).dx, greaterThan(en / 2));
        final l = t
            .widgetList<RichText>(
              find.descendant(
                of: find.byType(AppFlowyEditor),
                matching: find.byType(RichText),
              ),
            )
            .where((r) => r.text.toPlainText().trim().isNotEmpty);
        TextDirection? y(String s) => l
            .where((r) => r.text.toPlainText() == s)
            .map((r) => r.textDirection)
            .firstOrNull;
        expect(y(yabanci), TextDirection.rtl);
        expect(y('English line'), TextDirection.ltr);
        await t.runAsync(d.kapat);
      },
    );

    ekranda(
      'YO${'${i * 3 + 3}'.padLeft(2, '0')}',
      '${dil == 'ar' ? 'Arapça' : 'Urduca'} uygulamada çizim açılır, soldan '
          'sağa bir çizgi çekilir',
      'Kâğıt ve araçlar aynalanmaz: çizgi parmağın geçtiği yerde durur',
      (t) async {
        final d = await ac(t, dil);
        await t.runAsync(() => d.sayfaEkle(SayfaTuru.cizim, baslik: 'Kroki'));
        await t.pumpAndSettle();
        await t.tap(dugme('Kitaplık'.tr));
        await t.pumpAndSettle();
        await t.tap(find.text('Kroki').last);
        await t.bekle(200);
        await t.pumpAndSettle();
        final alan = find.byType(CizimAlani);
        expect(yon(t, alan), TextDirection.ltr);
        final kalem = await t.startGesture(
          const Offset(100, 400),
          kind: PointerDeviceKind.stylus,
        );
        for (var i = 1; i <= 10; i++) {
          await kalem.moveBy(const Offset(12, 0));
        }
        await kalem.up();
        await t.pump();
        final c = t.widget<CizimAlani>(alan).denetim;
        final r = c.belge.sayfalar.first.ogeler.single.sinir;
        // Kâğıdın sol yarısında başlar, sağa doğru uzar.
        expect(r.left, lessThan(c.belge.sayfalar.first.boyut.width / 2));
        expect(r.width, greaterThan(r.height * 3));
        // Araç şeridi soldan başlar; menülerin yazısı dilin yönündedir.
        await t.tap(dugme('Menü'.tr).last);
        await t.pumpAndSettle();
        expect(yon(t, find.text('Paylaş'.tr)), TextDirection.rtl);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
        await t.runAsync(d.kapat);
      },
    );
  }

  ekranda(
    'YO07',
    'Arapça uygulamada sol menü ekranın kenarından parmakla açılır, dışına '
        'dokunularak kapatılır',
    'Menü sağ kenardan gelir, sağa yapışıktır; kapanınca ana ekran durur',
    (t) async {
      final d = await ac(t, 'ar');
      await t.tap(dugme('Menü'.tr));
      await t.pumpAndSettle();
      final r = t.getRect(dugme('Ayarlar'.tr));
      expect(r.right, greaterThan(telefon.width * .6));
      await t.tapAt(Offset(12, telefon.height / 2));
      await t.pumpAndSettle();
      expect(dugme('Ayarlar'.tr), findsNothing);
      expect(dugme('Kitaplık'.tr), findsOneWidget);
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'YO08',
    'Uygulama açıkken dil Türkçeden Arapçaya, sonra yeniden Türkçeye çevrilir',
    'Ekranın yönü her seferinde yerinde döner, hata çıkmaz',
    (t) async {
      final d = await ac(t, 'tr');
      expect(yon(t, find.byType(Kabuk)), TextDirection.ltr);
      for (final (dil, y) in [
        ('ar', TextDirection.rtl),
        ('tr', TextDirection.ltr),
        ('ur', TextDirection.rtl),
        ('ja', TextDirection.ltr),
      ]) {
        await t.runAsync(() => d.ayarYaz('dil', dil));
        await t.pumpAndSettle();
        expect(yon(t, find.byType(Kabuk)), y, reason: dil);
      }
      await t.runAsync(d.kapat);
    },
  );

  ekranda(
    'YO09',
    'Tablette Arapça açılır',
    'Yan menü sağdadır, içerik solunda kalır',
    (t) async {
      final d = await ac(t, 'ar', boyut: const Size(1280, 800));
      expect(yon(t, find.byType(Kabuk)), TextDirection.rtl);
      expect(t.getCenter(dugme('Kitaplık'.tr).first).dx, greaterThan(640));
      await t.runAsync(d.kapat);
    },
  );
}
