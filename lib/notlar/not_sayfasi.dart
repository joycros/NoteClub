import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../dil/dil.dart';
import '../ortak/duzen.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../tara/tara_sayfasi.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import '../kilit/kilit_ekrani.dart';
import '../kitaplik/kitaplik_islemleri.dart';
import '../kitaplik/sil_onayi.dart';
import '../kitaplik/yan_yana.dart';
import '../ortak/resim_goster.dart';
import '../ortak/secilen_simgeler.dart';
import 'klavye_olaylari.dart';
import 'not_baglantisi.dart';
import 'geri_alma.dart';
import 'not_gorunumu.dart';
import 'not_icerigi.dart';
import 'not_islemleri.dart';
import 'not_menusu.dart';
import 'not_panelleri.dart';
import 'not_paylas.dart';
import 'not_seridi.dart';
import 'parcalar/ac_kapa_parcasi.dart';
import 'parcalar/cizim_parcasi.dart';
import 'parcalar/formul_parcasi.dart';
import 'parcalar/resim_parcasi.dart';
import 'parcalar/ses_parcasi.dart';
import 'surum_gecmisi.dart';

/// Not yazma sayfası. Değişiklikler kendiliğinden kaydedilir.
class NotSayfasi extends StatefulWidget {
  const NotSayfasi({super.key, required this.id, this.yeni = false});

  final String id;
  final bool yeni;

  static Route<void> yol(String id, {bool yeni = false}) => MaterialPageRoute(
    builder: (_) => NotSayfasi(id: id, yeni: yeni),
  );

  @override
  State<NotSayfasi> createState() => _NotSayfasiState();
}

class _NotSayfasiState extends State<NotSayfasi> with WidgetsBindingObserver {
  late final Depo _depo = context.depoOku;
  Sayfa? get _sayfa => _depo.sayfa(widget.id);
  late final _baslik = TextEditingController(text: _sayfa?.baslik ?? '');
  final _baslikOdagi = FocusNode();
  final _yaziOdagi = FocusNode(debugLabel: 'not');

  EditorState? _editor;
  EditorScrollController? _kaydirma;
  StreamSubscription<EditorTransactionValue>? _dinleyici;
  Timer? _kayitSaati;
  bool _degisti = false;

  /// Not açıldığından beri değiştiyse çıkarken son hali geçmişe eklenir.
  bool _acikkenDegisti = false;
  bool _yazilamadi = false;
  bool _bitti = false;
  double _oncekiKlavye = 0;
  final _kaydi = ValueNotifier<bool>(false);

