import 'dart:async';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../cizim/cizim_sayfasi.dart';
import '../kilit/kilit.dart';
import '../kilit/kilit_ekrani.dart';
import '../notlar/not_sayfasi.dart';
import '../ortak/pencere.dart';
import '../resim/resim_sayfasi.dart';
import '../ses/ses_sayfasi.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

/// Şu an açık sayfalar. Aynı sayfa iki yerde birden açılıp birbirinin
/// üstüne yazmasın diye tutulur.
final _acik = <String, Route<void>>{};

/// Şu an açık olan sayfaların kimlikleri.
Iterable<String> get acikSayfalar =>
    _acik.entries.where((e) => e.value.isActive).map((e) => e.key);

/// Açık sayfayı izleyen yol; kapanınca kayıttan düşer.
Route<void> sayfaYolu(Sayfa s, {bool yeni = false}) {
  final Route<void> r = switch (s.tur) {
    SayfaTuru.not => NotSayfasi.yol(s.id, yeni: yeni),
    SayfaTuru.cizim || SayfaTuru.pdf => CizimSayfasi.yol(s.id, yeni: yeni),
    SayfaTuru.ses => SesSayfasi.yol(s.id),
    SayfaTuru.resim => ResimSayfasi.yol(s.id),
  };
  _acik[s.id] = r;
  // Kilitli sayfa açıkken son uygulamalarda içerik görünmez.
  void uydur() => Kilit.ornek?.gizlemeyiUydur();
  WidgetsBinding.instance.addPostFrameCallback((_) => uydur());
  unawaited(
    r.popped.whenComplete(
      () => WidgetsBinding.instance.addPostFrameCallback((_) => uydur()),
    ),
  );
  return r;
}

/// Sayfayı türüne uygun ekranda açar. Yatay tablette Kitaplık'tan açılan
/// sayfa listenin yanındaki bölmeye gelir.
Future<void> sayfaAc(
  BuildContext context,
  String id, {
  bool yeni = false,
}) async {
  final depo = context.depoOku;
  final s = depo.sayfa(id);
  if (s == null) return;
  if (s.yabanci) {
    bildir(
      context,
      'Bu sayfa daha yeni bir {uygulama} ile yapılmış. Burada açılamıyor ama silinmedi; uygulamayı güncelleyince açılır.'
          .tr,
    );
    return;
  }
  if (_acikSayfayaDon(context, id)) return;
  if (!yeni) {
    final secim = Secim(sayfalar: {id});
    if (!await kilitGec(
      context,
      secim,
      alt: '“{0}” kilitli'.trp([s.gorunenAd]),
    )) {
      return;
    }
  }
  if (!yeni) await depo.sayfaAcildi(id);
  if (!context.mounted) return;
  final kabuk = Kabuk.anahtar.currentState;
  if (kabuk != null && kabuk.bolmedeAcilir(Navigator.of(context))) {
    return kabuk.bolme.ac(sayfaYolu(s, yeni: yeni));
  }
  await Navigator.of(context).push(sayfaYolu(s, yeni: yeni));
}

/// Sayfa zaten açıksa ikincisi açılmaz, açık olana dönülür.
bool _acikSayfayaDon(BuildContext context, String id) {
  final r = _acik[id], n = r?.navigator;
  if (r == null || n == null || !r.isActive) {
    _acik.remove(id);
    return false;
  }
  final kabuk = Kabuk.anahtar.currentState;
  if (n != Navigator.of(context) &&
      kabuk != null &&
      n == kabuk.bolmeOku?.yol.currentState) {
    // Kitaplık'ın yanındaki bölmede açık duruyor.
    Navigator.of(kabuk.context).popUntil((r) => r.isFirst);
    kabuk.sekmeSec(Sekme.kitaplik);
  } else if (n != Navigator.of(context)) {
    bildir(context, 'Bu sayfa yanda zaten açık'.tr);
    return true;
  }
  if (!r.isCurrent) n.popUntil((x) => x == r);
  return true;
}

/// Arkada açık kalmış sayfayı kapatır; son yazılanlar kaydedilir.
void acikSayfayiKapat(String id) {
  final r = _acik.remove(id);
  if (r != null && r.isActive) r.navigator?.removeRoute(r);
}

/// Kitaplık'ın yanındaki bölmede görünen sayfa.
String? bolmedekiSayfa() {
  final son = Kabuk.anahtar.currentState?.bolmeOku?.son;
  if (son == null) return null;
  return _acik.entries.where((e) => e.value == son).firstOrNull?.key;
}
