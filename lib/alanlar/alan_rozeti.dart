import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';

/// Çalışma alanının gri rozeti: adın ilk harfi ya da seçilen simge.
class AlanRozeti extends StatelessWidget {
  const AlanRozeti({
    super.key,
    required this.ad,
    required this.simge,
    required this.renk,
    this.boyut = 32,
    this.kose,
  });

  final String ad;
  final String? simge;
  final String? renk;
  final double boyut;

  /// Boşsa tam yuvarlak.
  final double? kose;

  static String harf(String ad) {
    final t = ad.trim();
    if (t.isEmpty) return '?';
    final h = t.characters.first;
    return h == 'i' && Dil.simdi == Dil.tr ? 'İ' : h.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final v = secilenSimgeler[simge];
    final c = renk == null ? r.harf : r.ton(VurguRenk.bul(renk));
    return Container(
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: r.harfZemin,
        borderRadius: BorderRadius.circular(kose ?? boyut / 2),
      ),
      child: v != null
          ? Simge(v, boyut: boyut * .58, renk: c)
          : Text(
              harf(ad),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: baslikYazi,
                fontWeight: FontWeight.w700,
                fontSize: boyut * .5,
                height: 1.25,
                color: c,
              ),
            ),
    );
  }
}
