import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ortak/surum.dart';
import 'dil/dil.dart';
import 'ana/kabuk.dart';
import 'gorevler/hatirlatici.dart';
import 'kilit/kilit.dart';
import 'kilit/kilit_ekrani.dart';
import 'kitaplik/kitaplik_parcalari.dart';
import 'ortak/cihaz.dart';
import 'ortak/duzen.dart';
import 'ortak/hata.dart';
import 'ortak/parcalar.dart';
import 'ortak/pencere.dart';
import 'ortak/renkler.dart';
import 'ortak/simgeler.dart';
import 'ortak/tema.dart';
import 'veri/depo.dart';

class NoteclubUygulamasi extends StatefulWidget {
  const NoteclubUygulamasi({super.key, required this.depo});

  final Depo depo;

  @override
  State<NoteclubUygulamasi> createState() => _NoteclubUygulamasiState();
}

class _NoteclubUygulamasiState extends State<NoteclubUygulamasi>
    with WidgetsBindingObserver {
  TemaSecimi? _bildirilen;

  // MaterialApp'ten önce kurulur ki kilitliyken geri tuşunu ilk o alsın.
  late final Kilit _kilit;
  late final _hatirlatici = Hatirlatici(
    widget.depo,
    Bildirimler.ornek,
    dokunuldu: _bildirimeDokunuldu,
  );

  /// Bildirim, işin durduğu sekmeyi açar.
  void _bildirimeDokunuldu(String? yer) {
    // Uygulama dururken çizim beklenirse geri çağrı hiç çalışmazdı.
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final k = Kabuk.anahtar.currentState;
      if (k == null) return;
      Navigator.of(k.context).popUntil((r) => r.isFirst);
      k.sekmeSec(yer == 'takvim' ? Sekme.takvim : Sekme.gorevler);
    });
  }

  @override
  void initState() {
    super.initState();
    _kilit = Kilit(widget.depo);
    WidgetsBinding.instance.addObserver(this);
    widget.depo.addListener(_temaBildir);
    widget.depo.addListener(_diliDenetle);
    _temaBildir();
    Dil.simdi = Dil.bul(widget.depo.ayar('dil'));
    unawaited(Cihaz.metinleriBildir());
    unawaited(_hatirlatici.basla());
  }

  @override
  void dispose() {
    _hatirlatici.birak();
    _kilit.dispose();
    WidgetsBinding.instance.removeObserver(this);
    widget.depo.removeListener(_temaBildir);
    widget.depo.removeListener(_diliDenetle);
    super.dispose();
  }

  /// Telefonun dili uygulama açıkken değişti.
  @override
  void didChangeLocales(List<Locale>? locales) => _diliDenetle();

  void _diliDenetle() {
    final d = Dil.bul(widget.depo.ayar('dil'));
    if (d == Dil.simdi) return;
    setState(() => Dil.simdi = d);
    ekranlariYenidenYaz();
    unawaited(Cihaz.metinleriBildir());
    unawaited(_hatirlatici.esitle());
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
        title: uygulamaAdi,
        scaffoldMessengerKey: mesajAnahtari,
        debugShowCheckedModeBanner: false,
        theme: _acik,
        darkTheme: _koyu,
        themeMode: TemaSecimi.bul(context.depo.ayar('tema')).mod,
        themeAnimationDuration: Duration.zero,
        locale: Dil.simdi.yer,
        supportedLocales: [for (final d in Dil.values) d.yer],
        localizationsDelegates: const [
          _DuzenleyiciYazilari(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => DuzenAlani(
          duzen: Duzen.bul(MediaQuery.sizeOf(context)),
          child: KilitPerdesi(kilit: _kilit, child: child!),
        ),
        home: Kabuk(),
      ),
    ),
  );
}

/// Not düzenleyicinin kendi yazıları bizim dillerin hepsinde yoktur; ekranda
/// da görünmezler. Olmayan dilde İngilizcesi yüklenir.
class _DuzenleyiciYazilari
    extends LocalizationsDelegate<AppFlowyEditorLocalizations> {
  const _DuzenleyiciYazilari();

  static const _asil = AppFlowyEditorLocalizations.delegate;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppFlowyEditorLocalizations> load(Locale locale) =>
      _asil.load(_asil.isSupported(locale) ? locale : const Locale('en'));

  @override
  bool shouldReload(_DuzenleyiciYazilari old) => false;
}

/// Yedek geri yüklenince uygulama yeni kayıtlarla baştan kurulur.
Future<void> uygulamayiYenile(Depo depo, String mesaj) async {
  // Eski ekranlar tamamen kapansın diye araya bir kare girer.
  runApp(const SizedBox.expand());
  await WidgetsBinding.instance.endOfFrame;
  runApp(NoteclubUygulamasi(key: ObjectKey(depo), depo: depo));
  await WidgetsBinding.instance.endOfFrame;
  final m = mesajAnahtari.currentState;
  if (m != null) bildirimGoster(m, mesaj);
}

/// Kayıt dosyası açılamadığında (örneğin telefon tamamen doluyken) görünür.
class AcilamadiEkrani extends StatelessWidget {
  const AcilamadiEkrani({super.key, required this.yeniden});
  final Future<void> Function() yeniden;

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: Dil.simdi.yer,
    supportedLocales: [for (final d in Dil.values) d.yer],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: temaYap(Renkler.acikTema),
    darkTheme: temaYap(Renkler.koyuTema),
    home: Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              BosYazi(
                simge: S.bilgi,
                baslik: 'Notların açılamadı'.tr,
                alt:
                    'Hiçbir şey silinmedi. Telefonda biraz yer açıp yeniden dene.'
                        .tr,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 220,
                child: AnaDugme('Yeniden dene'.tr, onTap: yeniden),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
