import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:noteclub/ayarlar/lisanslar.dart';
import 'package:noteclub/cizim/cizim_belgesi.dart';
import 'package:noteclub/cizim/cizim_kodu.dart';
import 'package:noteclub/cizim/kagit.dart';
import 'package:noteclub/cizim/palet.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/gorevler/hatirlatici.dart';
import 'package:noteclub/kilit/kilit.dart';
import 'package:noteclub/kitaplik/klasor_sec.dart';
import 'package:noteclub/notlar/not_icerigi.dart';
import 'package:noteclub/notlar/parcalar/tablo_parcasi.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/resim/resim_icerigi.dart';
import 'package:noteclub/ses/kayit_denetimi.dart';
import 'package:noteclub/ses/ses_icerigi.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/yedek/yedek.dart';

import '../cizim_test.dart' show cizgi, duz;
import '../pdf_resim_test.dart' show SahteGaleri, png;
import '../sahte.dart';
import '../yardimci.dart';

const uzunAd =
    'Elektromanyetik dalgaların yayılması ve kutuplanması üzerine çok uzun not';

/// Bütün ekranlara giden yollar. "~" uzun basma demektir.
/// Çevirisi, içindeki {0} yerine [d] konarak aranır; verilmeyen her şey uyar.
Pattern Function() k(String anahtar, [List<String> d = const []]) => () {
  final p = anahtar.tr.split(RegExp(r'\{\d\}'));
  final y = RegExp(r'\{(\d)\}').allMatches(anahtar.tr).toList();
  final b = StringBuffer('^${RegExp.escape(p.first)}');
  for (var i = 0; i < y.length; i++) {
    final n = int.parse(y[i][1]!);
    b.write(n < d.length ? RegExp.escape(d[n]) : '.*');
    b.write(RegExp.escape(p[i + 1]));
  }
  return RegExp('$b');
};

Future<void> _sonRenkler(WidgetTester t) async {
  // Önceki sayfa, sağdan sola yazılan dillerde diğer yandadır.
  final yon = Dil.simdi.sagdan ? -200.0 : 200.0;
  await t.fling(find.byType(RenkSirasi), Offset(yon, 0), 900);
  await t.pumpAndSettle();
}

Future<void> _imlec(WidgetTester t) => t.imlec(
  t.editor.document.root.children.first.type == TableBlockKeys.type
      ? [0, 0, 0]
      : [0],
);

