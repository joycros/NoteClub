/// Seçili dile göre tarih, süre ve sıralama yazıları.
library;

import 'dart:typed_data';
import 'dart:ui' show TextDirection;

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../dil/dil.dart';

const _aylar = [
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

const _gunler = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

const _kisaGunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

bool get _turkce => Dil.simdi == Dil.tr;

final _kalipBellegi = <String, DateFormat>{};

/// Seçili dilin tarih kalıbı ("d MMMM" yerine o dilin kendi sırası).
String _kalip(String iskelet, DateTime t) {
  final dil = Dil.simdi.kod;
  final f = _kalipBellegi['$dil $iskelet'] ??= () {
    initializeDateFormatting(dil);
    return DateFormat(iskelet, dil)..useNativeDigits = false;
  }();
  return f.format(t);
}

/// Cümle içinde küçük yazılan ay ve gün adları tek başına dururken büyür.
String _basHarf(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

/// "Aralık 2026"
String ayYili(DateTime t) => _turkce
    ? '${_aylar[t.month - 1]} ${t.year}'
    : _basHarf(_kalip(DateFormat.YEAR_MONTH, t));

/// "21 Aralık" ya da [yil] istenirse "21 Aralık 2025"
String gunAyYazisi(DateTime t, {bool yil = false}) => _turkce
    ? '${t.day} ${_aylar[t.month - 1]}${yil ? ' ${t.year}' : ''}'
    : _kalip(yil ? DateFormat.YEAR_MONTH_DAY : DateFormat.MONTH_DAY, t);

/// Pazartesiden başlayarak gün adları.
List<String> get gunler => _turkce
    ? _gunler
    : [for (var i = 0; i < 7; i++) _basHarf(_kalip('cccc', _hafta(i)))];

/// "Pzt" gibi kısa gün adları.
List<String> get kisaGunler => _turkce
    ? _kisaGunler
    : [
        for (var i = 0; i < 7; i++)
          _basHarf(_kalip('ccc', _hafta(i)).replaceAll('.', '')),
      ];

/// 5 Ocak 2026 bir pazartesidir.
DateTime _hafta(int i) => DateTime(2026, 1, 5 + i);

/// Ondalıklı sayının ayırıcısını dile uydurur: "1,5" ya da "1.5".
String ondalik(String s) => Dil.simdi.virgul ? s.replaceAll('.', ',') : s;

DateTime gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

/// İki gün arasındaki takvim günü farkı (yaz saatinden etkilenmez).
int gunFarki(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// "Bugün", "Dün", "21 Aralık" ya da başka yılsa "21 Aralık 2025".
/// [kucuk] cümle içinde kullanım içindir: "bugün", "dün".
String gunYazisi(DateTime t, {DateTime? simdi, bool kucuk = false}) {
  final n = simdi ?? DateTime.now();
  final fark = gunFarki(t, n);
  if (fark == 0) return kucuk ? 'bugün'.tr : 'Bugün'.tr;
  if (fark == 1) return kucuk ? 'dün'.tr : 'Dün'.tr;
  return gunAyYazisi(t, yil: t.year != n.year);
}

/// "Dün 23:00" gibi.
String gunSaatYazisi(DateTime t) =>
    '${gunYazisi(t)} ${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

/// Dilin kurallarıyla küçük harfe çevirir (Türkçede I, ı olur).
String kucukHarf(String s) => _turkce ? _trKucuk(s) : s.toLowerCase();

String _trKucuk(String s) =>
    s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

const _aksanli =
    'ßàáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿāăąćĉċčďđēĕėęěĝğġģĥħĩīĭįıĵķĸĺļľłńņňŋōŏőœŕŗřśŝşšţťŧũūŭůűųŵŷźżžơưǎǐǒǔǖǘǚǜǟǡǣǧǩǫǭǰǵǹǻǽǿȁȃȅȇȉȋȍȏȑȓȕȗșțȟȧȩȫȭȯȱȳḁḃḅḇḉḋḍḏḑḓḕḗḙḛḝḟḡḣḥḧḩḫḭḯḱḳḵḷḹḻḽḿṁṃṅṇṉṋṍṏṑṓṕṗṙṛṝṟṡṣṥṧṩṫṭṯṱṳṵṷṹṻṽṿẁẃẅẇẉẋẍẏẑẓẕẖẗẘẙạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ';
const _aksansiz =
    'saaaaaaaceeeeiiiidnoooooouuuuytyaaaccccddeeeeegggghhiiiiijkkllllnnnnoooorrrsssstttuuuuuuwyzzzouaiouuuuuaaagkoojgnaaoaaeeiioorruusthaeooooyabbbcdddddeeeeefghhhhhiikkkllllmmmnnnnoooopprrrrsssssttttuuuuuvvwwwwwxxyzzzhtwyaaaaaaaaaaaaeeeeeeeeiioooooooooooouuuuuuuyyyy';

/// Her harfin aksansız hali; aksansız harfin karşılığı kendisidir.
final _sade = () {
  final t = Uint16List.fromList(List.generate(0x1F00, (i) => i));
  for (var i = 0; i < _aksanli.length; i++) {
    t[_aksanli.codeUnitAt(i)] = _aksansiz.codeUnitAt(i);
  }
  return t;
}();

/// Aramada büyük/küçük harf ve aksan farkını yok sayar. Uzunluk değişmez;
/// bulunan yer asıl yazıda da aynı yerdir.
String aramaHali(String s) {
  // Binlerce notun yazısı tek seferde buradan geçer: aksansız yazı kopyalanmaz.
  final k = _trKucuk(s);
  Uint16List? b;
  for (var i = 0; i < k.length; i++) {
    final h = k.codeUnitAt(i);
    if (h < 0xC0 || h >= _sade.length || _sade[h] == h) continue;
    (b ??= Uint16List.fromList(k.codeUnits))[i] = _sade[h];
  }
  return b == null ? k : String.fromCharCodes(b);
}

const _alfabe = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Alfabe sırasıyla karşılaştırır. Türkçede ç, c'den sonra gelir; diğer
/// dillerde aksanlı harf, aksansızının yanında durur.
int adSirala(String a, String b) {
  if (!_turkce) {
    final f = aramaHali(a).compareTo(aramaHali(b));
    return f != 0 ? f : a.compareTo(b);
  }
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
String uzunGun(DateTime t) => _turkce
    ? '${gunAyYazisi(t)}, ${_gunler[t.weekday - 1]}'
    : _basHarf(_kalip(DateFormat.MONTH_WEEKDAY_DAY, t));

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
    0 => 'Bugün'.tr,
    1 => 'Yarın'.tr,
    -1 => 'Dün'.tr,
    _ =>
      gun.year == n.year || gunFarki(n, gun).abs() < 60
          ? uzunGun(gun)
          : gunAyYazisi(gun, yil: true),
  };
}

final _harf = RegExp(r'\p{L}', unicode: true);
final _sagdanHarf = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// Yazının yönü, içindeki ilk harften anlaşılır.
TextDirection yaziYonu(String s) {
  final ilk = _harf.firstMatch(s)?[0];
  return ilk != null && _sagdanHarf.hasMatch(ilk)
      ? TextDirection.rtl
      : TextDirection.ltr;
}
