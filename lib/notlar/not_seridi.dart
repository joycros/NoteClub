import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'not_baglantisi.dart';
import 'not_gorunumu.dart';
import 'not_islemleri.dart';
import 'not_panelleri.dart';
import 'parcalar/tablo_parcasi.dart';

/// Klavyenin üstündeki düz şerit. Yazı seçilince yazı biçimi düğmelerine,
/// renk düğmelerine basınca renk sırasına dönüşür.
class NotSeridi extends StatefulWidget {
  const NotSeridi({
    super.key,
    required this.editor,
    required this.eylemler,
    required this.panel,
    required this.panelAc,
    required this.klavyeyiKapat,
    this.hap = false,
  });

  final EditorState editor;
  final NotEylemleri eylemler;

  /// Klavyenin yerinde açık olan panel.
  final NotPaneli? panel;

  /// Boş verilirse panel kapanır, klavye geri gelir.
  final ValueChanged<NotPaneli?> panelAc;
  final VoidCallback klavyeyiKapat;

  /// Tablette klavye yokken altta yüzen biçim.
  final bool hap;
  static const hapBoyu = 55.0;
  static const hapEni = 602.0;

  static const yukseklik = 50.0;

  @override
  State<NotSeridi> createState() => _NotSeridiState();
}

/// Klavyenin yerine açılan paneller.
enum NotPaneli { ekle, yazi }

enum _Sira { ana, bicim, yaziRengi, vurguRengi, hucreRengi }

class _NotSeridiState extends State<NotSeridi> {
  _Sira _sira = _Sira.ana;
  bool _elleAna = false;
  Selection? _onceki;

  EditorState get e => widget.editor;

  @override
  void initState() {
    super.initState();
    _onceki = e.selection;
    if (_onceki != null && !_onceki!.isCollapsed) _sira = _Sira.bicim;
    e.selectionNotifier.addListener(_secimDegisti);
    e.toggledStyleNotifier.addListener(_yenile);
    e.hucreAraligi.addListener(_yenile);
  }

  @override
  void dispose() {
    e.selectionNotifier.removeListener(_secimDegisti);
    e.toggledStyleNotifier.removeListener(_yenile);
    e.hucreAraligi.removeListener(_yenile);
    super.dispose();
  }

  void _yenile() {
    if (mounted) setState(() {});
  }

  void _secimDegisti() {
    if (!mounted) return;
    final s = e.selection;
    if (s != _onceki) {
      final secili = s != null && !s.isCollapsed;
      final oncekiSecili = _onceki != null && !_onceki!.isCollapsed;
      if (secili && !oncekiSecili) {
        _elleAna = false;
        _sira = _Sira.bicim;
      } else if (!secili && _sira != _Sira.ana) {
        _sira = _Sira.ana;
      } else if (secili && !_elleAna && _sira == _Sira.ana) {
        _sira = _Sira.bicim;
      }
      _onceki = s;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    if (widget.hap) {
      return Cam(
        kose: NotSeridi.hapBoyu / 2,
        golge: true,
        child: SizedBox(
          height: NotSeridi.hapBoyu,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(NotSeridi.hapBoyu / 2),
            child: _liste(r, const EdgeInsets.symmetric(horizontal: 9)),
          ),
        ),
      );
    }
    return Container(
      height: NotSeridi.yukseklik,
      decoration: BoxDecoration(
        color: r.panel,
        border: Border(top: BorderSide(color: r.cizgi)),
      ),
      child: Row(
        children: [
          Expanded(child: _liste(r, const EdgeInsets.symmetric(horizontal: 5))),
          Container(width: 1, color: r.cizgi),
          if (widget.panel == null)
            _Tus(
              etiket: 'Klavyeyi kapat'.tr,
              onTap: widget.klavyeyiKapat,
              genislik: 52,
              child: Simge(S.klavye, renk: r.yazi.withValues(alpha: .85)),
            )
          else
            _Tus(
              etiket: 'Paneli kapat'.tr,
              onTap: () => widget.panelAc(null),
              genislik: 52,
              child: Simge(S.carpi, renk: r.yazi.withValues(alpha: .85)),
            ),
        ],
      ),
    );
  }

