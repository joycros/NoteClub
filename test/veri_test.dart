import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/veri/kimlik.dart';
import 'package:noteclub/veri/modeller.dart';

import 'yardimci.dart';

void main() {
  test('kimlikler benzersiz ve zaman sıralı', () async {
    final l = {for (var i = 0; i < 5000; i++) yeniKimlik()};
    expect(l.length, 5000);
    final a = yeniKimlik();
    await Future<void>.delayed(const Duration(milliseconds: 3));
    expect(a.compareTo(yeniKimlik()), lessThan(0));
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(a),
      isTrue,
    );
  });

  test('sayfa ekleme, kaydetme, silme, geri getirme kalıcı', () async {
    final k = geciciKlasor();
    var d = await depoAc(k);
    final s = await d.sayfaEkle(SayfaTuru.not);
    await d.sayfaKaydet(
      s.id,
      baslik: 'Çığ ve İğne',
      icerik: '{"a":1}',
      ozet: "tırnak ' ve \" ile",
    );
    await d.ayarYaz('tema', 'koyu');
    await d.kapat();

    d = await depoAc(k);
    expect(d.sayfalar.single.baslik, 'Çığ ve İğne');
    expect(d.sayfalar.single.ozet, "tırnak ' ve \" ile");
    expect(await d.icerikOku(s.id), '{"a":1}');
    expect(d.ayar('tema'), 'koyu');

    await d.sayfaSil(s.id);
    expect(d.sayfalar, isEmpty);
    await d.sayfaGeriGetir(s.id);
    expect(d.sayfalar, hasLength(1));
    await d.kapat();
  });

  test('olmayan kayda yazmak hata vermez', () async {
    final d = await depoAc();
    await d.sayfaKaydet('yok', baslik: 'x');
    expect(await d.icerikOku('yok'), '');
    expect(d.sayfalar, isEmpty);
    await d.kapat();
  });
}
