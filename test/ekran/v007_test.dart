@Tags(['ekran'])
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ana/kabuk.dart';
import 'package:noteclub/kitaplik/sayfa_ac.dart';
import 'package:noteclub/ortak/cihaz.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/pdf/pdf_ekle.dart';
import 'package:noteclub/pdf/pdf_motoru.dart';
import 'package:noteclub/resim/resim_icerigi.dart';
import 'package:noteclub/ses/kayit_denetimi.dart';
import 'package:noteclub/ses/ses_icerigi.dart';
import 'package:noteclub/ses/ses_motoru.dart';
import 'package:noteclub/tara/kamera.dart';
import 'package:noteclub/tara/perspektif.dart';

import '../sahte.dart';
import '../tarama_test.dart' show sahne;
import '../yardimci.dart';

Future<Uint8List> resim(
  double en,
  double boy,
  void Function(ui.Canvas) f,
) async {
  final k = ui.PictureRecorder();
  f(ui.Canvas(k));
  final i = await k.endRecording().toImage(en.toInt(), boy.toInt());
  return (await i.toByteData(
    format: ui.ImageByteFormat.png,
  ))!.buffer.asUint8List();
}

void tahta(ui.Canvas c, int renk) {
  c.drawColor(Color(renk), BlendMode.src);
  final p = Paint()
    ..color = Colors.white
    ..strokeWidth = 14
    ..style = PaintingStyle.stroke;
  c.drawRect(const Rect.fromLTWH(180, 140, 440, 200), p);
  c.drawLine(
    const Offset(300, 420),
    const Offset(500, 420),
    p..color = const Color(0xFFFFD24A),
  );
}

void yaz(ui.Canvas c, String s, Offset o, double boyut, [bool kalin = false]) {
  TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: boyut,
          height: 1.6,
          fontWeight: kalin ? FontWeight.w600 : FontWeight.w400,
          color: const Color(0xFF161616),
        ),
      ),
      textDirection: TextDirection.ltr,
    )
    ..layout(maxWidth: 460)
    ..paint(c, o);
}

