import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/ortak/bicim.dart';

void main() {
  final n = DateTime(2026, 12, 23, 18, 44);

  test('gün yazısı', () {
    expect(gunYazisi(DateTime(2026, 12, 23), simdi: n), 'Bugün');
    expect(gunYazisi(DateTime(2026, 12, 22, 23, 59), simdi: n), 'Dün');
    expect(gunYazisi(DateTime(2026, 12, 21), simdi: n), '21 Aralık');
    expect(gunYazisi(DateTime(2025, 12, 23), simdi: n), '23 Aralık 2025');
  });

  test('yaz saati geçişinde gün farkı şaşmaz', () {
    expect(gunFarki(DateTime(2026, 3, 28, 23), DateTime(2026, 3, 29, 1)), 1);
    expect(gunFarki(DateTime(2026, 10, 24), DateTime(2026, 10, 26)), 2);
  });

  test('Türkçe küçük harf ve arama', () {
    expect(kucukHarf('ISPARTA İZMİR'), 'ısparta izmir');
    expect(aramaHali('Çalışma ĞÜŞ İIıi'), 'calisma gus iiii');
  });

  test('arama hali aksansız yazıya, emojiye ve diğer alfabelere dokunmaz', () {
    expect(aramaHali('duz yazi 123'), 'duz yazi 123');
    expect(aramaHali('😀 Ỳ é 漢字 Привет ß'), '😀 y e 漢字 привет s');
    final uzun = 'Kırınım ve girişim 😀 ' * 5000;
    expect(aramaHali(uzun), 'kirinim ve girisim 😀 ' * 5000);
    expect(aramaHali(uzun).length, uzun.length);
  });

  test('Türkçe sıralama', () {
    final l = ['Zeynep', 'çilek', 'Cam', 'ığdır', 'İnci', 'Şeker', 'su', 'dal'];
    l.sort(adSirala);
    expect(l, [
      'Cam',
      'çilek',
      'dal',
      'ığdır',
      'İnci',
      'su',
      'Şeker',
      'Zeynep',
    ]);
  });
}
