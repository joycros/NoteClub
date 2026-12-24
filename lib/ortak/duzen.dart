import 'package:flutter/material.dart';

/// Ekranın büyüklüğüne göre üç ayrı yerleşim.
enum Duzen {
  telefon,

  /// Dikey tablet: altta hap menü, tam ekran sayfalar.
  dikey,

  /// Yatay tablet: solda dikey menü, yan yana bölmeler.
  yatay;

  bool get tablet => this != telefon;

  /// Bölünmüş ekranda pencere küçülürse tablette de telefon düzeni gelir.
  static Duzen bul(Size b) => b.shortestSide < 600
      ? telefon
      : b.width > b.height && b.width >= 900
      ? yatay
      : dikey;
}

/// Bütün ekranın düzeni; bölmelerin içindeki sayfalar da bunu görür.
class DuzenAlani extends InheritedWidget {
  const DuzenAlani({super.key, required this.duzen, required super.child});
  final Duzen duzen;

  @override
  bool updateShouldNotify(DuzenAlani e) => e.duzen != duzen;
}

extension DuzenBul on BuildContext {
  Duzen get duzen =>
      dependOnInheritedWidgetOfExactType<DuzenAlani>()?.duzen ?? Duzen.telefon;

  /// Olay işlerken okunur; değişince yeniden çizdirmez.
  Duzen get duzenOku =>
      getInheritedWidgetOfExactType<DuzenAlani>()?.duzen ?? Duzen.telefon;
}

/// Dikey tablette kenarlar telefondakinden bu kadar geniştir.
double ekKenar(BuildContext context) => context.duzen == Duzen.dikey ? 12 : 0;

/// Geniş ekranda uzun satır olmasın diye listeyi ortalayan yan boşluk.
double yanBosluk(double en, {double enCok = 720, double enAz = 0}) =>
    en - enAz * 2 <= enCok ? enAz : (en - enCok) / 2;

/// İçeriği geniş ekranda ortada tutar.
class Ortala extends StatelessWidget {
  const Ortala({super.key, this.enCok = 720, required this.child});
  final double enCok;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, k) => Padding(
      padding: EdgeInsets.symmetric(
        horizontal: yanBosluk(k.maxWidth, enCok: enCok),
      ),
      child: child,
    ),
  );
}