final yollar = <String, List<Object>>{
  'Ana sayfa': [],
  'Menü': ['Menü'],
  'Özelleştir': ['Menü', 'Ana sayfayı özelleştir'],
  'Çöp kutusu': ['Menü', 'Çöp kutusu'],
  'Çöpteki sayfa': ['Menü', 'Çöp kutusu', 'Çöpteki'],
  'Alan menüsü': [k('Çalışma alanı: {0}')],
  'Alan düzenle': [
    k('Çalışma alanı: {0}'),
    k('{0} alanını düzenle', ['İş']),
  ],
  'Yeni alan': [k('Çalışma alanı: {0}'), 'Yeni çalışma alanı'],
  'Silinen alanlar': [k('Çalışma alanı: {0}'), k('Silinen çalışma alanları')],
  'Arama': ['Ara'],
  'Ekle': ['Ekle'],
  'Yer seçme': ['Ekle', 'Not'],
  'Klasörde yer seçme': ['Ekle', 'Not', RegExp('^Fizik, ')],
  'Uzun adlı boş klasör': ['Ekle', 'Ses', () => RegExp('klasörü, ${'Boş'.tr}')],
  'Yeni görev': ['Ekle', 'Görev'],
  'Gün seçme': ['Ekle', 'Görev', 'Tarih'],
  'Saat seçme': ['Ekle', 'Etkinlik', 'Saat, yok'],
  'Ses ekle': ['Ekle', 'Ses', 'Buraya ekle'],
  'Tara': ['Ekle', 'Tara', 'Buraya ekle'],
  'Kitaplık': ['Kitaplık'],
  'Kitaplık menüsü': ['Kitaplık', 'Kitaplık menüsü'],
  'Yeni klasör': ['Kitaplık', 'Kitaplık menüsü', 'Klasör ekle'],
  'Klasör': ['Kitaplık', 'Fizik'],
  'Seçim': ['Kitaplık', '~Fizik'],
  'Diğer': ['Kitaplık', '~Fizik', 'Diğer'],
  'Klasör düzenle': ['Kitaplık', '~Fizik', 'Diğer', 'Klasörü düzenle'],
  'Taşı': ['Kitaplık', '~Fizik', 'Taşı'],
  'Taşı, alanlar': [
    'Kitaplık',
    '~Fizik',
    'Taşı',
    () => k('{0} yerine dön', ['Alanlar'.tr])(),
  ],
  'Görevler': ['Görevler'],
  'Görev düzenle': [
    'Görevler',
    k('{0}, {1}, düzenle', ['Rapor']),
  ],
  'Takvim': ['Takvim'],
  'Ayarlar': ['Menü', 'Ayarlar'],
  'Klasör renkleri': ['Menü', 'Ayarlar', k('Klasör renkleri')],
  'Kilit ayarı': ['Menü', 'Ayarlar', k('Uygulama kilidi')],
  'Şifre değiştir': [
    'Menü',
    'Ayarlar',
    k('Uygulama kilidi'),
    'Şifreyi değiştir',
  ],
  'Geri yükle': ['Menü', 'Ayarlar', k('Yedekten geri yükle')],
  'Hakkında': ['Menü', 'Ayarlar', k('{uygulama} hakkında')],
  'Gizlilik': ['Menü', 'Ayarlar', k('{uygulama} hakkında'), k('Gizlilik')],
  'Lisanslar': ['Menü', 'Ayarlar', k('{uygulama} hakkında'), k('Lisanslar')],
  'Lisans yazısı': [
    'Menü',
    'Ayarlar',
    k('{uygulama} hakkında'),
    k('Lisanslar'),
    'Inter',
  ],
  'Kilit ekranı': ['Kitaplık', 'Günlük'],
  'Not': ['Kitaplık', uzunAd],
  'Not menüsü': ['Kitaplık', uzunAd, 'Menü#son'],
  'Not simgesi': ['Kitaplık', uzunAd, 'Menü#son', 'Simge ekle'],
  'Not geçmişi': ['Kitaplık', uzunAd, 'Menü#son', 'Sürüm geçmişi'],
  'Not paylaş': ['Kitaplık', uzunAd, 'Menü#son', 'Paylaş'],
  'Çizim': ['Kitaplık', 'Devre'],
  'Kalem kutusu': ['Kitaplık', 'Devre', 'Kalem#iki'],
  'Silgi': ['Kitaplık', 'Devre', 'Silgi#iki'],
  'Seçim aracı': ['Kitaplık', 'Devre', 'Seç#iki'],
  'Çizim menüsü': ['Kitaplık', 'Devre', 'Menü#son'],
  'Kâğıt': ['Kitaplık', 'Devre', 'Menü#son', 'Kâğıt'],
  'Yazdırma seçeneği': ['Kitaplık', 'Devre', 'Menü#son', 'Yazdır'],
  'Sayfalar': ['Kitaplık', 'Devre', 'Menü#son', 'Sayfalar'],
  'Ses sayfası': ['Kitaplık', 'Ders kaydı'],
  'Ses menüsü': ['Kitaplık', 'Ders kaydı', 'Menü#son'],
  'Resim sayfası': ['Kitaplık', 'Tahta'],
  'Silme onayı': ['Kitaplık', '~Fizik', 'Sil'],
  'Dil': ['Menü', 'Ayarlar', k('Dil')],
  'Not + paneli': ['Kitaplık', uzunAd, _imlec, 'Ekle#son'],
  'Yazı biçimi': ['Kitaplık', uzunAd, _imlec, 'Yazı boyu'],
  'Tablo menüsü': ['Kitaplık', 'Tablolu', _imlec, 'Tablo menüsü'],
  'Sütun menüsü': ['Kitaplık', 'Tablolu', _imlec, 'Sütun menüsü'],
  'Şerit düzeni': ['Kitaplık', 'Devre', 'Araç şeridini düzenle'],
  'Bütün renkler': [
    'Kitaplık',
    'Devre',
    'Kalem#iki',
    _sonRenkler,
    'Bütün renkler',
  ],
};

