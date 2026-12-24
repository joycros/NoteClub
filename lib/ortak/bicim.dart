/// Türkçe tarih ve süre yazıları.
library;

const aylar = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

const gunler = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

const kisaGunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

DateTime gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

/// İki gün arasındaki takvim günü farkı (yaz saatinden etkilenmez).
int gunFarki(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// "Bugün", "Dün", "21 Aralık" ya da başka yılsa "21 Aralık 2025".
String gunYazisi(DateTime t, {DateTime? simdi}) {
  final n = simdi ?? DateTime.now();
  final fark = gunFarki(t, n);
  if (fark == 0) return 'Bugün';
  if (fark == 1) return 'Dün';
  final yil = t.year == n.year ? '' : ' ${t.year}';
  return '${t.day} ${aylar[t.month - 1]}$yil';
}

/// "Dün 23:00" gibi.
String gunSaatYazisi(DateTime t) =>
    '${gunYazisi(t)} ${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

/// Türkçe kurallarla küçük harfe çevirir; aramada kullanılır.
String kucukHarf(String s) =>
    s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

/// Aramada büyük/küçük harf ve Türkçe harf farkını yok sayar.
String aramaHali(String s) {
  const harita = {
    'ı': 'i',
    'ğ': 'g',
    'ü': 'u',
    'ş': 's',
    'ö': 'o',
    'ç': 'c',
    'â': 'a',
    'î': 'i',
    'û': 'u',
  };
  final b = StringBuffer();
  for (final h in kucukHarf(s).split('')) {
    b.write(harita[h] ?? h);
  }
  return b.toString();
}

const _alfabe = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Türkçe alfabe sırasıyla karşılaştırır (ç, c'den sonra gelir).
int turkceSirala(String a, String b) {
  final x = kucukHarf(a), y = kucukHarf(b);
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    if (x[i] == y[i]) continue;
    final p = _alfabe.indexOf(x[i]), q = _alfabe.indexOf(y[i]);
    if (p >= 0 && q >= 0) return p - q;
    if (p >= 0) return 1;
    if (q >= 0) return -1;
    return x.codeUnitAt(i) - y.codeUnitAt(i);
  }
  return x.length - y.length;
}

/// "42:10" ya da bir saatten uzunsa "1:05:09".
String sureYazisi(Duration d) {
  final s = d.inSeconds;
  String iki(int n) => n.toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${iki(s ~/ 60 % 60)}:${iki(s % 60)}'
      : '${s ~/ 60}:${iki(s % 60)}';
}

/// "23 Aralık, Çarşamba"
String uzunGun(DateTime t) =>
    '${t.day} ${aylar[t.month - 1]}, ${gunler[t.weekday - 1]}';

/// Haftanın Pazartesi günü.
DateTime haftaBasi(DateTime t) =>
    DateTime(t.year, t.month, t.day - (t.weekday - 1));

/// Dakikayı "17:00" biçiminde yazar.
String saatYazisi(int dk) =>
    '${'${dk ~/ 60}'.padLeft(2, '0')}:${'${dk % 60}'.padLeft(2, '0')}';

/// Görevlerde gün: "Bugün", "Yarın", "Dün", "26 Aralık, Cumartesi".
String isGunu(DateTime gun, {DateTime? simdi}) {
  final n = simdi ?? DateTime.now();
  return switch (gunFarki(n, gun)) {
    0 => 'Bugün',
    1 => 'Yarın',
    -1 => 'Dün',
    _ =>
      gun.year == n.year || gunFarki(n, gun).abs() < 60
          ? uzunGun(gun)
          : '${gun.day} ${aylar[gun.month - 1]} ${gun.year}',
  };
}
