import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import 'renkler.dart';

const baslikYazi = 'Baloo2';
const arayuzYazi = 'Inter';
const elYazisi = 'Caveat';

/// Kullanıcının tema seçimi.
enum TemaSecimi {
  sistem('Telefonla aynı'),
  koyu('Koyu@tema'),
  acik('Açık@tema');

  const TemaSecimi(this._ad);
  final String _ad;
  String get ad => _ad.tr;

  ThemeMode get mod => switch (this) {
    TemaSecimi.sistem => ThemeMode.system,
    TemaSecimi.koyu => ThemeMode.dark,
    TemaSecimi.acik => ThemeMode.light,
  };

  static TemaSecimi bul(String? ad) =>
      values.where((t) => t.name == ad).firstOrNull ?? TemaSecimi.sistem;
}

ThemeData temaYap(Renkler r) {
  final temel = ThemeData(
    brightness: r.koyu ? Brightness.dark : Brightness.light,
    fontFamily: arayuzYazi,
    useMaterial3: true,
  );
  final yazi = temel.textTheme.apply(
    fontFamily: arayuzYazi,
    bodyColor: r.yazi,
    displayColor: r.yazi,
  );
  return temel.copyWith(
    extensions: [r],
    scaffoldBackgroundColor: r.zemin,
    canvasColor: r.zemin,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    textTheme: yazi,
    colorScheme: temel.colorScheme.copyWith(
      primary: r.vurgu,
      onPrimary: r.vurguUstu,
      surface: r.zemin,
      onSurface: r.yazi,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: VurguRenk.mavi.acikTon,
      selectionColor: r.yaziSecim,
      selectionHandleColor: VurguRenk.mavi.acikTon,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: r.koyu
          ? const Color(0xFF3A3A3D)
          : const Color(0xFF262628),
      contentTextStyle: const TextStyle(
        fontFamily: arayuzYazi,
        fontSize: 15,
        color: Color(0xFFF2F2F3),
      ),
      actionTextColor: VurguRenk.mavi.acikTon,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      },
    ),
  );
}

/// Durum ve gezinme çubuklarını temaya uydurur.
SystemUiOverlayStyle sistemCubugu(Renkler r) => SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
  statusBarIconBrightness: r.koyu ? Brightness.light : Brightness.dark,
  statusBarBrightness: r.koyu ? Brightness.dark : Brightness.light,
  systemNavigationBarIconBrightness: r.koyu
      ? Brightness.light
      : Brightness.dark,
);