Future<Depo> doluDepo(String tema, {String? dil}) async {
  final d = await depoAc();
  if (dil != null) await d.ayarYaz('dil', dil);
  await d.ayarYaz('tema', tema);
  await d.ayarYaz('kilit_sifre', 'o:4321');
  await d.ayarYaz('kilit_acik', '0');
  final iste = await d.alanEkle('İş');
  await d.alanSec(d.alanlar.first.id);
  await d.alanSil((await d.alanEkle('Eski alan')).id);
  await d.alanSec(d.alanlar.firstWhere((a) => a.id != iste.id).id);
  final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
  await d.klasorEkle('$uzunAd klasörü', renk: VurguRenk.pembe);
  await d.klasorEkle('Alt klasör', ustId: f.id);
  await d.sayfaEkle(SayfaTuru.not, klasorId: f.id, baslik: 'Dalgalar');
  final cop = await d.sayfaEkle(SayfaTuru.not, baslik: 'Çöpteki');
  await d.sil(Secim(sayfalar: {cop.id}));
  final gizli = await d.sayfaEkle(SayfaTuru.not, baslik: 'Günlük');
  await d.kilitle(Secim(sayfalar: {gizli.id}), true);
  final resim = await d.dosyalar.ekle(
    (geciciDosya()..writeAsBytesSync(await png(const Color(0xFF3366CC)))),
  );
  await d.resimSayfasiEkle(
    ResimIcerigi([
      for (var i = 0; i < 3; i++)
        GaleriResmi(
          id: '$i',
          dosya: resim,
          en: 60,
          boy: 40,
          aciklama: i == 1 ? uzunAd : '',
        ),
    ]),
    baslik: 'Tahta',
  );
  await d.sesSayfasiEkle(
    const SesIcerigi(dosya: 'a.m4a', sure: Duration(minutes: 72))
        .notEkle(SesNotu.yeni(const Duration(seconds: 65), uzunAd))
        .isaretle(const Duration(minutes: 3)),
    baslik: 'Ders kaydı',
  );
  final c = await d.sayfaEkle(SayfaTuru.cizim, baslik: 'Devre');
  final b = CizimBelgesi([
    CizimSayfa(
      id: 'a',
      kagit: const Kagit(desen: KagitDeseni.kareli),
      ogeler: [cizgi(duz(const Offset(40, 60), const Offset(300, 200)))],
    ),
    const CizimSayfa(id: 'b'),
  ]);
  await d.cizimKaydet(
    c.id,
    sayfaId: c.id,
    yapi: b.yapi(),
    degisen: {'a': ogeleriYaz(b.sayfalar.first.ogeler), 'b': Uint8List(0)},
    kalan: ['a', 'b'],
  );
  final n = await d.sayfaEkle(
    SayfaTuru.not,
    baslik: uzunAd,
    icerik: belgeYaz(belgeOku('Kırınım ve girişim. ' * 12)),
    ozet: 'Kırınım ve girişim. ' * 12,
  );
  await d.sayfaKaydet(n.id, icerik: belgeYaz(belgeOku('değişti')));
  await d.sayfaEkle(
    SayfaTuru.not,
    baslik: 'Tablolu',
    icerik: belgeYaz(Document.blank()..insert([0], [tabloDugumu(satir: 3)])),
  );
  await d.sayfaSabitle(n.id, true);
  final g = DateTime.now();
  for (var i = -1; i < 4; i++) {
    await d.gorevEkle(
      ad: i == 0 ? 'Rapor' : '$uzunAd $i',
      gun: DateTime(g.year, g.month, g.day + i),
      saat: i.isEven ? 600 : null,
      renk: VurguRenk.values[i + 1],
      etkinlik: i == 2,
    );
  }
  return d;
}

void sahteler() {
  KilitKapisi.ornek = SahteKilit()..parmak_ = true;
  Bildirimler.ornek = SahteBildirimler()..izin = true;
  SesMotoru.ornek = SahteSes();
  KayitDenetimi.ornek = KayitDenetimi(SesMotoru.ornek);
  Cihaz.ornek = SahteCihaz();
  PdfMotoru.ornek = SahtePdf();
  Kamera.ornek = SahteKamera();
  ImagePickerPlatform.instance = SahteGaleri();
  YedekKapisi.ornek = SahteYedek(geciciKlasor())
    ..yedekler = [
      for (var i = 1; i < 4; i++)
        (yol: '$i', zaman: DateTime(2026, 12, 24 - i, 3), boyut: 12000000),
    ];
  final gecici = geciciKlasor();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => gecici.path,
      );
}

