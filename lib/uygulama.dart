import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'kitaplik/not_listesi.dart';
import 'ortak/cihaz.dart';
import 'ortak/renkler.dart';
import 'ortak/tema.dart';
import 'veri/depo.dart';

class NoteclubUygulamasi extends StatefulWidget {
  const NoteclubUygulamasi({super.key, required this.depo});

  final Depo depo;

  @override
  State<NoteclubUygulamasi> createState() => _NoteclubUygulamasiState();
}

class _NoteclubUygulamasiState extends State<NoteclubUygulamasi> {
  TemaSecimi? _bildirilen;

  @override
  void initState() {
    super.initState();
    widget.depo.addListener(_temaBildir);
    _temaBildir();
  }

  @override
  void dispose() {
    widget.depo.removeListener(_temaBildir);
    super.dispose();
  }

  void _temaBildir() {
    final t = TemaSecimi.bul(widget.depo.ayar('tema'));
    if (t == _bildirilen) return;
    _bildirilen = t;
    Cihaz.temaBildir(t.name);
  }

  static final _koyu = temaYap(Renkler.koyuTema);
  static final _acik = temaYap(Renkler.acikTema);

  @override
  Widget build(BuildContext context) => DepoAlani(
    depo: widget.depo,
    child: Builder(
      builder: (context) => MaterialApp(
        title: 'Noteclub',
        debugShowCheckedModeBanner: false,
        theme: _acik,
        darkTheme: _koyu,
        themeMode: TemaSecimi.bul(context.depo.ayar('tema')).mod,
        themeAnimationDuration: Duration.zero,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr'), Locale('en')],
        localizationsDelegates: const [
          AppFlowyEditorLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const NotListesi(),
      ),
    ),
  );
}