  /// Klavyenin yerinde açık olan panel.
  NotPaneli? _panel;
  double _klavyeBoyu = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_tusBasildi);
    _baslikOdagi.addListener(() {
      if (!_baslikOdagi.hasFocus) return;
      _sonDokunus = DateTime.now();
      // Başlık editörün içinde durduğundan editör odağı kaybettiğini anlamaz;
      // imleci yazıda kalırsa + kutusu klavyenin altında açılır.
      final e = _editor;
      if (e?.selection == null) return;
      _sonSecim = e!.selection;
      if (_panel != null) setState(() => _panel = null);
      e.selection = null;
    });
    _ac();
  }

  Future<void> _ac() async {
    final belge = belgeOku(await _depo.icerikOku(widget.id));
    if (!mounted) return;
    final eski = _editor, eskiKaydirma = _kaydirma;
    await _dinleyici?.cancel();
    final e = EditorState(document: belge)..yinelemeyiKoru();
    _dinleyici = e.transactionStream.listen((d) {
      if (d.$1 == TransactionTime.after) _kaydetSonra();
    });
    final k = EditorScrollController(editorState: e);
    k.offsetNotifier.addListener(
      () => _kaydi.value = k.offsetNotifier.value > 74,
    );
    if (!mounted) return e.dispose();
    e.selectionNotifier.addListener(_secimIzle);
    setState(() {
      _editor = e;
      _kaydirma = k;
      _panel = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !e.isDisposed) {
        e.service.keyboardService
          ?..registerInterceptor(AcKapaSilme())
          ..registerInterceptor(SatirSonu());
      }
    });
    if (eski != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        eskiKaydirma?.dispose();
        eski.dispose();
      });
    } else if (widget.yeni) {
      _baslikOdagi.requestFocus();
    }
  }

  /// Sürüm geçmişinden dönünce sayfayı baştan okur.
  Future<void> _yenidenOku() async {
    _kayitSaati?.cancel();
    _degisti = false;
    _acikkenDegisti = false;
    _baslik.text = _sayfa?.baslik ?? '';
    await _ac();
  }

  void _kaydetSonra() {
    _degisti = true;
    _acikkenDegisti = true;
    _kayitSaati?.cancel();
    _kayitSaati = Timer(const Duration(milliseconds: 500), _kaydet);
  }

  Future<void> _kaydet() async {
    _kayitSaati?.cancel();
    final e = _editor;
    if (!_degisti || e == null || _bitti) return;
    _degisti = false;
    try {
      await _depo.sayfaKaydet(
        widget.id,
        baslik: _baslik.text.trim(),
        icerik: belgeYaz(e.document),
        ozet: belgeOzeti(e.document),
      );
      if (mounted && _yazilamadi) setState(() => _yazilamadi = false);
    } on Object catch (hata) {
      // Yazı bellekte durur; yer açılınca kendiliğinden kaydedilir.
      if (!kayitHatasi(hata)) rethrow;
      _degisti = true;
      if (!mounted) return;
      _kayitSaati = Timer(const Duration(seconds: 4), _kaydet);
      if (!_yazilamadi) {
        setState(() => _yazilamadi = true);
        bildir(context, kayitHatasiYazisi);
      }
    }
  }

  /// Son yazılanlar kaydedilemediyse sormadan çıkılmaz.
  Future<void> _cikmakIstedi() async {
    await _kaydet();
    if (!mounted) return;
    if (_yazilamadi) {
      final evet = await onayla(
        context,
        baslik: 'Kaydedilmeden çıkılsın mı?'.tr,
        metin:
            'Telefonda yer kalmamış olabilir. Çıkarsan son yazdıkların '
                    'kaybolur.'
                .tr,
        evet: 'Yine de çık'.tr,
      );
      if (!evet || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  /// Sayfadan çıkarken: boş kalan yeni not listede yer tutmasın.
  Future<void> _kapat() async {
    final e = _editor;
    if (_bitti || e == null) return;
    if (widget.yeni && _baslik.text.trim().isEmpty && belgeBos(e.document)) {
      _bitti = true;
      _kayitSaati?.cancel();
      await _depo.sayfaYokEt(widget.id);
      return;
    }
    await _kaydet();
    _bitti = true;
    if (!_acikkenDegisti || _degisti) return;
    try {
      await _depo.cikistaSakla(widget.id);
    } on Object catch (hata) {
      // Yer kalmadıysa yalnız eski hal eksik kalır; not kaydedilmiştir.
      if (!kayitHatasi(hata)) rethrow;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_kaydet());
  }

  @override
  void didChangeMetrics() {
    final simdi = _klavye;
    if (simdi != _sonKlavye) {
      if (simdi > _sonKlavye) {
        _iniyor = _inisteDokunuldu = false;
      } else if (!_iniyor) {
        _iniyor = true;
        // İnişin başladığı buraya, yavaş telefonda epey geç gelir.
        _inisteDokunuldu = _yeniParmak?.isActive ?? false;
      }
      _sonKlavye = simdi;
      _inisSaati?.cancel();
      if (_iniyor && simdi > 0) {
        // Kapanmıyor, yalnız boyu değişti (öneri satırı gibi).
        _inisSaati = Timer(const Duration(milliseconds: 500), () {
          _iniyor = _inisteDokunuldu = false;
        });
      }
    }
    // Klavye geri tuşuyla kapanınca şerit de kapansın.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final h = _klavye;
      if (h == 0 && _oncekiKlavye > 0) {
        if (_panel == null) {
          _klavyeKapandi();
        } else if (_inisteDokunuldu) {
          _klavyeyiIste();
        }
      }
      // Yazıya dokununca klavye gelir, panel yerini ona bırakır. Panel
      // açılmadan önce istenmiş, geç gelen klavye ise geri gönderilir.
      if (h > _oncekiKlavye &&
          _panel != null &&
          (_panelAcildi || _panelleDokunuldu)) {
        final gecGeldi =
            !_klavyeliPanel &&
            !_panelleDokunuldu &&
            !_sonDokunus.isAfter(_panelAni) &&
            DateTime.now().difference(_panelAni) < _gecKlavye;
        if (gecGeldi) {
          unawaited(
            SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
          );
        } else {
          setState(() => _panel = null);
        }
      }
      _ortulmesin();
      if (h > _oncekiKlavye) _imleciGoster();
      if (h == 0) _panelAcildi = _panel != null;
      if (h > _klavyeBoyu) _klavyeBoyu = h;
      _oncekiKlavye = h;
    });
  }

  /// Kutu açıkken klavye ekranda kalırsa kutunun üstünü örter. Yavaş telefon
  /// tek bir "kapan" isteğini yutabilir; birkaç kez istenir, yine inmezse
  /// kutu yerini klavyeye bırakır.
  void _ortulmesin() {
    if (_panel == null || _klavye == 0) {
      _ortenSaati?.cancel();
      return;
    }
    if (_ortenSaati?.isActive ?? false) return;
    _ortenSaati = Timer.periodic(const Duration(milliseconds: 700), (saat) {
      if (_panel == null || _klavye == 0) return saat.cancel();
      if (saat.tick <= 3 && !_panelleDokunuldu) {
        unawaited(
          SystemChannels.textInput.invokeMethod<void>('TextInput.hide'),
        );
        return;
      }
      saat.cancel();
      _klavyeliPanel = true;
      _panelAc(null);
      if (_panel != null) setState(() => _panel = null);
    });
  }

  Timer? _ortenSaati;

  double get _klavye {
    final v = View.of(context);
    return v.viewInsets.bottom / v.devicePixelRatio;
  }

  double _sonKlavye = 0;

  /// Klavye en son iniyordu ya da inip kapandı.
  bool _iniyor = false;
  Timer? _inisSaati;

  /// Klavye inmeye başladıktan sonra yazıya yeniden dokunuldu mu. Android,
  /// inmekte olan klavye için gelen isteği yutabilir; klavye kapanınca yeniden
  /// istenir.
  bool _inisteDokunuldu = false;

  /// Ekrana dokunuldu ama yazı daha haber vermedi. Editör, seçimi parmak
  /// değmeden de yeniden bildirebilir; o bildirim klavye istemek değildir.
  bool _parmak = false;
  Timer? _parmakSaati;
  Timer? _yeniParmak;

  void _parmakIndi() {
    _parmakSaati?.cancel();
    _parmak = true;
  }

  /// Yazı, dokunuşu parmak kalkınca haber verir. Haber gelmediyse (sayfa
  /// kaydırıldıysa) dokunuş unutulur. Klavye bu arada inmeye başlamış olabilir;
  /// dokunuş o yüzden inişte değil burada biter.
  void _parmakKalkti() {
    _parmakSaati?.cancel();
    _parmakSaati = Timer(const Duration(milliseconds: 400), () {
      _parmak = false;
    });
  }

  /// Yazıya ya da başlığa dokunuldu, klavye isteniyor.
  void _yaziyaDokunuldu() {
    _sonDokunus = DateTime.now();
    _parmak = false;
    _panelleDokunuldu = _panel != null;
    _yeniParmak?.cancel();
    _yeniParmak = Timer(const Duration(milliseconds: 700), () {});
    if (_iniyor) _inisteDokunuldu = true;
    // Editör, imleç yerinden oynamadıysa klavyeyi yeniden istemez.
    if (_iniyor || _klavye == 0) _klavyeyiIste();
    // Klavye kapanmış sayılmak üzereyken dokunulduysa bekleme uzar.
    if (!_pencereden && (_donusSaati?.isActive ?? false)) _klavyeKapandi();
  }

  /// Editör yazıya bağlandıktan sonra klavyeyi ister; daha önce istenirse
  /// Android klavyeyi indirir.
  void _klavyeyiIste() => scheduleMicrotask(() {
    if (!mounted || _editor?.selection == null && !_baslikOdagi.hasFocus) {
      return;
    }
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.show'));
  });

  /// Bir pencereden dönülünce önce pencerenin klavyesi kapanır, sonra notun
  /// klavyesi açılır; arada imleç kaybolmasın.
  void _klavyeKapandi() {
    _donusSaati?.cancel();
    if (_inisteDokunuldu && !_tuslaYaziyor) _klavyeyiIste();
    if (!_pencereden && !_inisteDokunuldu) {
      // Bazı telefonlar (Samsung) klavye daha açılırken bir an "kapandı" der;
      // kapanırken yazıya yeniden dokunulunca da öyle olur. İkisinde de imleç
      // bırakılırsa klavye gelir gelmez kapanır. Bu yüzden kapandığı ancak bir
      // süre öyle kalınca anlaşılır; yeni dokunulduysa daha uzun beklenir.
      final yeni = DateTime.now().difference(_sonDokunus) < _yeniDokunus;
      _donusSaati = Timer(Duration(milliseconds: yeni ? 900 : 200), () {
        if (_donusBitti() || _tuslaYaziyor) return;
        _klavyeyiKapat();
      });
      return;
    }
    // Yavaş telefonda klavye geç gelir; vazgeçmeden önce bir kez daha istenir.
    _donusSaati = Timer(const Duration(milliseconds: 900), () {
      if (_donusBitti()) return;
      _klavyeyiIste();
      _donusSaati = Timer(const Duration(milliseconds: 2100), () {
        if (_donusBitti()) return;
        _pencereden = _inisteDokunuldu = false;
        if (!_tuslaYaziyor) _klavyeyiKapat();
      });
    });
  }

  /// Klavye geldiyse ya da artık gerekmiyorsa beklemek biter.
  bool _donusBitti() {
    if (mounted && _panel == null && View.of(context).viewInsets.bottom == 0) {
      return false;
    }
    _pencereden = false;
    return true;
  }

  bool _pencereden = false;
  Timer? _donusSaati;

  /// Yazıya son dokunulan an; klavye en geç bu kadar sürede açılmış olur.
  DateTime _sonDokunus = DateTime(0);
  static const _yeniDokunus = Duration(milliseconds: 1200);

  /// Tablete bağlı klavyede yazılmaya başlanınca Android ekrandaki klavyeyi
  /// kendisi indirir. Yazı sürüyor demektir, imleç bırakılmaz.
  DateTime _sonTus = DateTime(0);
  bool get _tuslaYaziyor =>
      DateTime.now().difference(_sonTus) < const Duration(seconds: 3);

  bool _tusBasildi(KeyEvent e) {
    final c = e.character;
    if (e is! KeyUpEvent && c != null && c.codeUnitAt(0) >= 0x20) {
      _sonTus = DateTime.now();
    }
    return false;
  }

  Selection? _oncekiSecim;

  /// Editör, imleç tutamacını 3 saniye sonra aynı seçimi yeniden bildirerek
  /// gizler ve o sırada klavyeyi de çağırır. Klavye istenmemişken gelirse açık
  /// kutuyu kapatır; bu yüzden o bildirimde klavye açılmaz. Editörden önce
  /// çalışır, çünkü dinleyici editör ekrana gelmeden eklenir.
  void _klavyeyiCagirma(EditorState e) {
    final onceki = _oncekiSecim;
    _oncekiSecim = e.selection;
    final dokunuldu =
        e.selectionUpdateReason == SelectionUpdateReason.uiEvent &&
        (_panel == null || _parmak || e.selection != onceki);
    if (e.selection == null || e.selectionExtraInfo != null || dokunuldu) {
      return;
    }
    if (_panel != null) {
      e.selectionExtraInfo = klavyeAcma;
    } else if (e.selection == onceki &&
        View.of(context).viewInsets.bottom == 0) {
      e.selectionExtraInfo = klavyeAcma;
      // Yalnız bu bildirim için; sonra yazılanlar klavyeyle eşlenir.
      scheduleMicrotask(() {
        if (identical(e.selectionExtraInfo, klavyeAcma) && _panel == null) {
          e.selectionExtraInfo = null;
        }
      });
    }
  }

  void _secimIzle() {
    final e = _editor;
    if (e != null) _klavyeyiCagirma(e);
    if (e?.selection == null ||
        e?.selectionUpdateReason != SelectionUpdateReason.uiEvent) {
      return;
    }
    final klavyesiz =
        e!.selectionExtraInfo?[selectionExtraInfoDoNotAttachTextService];
    if (_parmak && klavyesiz != true) return _yaziyaDokunuldu();
    _sonDokunus = DateTime.now();
    if (!_pencereden && (_donusSaati?.isActive ?? false)) _klavyeKapandi();
  }

  /// Klavye açılınca yazının yeri daralır; imleç şeridin altında kalmasın.
  void _imleciGoster() {
    _imlecSaati?.cancel();
    _imlecSaati = Timer(const Duration(milliseconds: 150), () {
      final e = _editor;
      if (!mounted || e == null || e.isDisposed || _panel != null) return;
      if (e.selection?.isCollapsed != true) return;
      final yer = e.selectionRects().lastOrNull;
      if (yer == null) {
        // Eklenen parçalar uzunsa imleç daha çizilmemiş yerde kalmıştır.
        // Listenin ilk sırasında başlık durur.
        final k = _kaydirma?.itemScrollController;
        if (k?.isAttached ?? false) {
          k!.jumpTo(index: e.selection!.end.path.first + 1, alignment: .3);
        }
        return;
      }
      e.scrollService?.startAutoScroll(
        yer.centerRight,
        edgeOffset: e.autoScrollEdgeOffset,
        duration: Duration.zero,
      );
    });
  }

  Timer? _imlecSaati;

  /// Panel açıldıktan sonra klavye tamamen kapandı mı.
  bool _panelAcildi = false;
  DateTime _panelAni = DateTime(0);

  /// Kutu açıkken yazıya dokunuldu; gelen klavye artık istenen klavyedir.
  bool _panelleDokunuldu = false;

  /// Yavaş telefonda, istenen klavyenin en geç gelebileceği süre.
  static const _gecKlavye = Duration(seconds: 5);

  /// Tabletin yüzen şeridi, imleç yokken son yazılan yerde çalışır.
  Selection? _sonSecim;

  void _secimiHazirla() {
    final e = _editor;
    if (e == null || e.selection != null) return;
    final eski = _sonSecim;
    var s = eski;
    if (eski == null ||
        e.getNodeAtPath(eski.start.path) == null ||
        e.getNodeAtPath(eski.end.path) == null) {
      final son = e.document.root.children.lastOrNull;
      if (son == null) return;
      s = Selection.collapsed(
        Position(path: son.path, offset: son.delta?.length ?? 0),
      );
    }
    e.updateSelectionWithReason(
      s,
      reason: SelectionUpdateReason.uiEvent,
      extraInfo: klavyeAcma,
    );
  }

  bool _klavyeliPanel = true;

  void _panelAc(NotPaneli? p) {
    final e = _editor;
    final s = e?.selection;
    if (e == null || s == null) {
      if (p == null && _panel != null) setState(() => _panel = null);
      return;
    }
    final klavyeVar = View.of(context).viewInsets.bottom > 0;
    if (p != null && _panel == null) _klavyeliPanel = klavyeVar;
    if (p == null && !_klavyeliPanel) {
      // Klavyesiz açılan kutu kapanınca klavye çıkmasın.
      setState(() => _panel = null);
      return;
    }
    setState(() => _panel = p);
    if (p != null) {
      _panelAcildi = View.of(context).viewInsets.bottom == 0;
      _panelAni = DateTime.now();
      // Artık istenen kutudur, önceki dokunuş klavyeyi geri çağırmaz.
      _panelleDokunuldu = _inisteDokunuldu = false;
      _yeniParmak?.cancel();
      e.selectionExtraInfo = klavyeAcma;
      e.service.keyboardService?.closeKeyboard();
    } else {
      e.selectionExtraInfo = null;
      e.service.keyboardService?.enableKeyBoard(s);
      _kutudanDon();
    }
  }

  /// Kutudan bir şey seçilince klavye geri istenir. Klavye o an daha iniyorsa
  /// Android isteği yutabilir; imleç bırakılmaz, klavye yeniden istenir.
  void _kutudanDon() {
    _donusSaati?.cancel();
    _inisteDokunuldu = true;
    _donusSaati = Timer(const Duration(milliseconds: 900), () {
      // Seçilen şey bir pencere açtıysa klavye ona karışmasın.
      if (_donusBitti() || ModalRoute.of(context)?.isCurrent == false) return;
      _klavyeyiIste();
    });
  }

  void _klavyeyiKapat() {
    if (_panel != null) setState(() => _panel = null);
    _sonSecim = _editor?.selection ?? _sonSecim;
    _editor?.selection = null;
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_tusBasildi);
    _donusSaati?.cancel();
    _inisSaati?.cancel();
    _yeniParmak?.cancel();
    _parmakSaati?.cancel();
    _ortenSaati?.cancel();
    _imlecSaati?.cancel();
    unawaited(_kapat());
    _dinleyici?.cancel();
    // Sayfa, ekranın döndüğü karede kapanırsa liste yerini bu karenin sonunda
    // bildirir; önce atılırsa atılmış nesneye yazardı.
    final k = _kaydirma;
    WidgetsBinding.instance.addPostFrameCallback((_) => k?.dispose());
    _editor?.dispose();
    _baslik.dispose();
    _baslikOdagi.dispose();
    _yaziOdagi.dispose();
    _kaydi.dispose();
    super.dispose();
  }

  void _baslikBitti() {
    final e = _editor;
    if (e == null) return;
    e.updateSelectionWithReason(
      Selection.collapsed(Position(path: [0])),
      reason: SelectionUpdateReason.uiEvent,
    );
  }

  Future<void> _sil() async {
    _klavyeyiKapat();
    await _kaydet();
    if (!mounted) return;
    if (!await copeOnayi(context, Secim(sayfalar: {widget.id}))) return;
    await _depo.sayfaSil(widget.id);
    if (!mounted) return;
    final depo = _depo;
    final id = widget.id;
    final mesaj = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    bildirimGoster(
      mesaj,
      'Not çöpe atıldı'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => depo.sayfaGeriGetir(id),
    );
  }

  late final _eylemler = NotEylemleri(
    resim: _resimEkle,
    cizim: _cizimEkle,
    ses: _sesEkle,
    tara: _taraEkle,
    baglanti: () =>
        _pencereyle((e, s) => baglantiEkle(context, e, s, buSayfa: widget.id)),
    formul: () => _pencereyle((e, s) async {
      final y = await formulSor(context);
      if (y != null && y.isNotEmpty) {
        await e.parcaEkle(formulDugumu(y), yer: s);
      }
    }),
  );

  Future<void> _cizimEkle() async {
    final e = _editor, s = e?.selection;
    if (e == null || s == null) return;
    _klavyeyiKapat();
    await cizimEkle(context, widget.id, e, (n) async {
      await e.parcaEkle(n, yer: s);
      await _kaydet();
    });
  }

  Future<void> _sesEkle() => _pencereyle((e, s) async {
    final ses = await notaSesSec(context, _sayfa?.gorunenAd ?? '');
    if (ses == null || e.isDisposed) return;
    await e.parcaEkle(sesDugumu(ses), yer: s);
    await _kaydet();
  });

  Future<void> _taraEkle() => _pencereyle((e, s) async {
    final l = await Navigator.of(context).push(TaraSayfasi.yol());
    if (l == null || l.isEmpty || !mounted) return;
    try {
      final dugumler = [
        for (final x in l)
          resimDugumu(await _depo.dosyalar.ekle(x.dosya), en: x.en, boy: x.boy),
      ];
      if (mounted) await e.parcalariEkle(dugumler, yer: s);
    } on Object catch (hata) {
      if (!kayitHatasi(hata)) rethrow;
      if (mounted) bildir(context, kayitHatasiYazisi);
    }
  });

  /// İmleci saklar, klavyeyi kapatıp pencere açan işi yapar; vazgeçilirse
  /// imleç eski yerine döner.
  Future<void> _pencereyle(
    Future<void> Function(EditorState e, Selection s) is_,
  ) async {
    final e = _editor;
    final s = e?.selection;
    if (e == null || s == null) return;
    final klavyesiz =
        context.duzenOku.tablet && View.of(context).viewInsets.bottom == 0;
    _klavyeyiKapat();
    await is_(e, s);
    if (!mounted || e.isDisposed) return;
    final y = e.selection ?? s;
    if (e.getNodeAtPath(y.start.path) == null ||
        e.getNodeAtPath(y.end.path) == null) {
      return;
    }
    if (klavyesiz) {
      _sonSecim = y;
      return;
    }
    _pencereden = true;
    _klavyeKapandi();
    e.updateSelectionWithReason(
      y,
      reason: SelectionUpdateReason.uiEvent,
      // Yazıya dokunulmadı; "Yapıştır" baloncuğu kendiliğinden açılmasın.
      extraInfo: const {selectionExtraInfoDisableFloatingToolbar: true},
    );
    e.service.keyboardService?.enableKeyBoard(y);
    _imleciGoster();
  }

  Future<void> _resimEkle() => _pencereyle((e, s) async {
    try {
      final l = await ImagePicker().pickMultiImage(
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      final dugumler = <Node>[];
      for (final x in l) {
        final f = File(x.path);
        final b = await resimBoyutu(f);
        final ad = await _depo.dosyalar.ekle(f);
        dugumler.add(
          resimDugumu(ad, en: b.width.round(), boy: b.height.round()),
        );
      }
      if (mounted) await e.parcalariEkle(dugumler, yer: s);
    } on Object catch (hata, iz) {
      debugPrint('Resim eklenemedi: $hata\n$iz');
      if (mounted) {
        bildir(
          context,
          kayitHatasi(hata) ? kayitHatasiYazisi : 'Resim eklenemedi'.tr,
        );
      }
    }
  });

  Future<void> _menu() async {
    final s = _sayfa;
    if (s == null) return;
    _klavyeyiKapat();
    final is_ = await sayfaMenusu(
      context,
      s,
      ust: MediaQuery.paddingOf(context).top + 64,
      yazdir: true,
    );
    if (is_ == null || !mounted) return;
    await _kaydet();
    if (!mounted) return;
    final secim = Secim(sayfalar: {widget.id});
    switch (is_) {
      case SayfaIsi.tamEkran || SayfaIsi.yanYana:
        await pencereIsiYap(context, is_.pencere!, widget.id);
      case SayfaIsi.simge:
        await sayfaSimgesiSec(context, widget.id);
      case SayfaIsi.sabitle:
        await _depo.sayfaSabitle(widget.id, !s.sabit);
        if (mounted) {
          bildir(
            context,
            s.sabit ? 'Sabitleme kaldırıldı'.tr : 'Sabitlendi'.tr,
          );
        }
      case SayfaIsi.tasi:
        await secimiTasi(context, secim, acik: true);
      case SayfaIsi.kilit:
        await kilidiDegistir(context, secim, !s.kilitli, acik: true);
      case SayfaIsi.paylas:
        await notuPaylas(context, _sayfa ?? s);
      case SayfaIsi.yazdir:
        await notuYazdir(context, _sayfa ?? s);
      case SayfaIsi.kopyala:
        await secimiKopyala(context, secim);
      case SayfaIsi.gecmis:
        final dondu = await Navigator.of(
          context,
        ).push(SurumGecmisi.yol(widget.id));
        if (dondu == true && mounted) await _yenidenOku();
      case SayfaIsi.sil:
        await _sil();
    }
  }

  double _panelBoyu(BuildContext context) {
    final m = MediaQuery.sizeOf(context).height;
    return (_klavyeBoyu < 200 ? 392.0 : _klavyeBoyu).clamp(240.0, m * .5);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final e = _editor;
    final altBosluk = MediaQuery.viewInsetsOf(context).bottom;
    final hap = context.duzen.tablet && altBosluk == 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: PopScope(
        canPop: !_yazilamadi && _panel == null,
        onPopInvokedWithResult: (cikti, _) {
          if (cikti) return;
          _panel != null ? _klavyeyiKapat() : _cikmakIstedi();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: e == null
              ? const SizedBox.expand()
              : Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Listener(
                              onPointerDown: (_) => _parmakIndi(),
                              onPointerUp: (_) => _parmakKalkti(),
                              onPointerCancel: (_) => _parmakKalkti(),
                              child: _yaziAlani(r, e),
                            ),
                          ),
                          PositionedDirectional(
                            start: 0,
                            end: 0,
                            top: 0,
                            child: _ustCubuk(r, e),
                          ),
                          if (hap) ..._yuzenSerit(e),
                        ],
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: e.selectionNotifier,
                      builder: (_, secim, _) => secim == null || hap
                          ? const SizedBox.shrink()
                          : NotSeridi(
                              editor: e,
                              eylemler: _eylemler,
                              panel: _panel,
                              panelAc: _panelAc,
                              klavyeyiKapat: _klavyeyiKapat,
                            ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _panel == null || hap
                          ? SizedBox(height: altBosluk, width: double.infinity)
                          : Container(
                              height: math.max(altBosluk, _panelBoyu(context)),
                              width: double.infinity,
                              color: r.panel,
                              child: _panel == NotPaneli.ekle
                                  ? EklePaneli(
                                      editor: e,
                                      eylemler: _eylemler,
                                      klavyeyeDon: () => _panelAc(null),
                                    )
                                  : YaziPaneli(editor: e),
                            ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Tablette klavye yokken: altta yüzen şerit, kutular düğmenin üstünde.
  List<Widget> _yuzenSerit(EditorState e) {
    final m = MediaQuery.of(context);
    final en = math.min(NotSeridi.hapEni, m.size.width - 32);
    final sol = (m.size.width - en) / 2;
    final alt = m.padding.bottom + 20;
    return [
      PositionedDirectional(
        start: sol,
        width: math.min(402, m.size.width - sol - 16),
        bottom: alt + NotSeridi.hapBoyu + 12,
        top: m.padding.top + 12,
        child: IgnorePointer(
          ignoring: _panel == null,
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (c, a) => CamGecisi(gecis: a, child: c),
              child: _panel == null
                  ? const SizedBox.shrink()
                  : TapRegion(
                      groupId: _seritGrubu,
                      onTapOutside: (_) => setState(() => _panel = null),
                      child: SizedBox(
                        height: 402,
                        child: MediaQuery.removePadding(
                          context: context,
                          removeBottom: true,
                          child: Cam(
                            kose: 28,
                            golge: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: _panel == NotPaneli.ekle
                                  ? EklePaneli(
                                      editor: e,
                                      eylemler: _eylemler,
                                      klavyeyeDon: () => _panelAc(null),
                                    )
                                  : YaziPaneli(editor: e),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
      PositionedDirectional(
        start: sol,
        width: en,
        bottom: alt,
        child: TapRegion(
          groupId: _seritGrubu,
          child: Listener(
            onPointerDown: (_) => _secimiHazirla(),
            child: NotSeridi(
              hap: true,
              editor: e,
              eylemler: _eylemler,
              panel: _panel,
              panelAc: _panelAc,
              klavyeyiKapat: _klavyeyiKapat,
            ),
          ),
        ),
      ),
    ];
  }

  final _seritGrubu = Object();

  Widget _yaziAlani(Renkler r, EditorState e) {
    final ust = MediaQuery.paddingOf(context).top;
    final boyut = notBoyutu(context.depo);
    final yan = context.duzen.tablet
        ? yanBosluk(MediaQuery.sizeOf(context).width, enCok: 700, enAz: 43)
        : 22.0;
    return MobileFloatingToolbar(
      editorState: e,
      editorScrollController: _kaydirma!,
      floatingToolbarHeight: 42,
      toolbarBuilder: (context, yer, kapat) =>
          _SecimBaloncugu(editor: e, yer: yer, kapat: kapat),
      child: NotKimligi(
        id: widget.id,
        child: BaglantiAlani(
          editor: e,
          child: AppFlowyEditor(
            editorState: e,
            editorScrollController: _kaydirma,
            focusNode: _yaziOdagi,
            editorStyle: notStili(r, boyut: boyut, yan: yan),
            blockComponentBuilders: notParcalari(
              r,
              boyut: boyut,
              ipucu: 'Yazmaya başla'.tr,
              altaDokunuldu: _sonaGit,
            ),
            commandShortcutEvents: notKisayollari,
            characterShortcutEvents: [
              notYeniSatir,
              for (final k in standardCharacterShortcutEvents)
                if (k != slashCommand) k,
            ],
            autoScrollEdgeOffset: 90,
            header: Padding(
              padding: EdgeInsets.fromLTRB(yan, ust + 74, yan, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (secilenSimgeler[_sayfa?.simge] case final i?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Dokun(
                        etiket: 'Simgeyi değiştir'.tr,
                        onTap: () => sayfaSimgesiSec(context, widget.id),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Simge(
                            i,
                            boyut: 38,
                            renk: _sayfa?.renk == null
                                ? r.yazi
                                : r.ton(VurguRenk.bul(_sayfa!.renk)),
                          ),
                        ),
                      ),
                    ),
                  _baslikAlani(r),
                  const SizedBox(height: 3),
                  Text(
                    context.depo.yolYazisi(
                      _sayfa?.alanId ?? '',
                      _sayfa?.klasorId,
                    ),
                    style: TextStyle(fontSize: 14, color: r.ikincil),
                  ),
                ],
              ),
            ),
            footer: const SizedBox(height: 320),
          ),
        ),
      ),
    );
  }

  /// Notun altındaki boşluğa dokununca yazıya son satırdan devam edilir.
  void _sonaGit() {
    final e = _editor!;
    final son = e.document.root.children.lastOrNull;
    // Aç kapanın altına dokunan başlığa değil, listenin altına yazmak ister.
    if (son == null || son.delta == null || son.type == AcKapa.tur) {
      final t = e.transaction
        ..insertNode([e.document.root.children.length], paragraphNode())
        ..afterSelection = Selection.collapsed(
          Position(path: [e.document.root.children.length]),
        );
      e.apply(t);
      _yaziOdagi.requestFocus();
      return;
    }
    e.updateSelectionWithReason(
      Selection.collapsed(Position(path: son.path, offset: son.delta!.length)),
      reason: SelectionUpdateReason.uiEvent,
    );
  }

  Widget _baslikAlani(Renkler r) => TextField(
    controller: _baslik,
    focusNode: _baslikOdagi,
    maxLines: null,
    textInputAction: TextInputAction.next,
    keyboardType: TextInputType.text,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [FilteringTextInputFormatter.deny('\n')],
    onTap: _yaziyaDokunuldu,
    onChanged: (_) => _kaydetSonra(),
    onSubmitted: (_) => _baslikBitti(),
    style: TextStyle(
      fontFamily: baslikYazi,
      fontWeight: FontWeight.w700,
      fontSize: 33,
      height: 38 / 33,
      color: r.koyu ? Colors.white : r.yazi,
    ),
    decoration: InputDecoration(
      isCollapsed: true,
      border: InputBorder.none,
      hintText: 'Başlık@not'.tr,
      hintStyle: TextStyle(color: r.silik.withValues(alpha: .7)),
    ),
  );

  Widget _ustCubuk(Renkler r, EditorState e) {
    final ust = MediaQuery.paddingOf(context).top;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [r.zemin, r.zemin, r.zemin.withValues(alpha: 0)],
          stops: const [0, .72, 1],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, ust + 14, 12, 14),
        child: Row(
          children: [
            YuvarlakDugme(
              simge: S.geri,
              etiket: 'Geri'.tr,
              onTap: () {
                if (_panel != null) _klavyeyiKapat();
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) Navigator.of(context).maybePop();
                });
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _kaydi,
                builder: (_, kaydi, _) => AnimatedOpacity(
                  opacity: kaydi ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: ExcludeSemantics(
                    child: Text(
                      _baslik.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: baslikYazi,
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: r.yazi,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _GeriYinele(editor: e),
            const SizedBox(width: 8),
            YuvarlakDugme(simge: S.ucNokta, etiket: 'Menü'.tr, onTap: _menu),
          ],
        ),
      ),
    );
  }
}

/// Geri al ve yinele düğmeleri aynı hapın içinde durur.
class _GeriYinele extends StatefulWidget {
  const _GeriYinele({required this.editor});
  final EditorState editor;

  @override
  State<_GeriYinele> createState() => _GeriYineleState();
}

class _GeriYineleState extends State<_GeriYinele> {
  late final StreamSubscription<EditorTransactionValue> _s;

  @override
  void initState() {
    super.initState();
    _s = widget.editor.transactionStream.listen((d) {
      if (d.$1 != TransactionTime.after) return;
      // Geri alma kaydı işlemden hemen sonra yazılır.
      scheduleMicrotask(() {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _s.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final u = widget.editor.undoManager;
    Widget dugme(SimgeVeri s, String etiket, bool acik, VoidCallback f) =>
        Dokun(
          etiket: etiket,
          onTap: acik ? f : null,
          child: SizedBox(
            width: 44,
            height: 46,
            child: Center(
              child: Simge(s, renk: r.yazi.withValues(alpha: acik ? 1 : .35)),
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: r.camKenar),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dugme(S.geriAl, 'Geri al'.tr, u.undoStack.isNonEmpty, () {
            u.undo();
            setState(() {});
          }),
          dugme(S.yinele, 'Yinele'.tr, u.redoStack.isNonEmpty, () {
            widget.editor.yinele();
            setState(() {});
          }),
        ],
      ),
    );
  }
}

/// Seçili yazının üstünde çıkan Kes, Kopyala, Yapıştır.
class _SecimBaloncugu extends StatelessWidget {
  const _SecimBaloncugu({
    required this.editor,
    required this.yer,
    required this.kapat,
  });

  final EditorState editor;
  final Offset yer;
  final VoidCallback kapat;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final secili = !(editor.selection?.isCollapsed ?? true);
    Widget dugme(String ad, VoidCallback f) => Dokun(
      etiket: ad,
      onTap: () {
        f();
        kapat();
      },
      child: SizedBox(
        height: 42,
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              ad,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: r.yazi,
              ),
            ),
          ),
        ),
      ),
    );
    return CustomSingleChildLayout(
      delegate: _BaloncukYeri(yer, MediaQuery.paddingOf(context).top + 8),
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: r.baloncuk,
            borderRadius: BorderRadius.circular(21),
            boxShadow: [
              BoxShadow(
                color: r.golge,
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (secili) dugme('Kes'.tr, () => cutCommand.execute(editor)),
              if (secili)
                dugme('Kopyala'.tr, () => copyCommand.execute(editor)),
              dugme('Yapıştır'.tr, () => pasteCommand.execute(editor)),
              if (!secili)
                dugme('Tümünü seç'.tr, () => selectAllCommand.execute(editor)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BaloncukYeri extends SingleChildLayoutDelegate {
  _BaloncukYeri(this.yer, this.ust);
  final Offset yer;
  final double ust;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => c.loosen();

  @override
  Offset getPositionForChild(Size alan, Size kutu) {
    final x = (yer.dx - kutu.width / 2).clamp(
      8.0,
      (alan.width - kutu.width - 8).clamp(8.0, double.infinity),
    );
    var y = yer.dy - kutu.height - 10;
    if (y < ust) y = yer.dy + 44;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_BaloncukYeri e) => e.yer != yer || e.ust != ust;
}