void main() {
  setUpAll(yaziTipleriniYukle);

  for (final tema in ['koyu', 'acik']) {
    testWidgets('v007 $tema', (t) async {
      final gecici = geciciKlasor();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => gecici.path,
          );
      final s = SahteSes();
      SesMotoru.ornek = s;
      KayitDenetimi.ornek = KayitDenetimi(s);
      final kam = Kamera.ornek = SahteKamera();
      Cihaz.ornek = SahteCihaz()
        ..sesler = const [
          (
            adres: 'content://1',
            ad: 'Kimya dersi, 21 Aralık',
            sure: Duration(seconds: 3125),
          ),
          (
            adres: 'content://2',
            ad: 'WhatsApp sesi',
            sure: Duration(seconds: 94),
          ),
          (
            adres: 'content://3',
            ad: 'Kayıt 014',
            sure: Duration(seconds: 1510),
          ),
        ];
      PdfMotoru.ornek = SahtePdf()
        ..sayfalar = List.filled(3, const ui.Size(595, 842))
        ..ressam = (c, b, i) {
          yaz(c, 'Ohm yasası', const Offset(44, 60), 34, true);
          yaz(
            c,
            'Bir dirençten geçen akım, uçlarındaki gerilimle doğru '
            'orantılıdır.\n\nV = I × R',
            const Offset(44, 130),
            21,
          );
        };
      final d = (await t.runAsync(depoAc))!;
      late String ses, res, pdf;
      final kagit = [
        const Offset(95, 180),
        const Offset(460, 145),
        const Offset(515, 760),
        const Offset(65, 775),
      ];
      late Uint8List foto;
      await t.runAsync(() async {
        await d.ayarYaz('tema', tema);
        await d.alanDuzenle(d.alan.id, ad: 'Okul', simge: null, renk: null);
        final f = await d.klasorEkle('Fizik', renk: VurguRenk.sari);
        final e = await d.klasorEkle('Elektrik', ustId: f.id);
        Duration sn(int n) => Duration(seconds: n);
        ses = (await d.sesSayfasiEkle(
          SesIcerigi(dosya: 'a.m4a', sure: sn(2530))
              .isaretle(sn(312))
              .isaretle(sn(1284))
              .notEkle(SesNotu.yeni(sn(45), 'Bugünün konusu gerilim bölücü'))
              .notEkle(
                SesNotu.yeni(
                  sn(312),
                  'Vout = Vin × R2 / (R1 + R2), vizede çıkacak',
                ),
              )
              .notEkle(SesNotu.yeni(sn(1284), 'R2 büyürse Vout da büyür')),
          baslik: 'Elektrik ders kaydı',
          klasorId: e.id,
        )).id;
        final l = <GaleriResmi>[];
        for (final (i, (ad, renk)) in const [
          ('Gerilim bölücü', 0xFF274A3C),
          ('Vout formülü', 0xFF274A3C),
          ('', 0xFF12263A),
          ('Kurduğumuz devre', 0xFF6B5B4A),
          ('', 0xFF3A3A3C),
        ].indexed) {
          final x = File('${gecici.path}/$i.png')
            ..writeAsBytesSync(await resim(800, 560, (c) => tahta(c, renk)));
          l.add(
            GaleriResmi(
              id: '$i',
              dosya: await d.dosyalar.ekle(x),
              en: 800,
              boy: 560,
              aciklama: ad,
            ),
          );
        }
        res = (await d.resimSayfasiEkle(
          ResimIcerigi(l),
          baslik: 'Tahta fotoğrafları',
          klasorId: e.id,
        )).id;
        pdf = (await pdfSayfasiYap(
          d,
          File('${gecici.path}/a.pdf')..writeAsBytesSync([1, 2, 3]),
          baslik: 'Elektrik föyü',
          klasorId: e.id,
        )).id;
        final r = await sahne(kagit);
        foto = (await r.toByteData(
          format: ui.ImageByteFormat.png,
        ))!.buffer.asUint8List();
      });
      kam.foto = foto;
      await t.uygulamayiAc(d);
      final k = Kabuk.anahtar.currentContext!;
      Future<void> resimler() async {
        await t.ilerle(10);
        await t.pumpAndSettle();
      }

      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ses'));
      await t.pumpAndSettle();
      await t.tap(dugme('Okul kitaplığı'));
      await t.bekle();
      await t.cek('v007_${tema}_1_ses_ekle');
      Kabuk.anahtar.currentState!.pencereKapat();
      await t.pumpAndSettle();

      for (final (ad, id) in [
        ('2_ses', ses),
        ('3_resim', res),
        ('4_pdf', pdf),
      ]) {
        sayfaAc(k, id).ignore();
        await t.bekle(200);
        await t.bekle(200);
        await resimler();
        await t.cek('v007_${tema}_$ad');
        Navigator.of(k).popUntil((r) => r.isFirst);
        await t.bekle();
      }

      await t.tap(dugme('Kitaplık'));
      await t.bekle();
      Kabuk.anahtar.currentState!.klasorAc(d.sayfa(ses)!.klasorId);
      await t.bekle(200);
      await resimler();
      await t.cek('v007_${tema}_5_kitaplik');

      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Tara'));
      await t.pumpAndSettle();
      await t.tap(dugme('Okul kitaplığı'));
      await t.gorun(find.text('Belgeyi ekrana sığdır'));
      final gri = (await t.runAsync(() async => griYap(await sahne(kagit))))!;
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => kam.kare(gri));
        await t.pump();
      }
      await t.cek('v007_${tema}_6_tara');
      await t.tap(dugme('Çek'));
      await t.gorun(find.byType(RawImage));
      await t.pumpAndSettle();
      await t.cek('v007_${tema}_7_kose');
      await t.tap(dugme('Vazgeç'));
      await t.bekle();
      await t.tap(dugme('Kapat'));
      await t.bekle();

      await t.tap(dugme('Ekle'));
      await t.pumpAndSettle();
      await t.tap(dugme('Ses'));
      await t.pumpAndSettle();
      await t.tap(dugme('Okul kitaplığı'));
      await t.bekle();
      await t.tap(dugme('Kayda başla'));
      s.kayitSure = const Duration(seconds: 754);
      await t.ilerle(math.max(12, 0));
      await t.cek('v007_${tema}_8_kayit');
      await t.tap(dugme('Geri'));
      await t.ilerle(8);
      await t.cek('v007_${tema}_9_hap');
      KayitDenetimi.ornek.bitir().ignore();
      await t.ilerle(8);
      await t.pumpWidget(const SizedBox());
      await t.bekle();
    });
  }
}