/// Verilen boyutta bütün ekranları gezer. Dönen liste bulunan sorunlardır.
void gez(
  String ad,
  Size boyut, {
  double yazi = 1,
  String tema = 'koyu',
  String? dil,
}) {
  setUpAll(() async {
    yaziTipiLisanslariniEkle();
    // Metinler gerçek zamanda bir kez okunup bellekte kalsın.
    await LicenseRegistry.licenses.drain<void>();
  });
  tearDown(() => Dil.simdi = Dil.tr);
  for (final MapEntry(key: ekran, value: yol) in yollar.entries) {
    testWidgets('$ad: $ekran', (t) async {
      sahteler();
      t.platformDispatcher.textScaleFactorTestValue = yazi;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final d = (await t.runAsync(() => doluDepo(tema, dil: dil)))!;
      // Taşmaların hepsi, kaynak satırlarıyla toplanır.
      final sorun = <String>{};
      final eski = FlutterError.onError;
      FlutterError.onError = (x) {
        final y = x.toString();
        final yer = RegExp(r'lib/[^ ]+\.dart:\d+').firstMatch(y)?[0];
        sorun.add('${x.exceptionAsString().split('\n').first} ($yer)');
      };
      addTearDown(() => FlutterError.onError = eski);
      await t.uygulamayiAc(d, boyut: boyut, ust: 24, alt: 20);
      final s = t.ensureSemantics();
      try {
        for (final adim in yol) {
          if (adim is Future<void> Function(WidgetTester)) {
            await adim(t);
          } else {
            await bas(t, adim is Pattern Function() ? adim() : adim as Pattern);
          }
        }
      } finally {
        FlutterError.onError = eski;
      }
      expect(sorun, isEmpty);
      // Not editörünün kendi kutusu adsızdır; düğmelerine ayrıca bakılmıyor.
      if (!const {
        'Not',
        'Not + paneli',
        'Yazı biçimi',
        'Tablo menüsü',
        'Sütun menüsü',
      }.contains(ekran)) {
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      }
      s.dispose();
      await t.pump(const Duration(seconds: 1));
      await t.pumpWidget(const SizedBox());
      await t.ilerle(4);
      await t.runAsync(d.kapat);
    });
  }
}

Future<void> bas(WidgetTester t, Pattern adim) async {
  var a = adim;
  var uzun = false, kez = 1, son = false;
  if (a is String) {
    uzun = a.startsWith('~');
    if (a.endsWith('#iki')) kez = 2;
    son = a.endsWith('#son');
    a = a.replaceAll('~', '').split('#').first;
  }
  Finder bul() {
    final adlar = a is String ? {a.tr, a} : {a};
    for (final f in [
      for (final a in adlar) dugme(a),
      for (final a in adlar)
        a is String ? find.text(a) : find.textContaining(a),
    ]) {
      final n = f.evaluate().length;
      if (n == 0) continue;
      if (!son) return f.first;
      // Sayfanın kendi menüsü en sağdakidir.
      final x = [for (var i = 0; i < n; i++) t.getCenter(f.at(i)).dx];
      return f.at(x.lastIndexOf(x.reduce((a, b) => a > b ? a : b)));
    }
    return dugme(a);
  }

  for (var i = 0; i < kez; i++) {
    var f = bul();
    if (f.evaluate().isEmpty) {
      // Listenin aşağısındadır.
      for (var k = 0; k < 60 && f.evaluate().isEmpty; k++) {
        final pencere = find.descendant(
          of: find.byType(KlasorSecici),
          matching: find.byType(ListView),
        );
        await t.drag(
          pencere.evaluate().isEmpty
              ? find.byType(Scrollable).hitTestable().first
              : pencere,
          const Offset(0, -200),
        );
        await t.ilerle(2);
        f = bul();
      }
    }
    expect(
      f,
      findsOneWidget,
      reason:
          'Bulunamadı: $a; görünen: ${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).take(40).join(' | ')}',
    );
    if (f.hitTestable().evaluate().isEmpty) {
      await t.ensureVisible(f);
      await t.ilerle(2);
      if (f.hitTestable().evaluate().isEmpty) {
        // Alt menünün altında kalmışsa biraz daha kaydırılır.
        await t.drag(
          find.byType(Scrollable).hitTestable().first,
          const Offset(0, -160),
        );
        await t.ilerle(2);
      }
    }
    uzun ? await t.longPress(f) : await t.tap(f);
    await t.ilerle(10);
  }
}