  Widget _liste(Renkler r, EdgeInsets dolgu) => ListView(
    key: ValueKey(_sira),
    scrollDirection: Axis.horizontal,
    padding: dolgu,
    children: [
      for (final w in switch (_sira) {
        _Sira.ana => _ana(),
        _Sira.bicim => _bicim(r),
        _Sira.yaziRengi => _renkler(AppFlowyRichTextKeys.textColor, r),
        _Sira.vurguRengi => _renkler(AppFlowyRichTextKeys.backgroundColor, r),
        _Sira.hucreRengi => _hucreRenkleri(r),
      })
        if (widget.hap)
          // Aralıklar açılır, on bir düğme hapa tam oturur.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.6),
            child: Center(child: w),
          )
        else
          w,
    ],
  );

  void _panel(NotPaneli p) => widget.panelAc(widget.panel == p ? null : p);

  List<Widget> _ana() {
    final y = widget.eylemler;
    return [
      _simgeTus(
        S.arti,
        'Ekle'.tr,
        () => _panel(NotPaneli.ekle),
        acik: widget.panel == NotPaneli.ekle,
      ),
      _yaziTus(
        'Aa',
        'Yazı boyu'.tr,
        () => _panel(NotPaneli.yazi),
        acik: widget.panel == NotPaneli.yazi,
      ),
      if (e.secilenHucre != null) ..._tablo(),
      _simgeTus(
        S.yapilacak,
        'Yapılacak'.tr,
        e.yapilacakYap,
        acik: e.turMu(TodoListBlockKeys.type),
      ),
      _simgeTus(
        S.liste,
        'Maddeli liste'.tr,
        () => e.turDegistir(BulletedListBlockKeys.type),
        acik: e.turMu(BulletedListBlockKeys.type),
      ),
      _kalin(),
      _simgeTus(
        S.vurgula,
        'Vurgu rengi'.tr,
        () => setState(() => _sira = _Sira.vurguRengi),
        acik: e.secimRengi(AppFlowyRichTextKeys.backgroundColor) != null,
      ),
      _simgeTus(S.resim, 'Resim'.tr, y.resim),
      _simgeTus(S.ses, 'Ses'.tr, y.ses),
      _simgeTus(S.cizim, 'Çizim'.tr, y.cizim),
      _simgeTus(S.baglanti, 'Bağlantı'.tr, y.baglanti),
      _simgeTus(
        S.girinti,
        'Girintiyi artır'.tr,
        () => indentCommand.execute(e),
      ),
      _simgeTus(
        S.girintiAzalt,
        'Girintiyi azalt'.tr,
        () => outdentCommand.execute(e),
      ),
    ];
  }

  List<Widget> _tablo() {
    Widget tus(
      String yazi,
      String etiket,
      VoidCallback f, {
      bool sil = false,
    }) => Dokun(
      etiket: etiket,
      onTap: f,
      child: Container(
        height: 36,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.renk.panelKutu,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          yazi,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: sil ? context.renk.sil : context.renk.yazi,
          ),
        ),
      ),
    );
    return [
      _simgeTus(
        S.damla,
        'Hücre rengi'.tr,
        () => setState(() => _sira = _Sira.hucreRengi),
      ),
      if (e.hucreAraligi.value case final a? when !a.tek)
        tus('Temizle'.tr, 'Seçili hücreleri temizle'.tr, () {
          final t = e.secilenHucre?.parent;
          if (t != null) e.tabloTemizle(t, a);
        }),
      tus('+ Satır'.tr, 'Satır ekle'.tr, () => e.tabloEkle(TableDirection.row)),
      tus('+ Sütun'.tr, 'Sütun ekle'.tr, () => e.tabloEkle(TableDirection.col)),
      tus(
        '− Satır'.tr,
        'Satırı sil'.tr,
        () => e.tabloSil(TableDirection.row),
        sil: true,
      ),
      tus(
        '− Sütun'.tr,
        'Sütunu sil'.tr,
        () => e.tabloSil(TableDirection.col),
        sil: true,
      ),
      tus('Tabloyu sil'.tr, 'Tabloyu sil'.tr, e.tabloyuKaldir, sil: true),
    ];
  }

  Widget _kalin() => _yaziTus(
    kalinHarf,
    'Kalın'.tr,
    () => e.toggleAttribute(AppFlowyRichTextKeys.bold),
    acik: e.ozellikAcik(AppFlowyRichTextKeys.bold),
  );

  List<Widget> _bicim(Renkler r) {
    final renk = e.secimRengi(AppFlowyRichTextKeys.textColor);
    return [
      _simgeTus(
        S.araclaraDon,
        'Araçlara dön'.tr,
        () => setState(() {
          _elleAna = true;
          _sira = _Sira.ana;
        }),
      ),
      _kalin(),
      _yaziTus(
        italikHarf,
        'İtalik'.tr,
        () => e.toggleAttribute(AppFlowyRichTextKeys.italic),
        acik: e.ozellikAcik(AppFlowyRichTextKeys.italic),
        stil: const TextStyle(fontStyle: FontStyle.italic),
      ),
      _yaziTus(
        'A',
        'Altı çizili'.tr,
        () => e.toggleAttribute(AppFlowyRichTextKeys.underline),
        acik: e.ozellikAcik(AppFlowyRichTextKeys.underline),
        stil: const TextStyle(decoration: TextDecoration.underline),
      ),
      _yaziTus(
        'A',
        'Üstü çizili'.tr,
        () => e.toggleAttribute(AppFlowyRichTextKeys.strikethrough),
        acik: e.ozellikAcik(AppFlowyRichTextKeys.strikethrough),
        stil: const TextStyle(decoration: TextDecoration.lineThrough),
      ),
      _Tus(
        etiket: 'Yazı rengi'.tr,
        onTap: () => setState(() => _sira = _Sira.yaziRengi),
        child: Container(
          width: 21,
          height: 21,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: renkBul(renk)?.acikTon ?? VurguRenk.mercan.acikTon,
            border: Border.all(color: r.yazi, width: 1.6),
          ),
        ),
      ),
      _simgeTus(
        S.vurgula,
        'Vurgu rengi'.tr,
        () => setState(() => _sira = _Sira.vurguRengi),
        acik: e.secimRengi(AppFlowyRichTextKeys.backgroundColor) != null,
      ),
      _simgeTus(
        S.baglanti,
        'Bağlantı'.tr,
        widget.eylemler.baglanti,
        acik: e.selection != null && secilenBaglanti(e, e.selection!) != null,
      ),
    ];
  }

  List<Widget> _hucreRenkleri(Renkler r) {
    final t = e.secilenHucre?.parent, a = e.gecerliAralik;
    final secili = t == null || a == null
        ? null
        : tabloHucresi(t, a.x0, a.y0)?.attributes[Tablo.zemin];
    void sec(VurguRenk? v) {
      if (t == null || a == null) return;
      e.tabloRenkVer(t, a, v == null ? null : renkKodu(v));
      setState(() {});
    }

    return _renkSirasi(r, secili, sec);
  }

  List<Widget> _renkler(String anahtar, Renkler r) {
    final secili = e.secimRengi(anahtar);
    void sec(VurguRenk? v) {
      e.renkVer(anahtar, v);
      setState(() {});
    }

    return _renkSirasi(r, secili, sec);
  }

  List<Widget> _renkSirasi(
    Renkler r,
    Object? secili,
    ValueChanged<VurguRenk?> sec,
  ) {
    return [
      _simgeTus(
        S.araclaraDon,
        'Araçlara dön'.tr,
        () => setState(
          () => _sira = e.selection?.isCollapsed ?? true
              ? _Sira.ana
              : _Sira.bicim,
        ),
      ),
      _Tus(
        etiket: 'Renksiz'.tr,
        acik: secili == null,
        onTap: () => sec(null),
        child: Text(
          'A',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: r.yazi,
          ),
        ),
      ),
      for (final v in VurguRenk.values)
        _Tus(
          etiket: 'Renk: {0}'.trp([v.okunus]),
          acik: renkBul(secili) == v,
          onTap: () => sec(v),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(shape: BoxShape.circle, color: v.acikTon),
          ),
        ),
    ];
  }

  Widget _simgeTus(
    SimgeVeri s,
    String etiket,
    VoidCallback onTap, {
    bool acik = false,
  }) => _Tus(
    etiket: etiket,
    onTap: onTap,
    acik: acik,
    child: Simge(s, renk: context.renk.yazi.withValues(alpha: acik ? 1 : .85)),
  );

  Widget _yaziTus(
    String yazi,
    String etiket,
    VoidCallback onTap, {
    bool acik = false,
    TextStyle stil = const TextStyle(),
  }) => _Tus(
    etiket: etiket,
    onTap: onTap,
    acik: acik,
    child: Text(
      yazi,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: context.renk.yazi.withValues(alpha: acik ? 1 : .85),
      ).merge(stil),
    ),
  );
}

class _Tus extends StatelessWidget {
  const _Tus({
    required this.etiket,
    required this.onTap,
    required this.child,
    this.acik = false,
    this.genislik = 44,
  });

  final String etiket;
  final VoidCallback onTap;
  final Widget child;
  final bool acik;
  final double genislik;

  @override
  Widget build(BuildContext context) => Dokun(
    etiket: etiket,
    secili: acik,
    onTap: onTap,
    child: SizedBox(
      width: genislik,
      height: NotSeridi.yukseklik,
      child: Center(
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: acik ? context.renk.panelSecili : null,
          ),
          child: child,
        ),
      ),
    ),
  );
}
