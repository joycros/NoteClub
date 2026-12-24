import 'package:flutter/material.dart';

import '../ortak/renkler.dart';

/// Ekranın bir parçasında, kendi geri düğmesi ve geçmişiyle duran sayfa.
/// İçindeki sayfa kendini küçük bir ekrandaymış gibi görür.
class Bolme extends StatefulWidget {
  const Bolme({super.key, this.ilk, this.bosalinca, this.bos, this.degisince});

  /// Bölme açılırken gösterilecek sayfa.
  final Route<void> Function()? ilk;

  /// Son sayfa da kapanınca.
  final VoidCallback? bosalinca;

  /// Üstteki sayfa her değiştiğinde.
  final VoidCallback? degisince;

  /// Açık sayfa yokken görünen.
  final Widget? bos;

  static BolmeState? of(BuildContext context) =>
      context.findAncestorStateOfType<BolmeState>();

  @override
  State<Bolme> createState() => BolmeState();
}

class BolmeState extends State<Bolme> {
  final yol = GlobalKey<NavigatorState>();
  late final _izle = _Izleyici(_degisti);
  bool dolu = false;
  int _istek = 0;

  /// Bölmenin ekrandaki yeri; menüler buna göre açılır.
  Rect get yer {
    final b = context.findRenderObject()! as RenderBox;
    return b.localToGlobal(Offset.zero) & b.size;
  }

  Route<dynamic>? get son => _izle.son;

  void _degisti(int n) {
    if (widget.degisince case final f?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) f();
      });
    }
    final yeni = n > 1;
    if (yeni == dolu) return;
    dolu = yeni;
    if (!yeni) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !dolu) widget.bosalinca?.call();
      });
    }
  }

  /// Açık sayfayı kapatıp yenisini açar. Açık sayfa kapanmak istemezse (son
  /// yazılanlar kaydedilemediyse) önce ona sorulur.
  Future<void> ac(Route<void> r) async {
    final n = yol.currentState!, i = ++_istek;
    while (dolu) {
      final eski = _izle.son;
      if (!await n.maybePop()) break;
      await eski?.popped;
      if (!mounted || i != _istek) return;
    }
    await n.push(r);
  }

  Future<void> geri() async => yol.currentState?.maybePop();

  @override
  void initState() {
    super.initState();
    if (widget.ilk != null) dolu = true;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) {
      final m = MediaQuery.of(context), t = Theme.of(context);
      // Sayfa geçmişinin perdesi, ekran okuyucuda yandaki listeyi de
      // susturmasın diye bölme ayrı bir bölüm sayılır.
      return Semantics(
        container: true,
        explicitChildNodes: true,
        child: MediaQuery(
          data: m.copyWith(size: k.biggest),
          child: Theme(
            data: t.copyWith(pageTransitionsTheme: _gecissiz),
            child: ClipRect(
              child: Navigator(
                key: yol,
                observers: [_izle],
                onGenerateInitialRoutes: (_, _) => [
                  PageRouteBuilder<void>(
                    pageBuilder: (context, _, _) => ColoredBox(
                      color: context.renk.zemin,
                      child: widget.bos ?? const SizedBox.expand(),
                    ),
                  ),
                  if (widget.ilk != null) widget.ilk!(),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

const _gecissiz = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: _Gecissiz(),
    TargetPlatform.linux: _Gecissiz(),
  },
);

class _Gecissiz extends PageTransitionsBuilder {
  const _Gecissiz();
  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 90);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}

class _Izleyici extends NavigatorObserver {
  _Izleyici(this.degisti);
  final ValueChanged<int> degisti;
  final _l = <Route<dynamic>>[];

  Route<dynamic>? get son => _l.length > 1 ? _l.last : null;

  void _ver() => degisti(_l.length);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? onceki) {
    _l.add(route);
    _ver();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? onceki) {
    _l.remove(route);
    _ver();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? onceki) {
    _l.remove(route);
    _ver();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = _l.indexOf(oldRoute!);
    if (i >= 0 && newRoute != null) _l[i] = newRoute;
    _ver();
  }
}
