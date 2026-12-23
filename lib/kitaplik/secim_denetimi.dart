import 'package:flutter/foundation.dart';

import '../veri/depo.dart';

/// Kitaplıkta seçilen sayfa ve klasörleri tutar.
class SecimDenetimi extends ChangeNotifier {
  final Set<String> _sayfalar = {};
  final Set<String> _klasorler = {};
  bool _acik = false;

  bool get acik => _acik;
  int get adet => _sayfalar.length + _klasorler.length;
  Secim get secim =>
      Secim(sayfalar: {..._sayfalar}, klasorler: {..._klasorler});

  bool sayfaSecili(String id) => _sayfalar.contains(id);
  bool klasorSecili(String id) => _klasorler.contains(id);

  void baslat() {
    _acik = true;
    notifyListeners();
  }

  void sayfaDegis(String id) => _degis(_sayfalar, id);
  void klasorDegis(String id) => _degis(_klasorler, id);

  void _degis(Set<String> s, String id) {
    _acik = true;
    if (!s.remove(id)) s.add(id);
    notifyListeners();
  }

  void hepsi(Iterable<String> sayfalar, Iterable<String> klasorler) {
    _sayfalar.addAll(sayfalar);
    _klasorler.addAll(klasorler);
    notifyListeners();
  }

  void bitir() {
    if (!_acik) return;
    _acik = false;
    _sayfalar.clear();
    _klasorler.clear();
    notifyListeners();
  }
}
