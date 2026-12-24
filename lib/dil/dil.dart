/// Uygulamanın dili. Kaynak dil Türkçedir: kodda Türkçe yazı durur, `.tr`
/// onu seçili dile çevirir.
library;

import 'dart:ui';

import 'package:flutter/widgets.dart' show WidgetsBinding, Element;

import '../ortak/surum.dart';
import 'metinler/ar.dart';
import 'metinler/bn.dart';
import 'metinler/cs.dart';
import 'metinler/de.dart';
import 'metinler/en.dart';
import 'metinler/es.dart';
import 'metinler/fil.dart';
import 'metinler/fr.dart';
import 'metinler/hi.dart';
import 'metinler/hu.dart';
import 'metinler/id.dart';
import 'metinler/it.dart';
import 'metinler/ja.dart';
import 'metinler/ko.dart';
import 'metinler/ms.dart';
import 'metinler/nl.dart';
import 'metinler/pl.dart';
import 'metinler/pt.dart';
import 'metinler/ro.dart';
import 'metinler/ru.dart';
import 'metinler/sv.dart';
import 'metinler/th.dart';
import 'metinler/ur.dart';
import 'metinler/vi.dart';
import 'metinler/zh.dart';

/// Sayıya göre değişen yazının hangi biçimi kullanılacak?
int _iki(int n) => n == 1 ? 0 : 1;
int _sifirBir(int n) => n <= 1 ? 0 : 1;
int _tek(int n) => 0;
int _lehce(int n) {
  if (n == 1) return 0;
  final a = n % 10, b = n % 100;
  return a >= 2 && a <= 4 && (b < 12 || b > 14) ? 1 : 2;
}

int _cekce(int n) => n == 1
    ? 0
    : n >= 2 && n <= 4
    ? 1
    : 2;
int _romence(int n) => n == 1
    ? 0
    : n == 0 || (n % 100 >= 1 && n % 100 <= 19)
    ? 1
    : 2;

int _rusca(int n) {
  final a = n % 10, b = n % 100;
  if (a == 1 && b != 11) return 0;
  return a >= 2 && a <= 4 && (b < 12 || b > 14) ? 1 : 2;
}

/// Sıfır, bir, iki, 3-10, 11-99 ve yüzler ayrı yazılır.
int _arapca(int n) {
  if (n < 3) return n < 0 ? 5 : n;
  final b = n % 100;
  return b >= 3 && b <= 10
      ? 3
      : b >= 11
      ? 4
      : 5;
}

enum Dil {
  tr('Türkçe', {}, _tek),
  en('English', enMetinler, _iki, virgul: false),
  es('Español', esMetinler, _iki),
  pt('Português (Brasil)', ptMetinler, _sifirBir),
  de('Deutsch', deMetinler, _iki),
  fr('Français', frMetinler, _sifirBir),
  it('Italiano', itMetinler, _iki),
  id('Bahasa Indonesia', idMetinler, _tek),
  ms('Bahasa Melayu', msMetinler, _tek, virgul: false),
  vi('Tiếng Việt', viMetinler, _tek),
  pl('Polski', plMetinler, _lehce),
  nl('Nederlands', nlMetinler, _iki),
  ro('Română', roMetinler, _romence),
  cs('Čeština', csMetinler, _cekce),
  sv('Svenska', svMetinler, _iki),
  hu('Magyar', huMetinler, _iki),
  ru('Русский', ruMetinler, _rusca),
  zh('中文（简体）', zhMetinler, _tek, virgul: false),
  ja('日本語', jaMetinler, _tek, virgul: false),
  ko('한국어', koMetinler, _tek, virgul: false),
  hi('हिन्दी', hiMetinler, _sifirBir, virgul: false),
  ar('العربية', arMetinler, _arapca, virgul: false),
  bn('বাংলা', bnMetinler, _sifirBir, virgul: false),
  ur('اردو', urMetinler, _iki, virgul: false),
  th('ไทย', thMetinler, _tek, virgul: false),
  fil('Filipino', filMetinler, _sifirBir, virgul: false);

  const Dil(this.ad, this.metinler, this.bicim, {this.virgul = true});

  /// Kendi dilindeki adı; listede hep böyle görünür.
  final String ad;

  /// Türkçe yazı → bu dildeki karşılığı. Sayılı yazılarda biçimler `|` ile
  /// ayrılır; hangisinin kullanılacağını [bicim] söyler.
  final Map<String, String> metinler;
  final int Function(int n) bicim;

  /// Ondalık ayırıcı virgül mü, nokta mı?
  final bool virgul;

  String get kod => name;

  /// Sağdan sola mı yazılır?
  bool get sagdan => this == Dil.ar || this == Dil.ur;
  Locale get yer => Locale(name);

  /// Ekranda kullanılan dil.
  static Dil simdi = Dil.tr;

  /// Kullanıcının seçtiği dil ([ayar] boşsa telefonunki); telefonun dili
  /// uygulamada yoksa İngilizce.
  static Dil bul(String? ayar) => _kodla(ayar) ?? telefonunki();

  static Dil telefonunki() => _kodla(telefonDili().languageCode) ?? Dil.en;

  /// Telefonun ayarlarındaki ilk dil; denemelerde değiştirilir.
  static Locale Function() telefonDili = () =>
      PlatformDispatcher.instance.locale;

  static Dil? _kodla(String? kod) =>
      values.where((d) => d.name == kod).firstOrNull;

  String _bul(String anahtar) {
    final s =
        metinler[anahtar] ??
        (this == Dil.tr ? null : Dil.en.metinler[anahtar]) ??
        // "Açık@tema" gibi anahtarda @ sonrası yalnız anlamı ayırır.
        anahtar.split('@').first;
    return s.contains('{u') ? s.replaceAll('{uygulama}', uygulamaAdi) : s;
  }
}

/// Dil değişince açık bütün ekranlar yerinde yeniden yazılır; kullanıcı
/// bulunduğu sayfadan çıkmaz.
void ekranlariYenidenYaz() {
  void gez(Element e) {
    e.markNeedsBuild();
    e.visitChildren(gez);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(gez);
}

extension Ceviri on String {
  /// Yazının seçili dildeki hali.
  String get tr => Dil.simdi._bul(this);

  /// İçinde {0}, {1} olan yazı. Sayılı biçimi [n], verilmezse [degerler]
  /// içindeki ilk sayı seçer.
  String trp(List<Object?> degerler, [int? n]) {
    var s = Dil.simdi._bul(this);
    if (s.contains('|')) {
      final l = s.split('|');
      final sayi = n ?? degerler.whereType<int>().firstOrNull ?? 0;
      s = l[Dil.simdi.bicim(sayi).clamp(0, l.length - 1)];
    }
    return s.replaceAllMapped(
      RegExp(r'\{(\d)\}'),
      (m) => '${degerler[int.parse(m[1]!)]}',
    );
  }
}
