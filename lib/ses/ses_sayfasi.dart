import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_isleri.dart';
import '../notlar/not_paylas.dart';
import '../ortak/bicim.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'kayit_denetimi.dart';
import 'ses_calar.dart';
import 'ses_icerigi.dart';
import 'ses_parcalari.dart';

/// Ses sayfası: üstte kayıt ya da dinleme kutusu, altında ana bağlı notlar.
class SesSayfasi extends StatefulWidget {
  const SesSayfasi({super.key, required this.id});
  final String id;

  static Route<void> yol(String id) =>
      MaterialPageRoute(builder: (_) => SesSayfasi(id: id));

  @override
  State<SesSayfasi> createState() => _SesSayfasiState();
}

class _SesSayfasiState extends State<SesSayfasi> {
  late final Depo _depo = context.depoOku;
  final _kayit = KayitDenetimi.ornek;
  final _yazi = TextEditingController();
  final _odak = FocusNode();
  final _liste = ScrollController();

  SesIcerigi? _i;
  SesCalar? _calar;

  /// Not yazmaya başlandığı an; gönderince ona bağlanır.
  Duration? _notAni;

  bool get _kaydediyor => _kayit.sayfaId == widget.id && _kayit.suruyor;
  bool _kaydediyordu = false;

  @override
  void initState() {
    super.initState();
    _kaydediyordu = _kaydediyor;
    _kayit.addListener(_kayitDegisti);
    _yazi.addListener(_yaziDegisti);
    _oku();
  }

  @override
  void dispose() {
    _kayit.removeListener(_kayitDegisti);
    _calar?.dispose();
    _yazi.dispose();
    _odak.dispose();
    _liste.dispose();
    super.dispose();
  }

  Future<void> _oku() async {
    final i = await _depo.sesOku(widget.id);
    if (mounted) _koy(i);
  }

  void _koy(SesIcerigi i) {
    final d = i.dosya;
    if (d != null && _calar == null) {
      _calar = SesCalar(_depo.dosyalar.dosya(d).path, sure: i.sure)
        ..addListener(() => mounted ? setState(() {}) : null);
    }
    setState(() => _i = i);
  }

  void _kayitDegisti() {
    if (!mounted) return;
    final k = _kaydediyor;
    if (_kaydediyordu && _kayit.sayfaId != widget.id) {
      _kaydediyordu = false;
      _oku();
    }
    if (k) _kaydediyordu = true;
    setState(() {});
  }

  Duration get _simdi =>
      _kaydediyor ? _kayit.sure : _calar?.yer ?? Duration.zero;

  void _yaziDegisti() {
    final bos = _yazi.text.trim().isEmpty;
    if (bos) {
      _notAni = null;
    } else {
      _notAni ??= _simdi;
    }
    setState(() {});
  }

  Future<void> _degistir(SesIcerigi Function(SesIcerigi) f) async {
    try {
      final y = await _depo.sesDegistir(widget.id, f);
      if (mounted) _koy(y);
    } on Object catch (e) {
      if (!kayitHatasi(e)) rethrow;
      if (mounted) bildir(context, kayitHatasiYazisi);
      rethrow;
    }
  }

  Future<void> _notGonder() async {
    final t = _yazi.text.trim();
    if (t.isEmpty) return;
    final n = SesNotu.yeni(_notAni ?? _simdi, t);
    try {
      await _degistir((i) => i.notEkle(n));
    } on Object {
      // Yazı kutuda durur, yeniden gönderilebilir.
      return;
    }
    _yazi.clear();
  }

  Future<void> _ana(Duration an) async {
    final c = _calar;
    if (c == null || _kaydediyor) return;
    await c.git(an);
    if (!c.caliyor) await c.cal();
  }

  Future<void> _bitir() async {
    try {
      final k = await _kayit.bitir();
      if (k.dosya == null && mounted) {
        bildir(context, 'Hiç ses kaydedilmedi'.tr);
      }
    } on Object {
      if (mounted) {
        bildir(context, 'Kayıt yazılamadı. Uygulama açılınca kurtarılacak.'.tr);
      }
    }
  }

  Future<void> _notMenusu(SesNotu n) async {
    final is_ = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.kalem,
              ad: 'Düzenle'.tr,
              onTap: () => Navigator.pop(context, 'duzenle'),
            ),
            MenuSatiri(
              simge: S.cop,
              ad: 'Sil'.tr,
              sil: true,
              onTap: () => Navigator.pop(context, 'sil'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (is_ == 'sil') {
      final evet = await onayla(
        context,
        baslik: 'Not silinsin mi?'.tr,
        metin:
            'Kayda eklediğin bu not silinecek, ses kaydı durur. Yalnız '
                    'hemen sonra “Geri al” ile dönebilir.'
                .tr,
        evet: 'Sil'.tr,
      );
      if (!evet || !mounted) return;
      await _degistir((i) => i.notSil(n.id));
      if (!mounted) return;
      bildir(
        context,
        'Not silindi'.tr,
        eylem: 'Geri al'.tr,
        onEylem: () => _degistir((i) => i.notEkle(n)),
      );
    }
    if (is_ == 'duzenle') {
      final y = await altPencere<String>(
        context,
        icerik: (_) => _NotDuzenle(n.metin),
      );
      if (y == null || !mounted) return;
      await _degistir((i) => i.notDegis(n.degistir(metin: y)));
    }
  }

  Future<void> _isaretSil(Duration an) async {
    await _degistir((i) => i.isaretSil(an));
    if (!mounted) return;
    bildir(
      context,
      'İşaret kaldırıldı'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => _degistir((i) => i.isaretle(an)),
    );
  }

  Future<void> _paylas() async {
    final s = _depo.sayfa(widget.id), d = _i?.dosya;
    if (s == null) return;
    if (d == null) return bildir(context, 'Paylaşılacak ses yok'.tr);
    try {
      final hedef = p.join(
        (await paylasimKlasoru()).path,
        '${dosyaAdi(s.gorunenAd)}${p.extension(d)}',
      );
      final File f = await _depo.dosyalar.dosya(d).copy(hedef);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path)], subject: s.gorunenAd),
      );
    } on Object catch (e) {
      debugPrint('Paylaşılamadı: $e');
      if (mounted) bildir(context, 'Paylaşılamadı'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, i = _i;
    final alt = MediaQuery.viewInsetsOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            Expanded(
              child: UstPerde(
                child: ListView(
                  controller: _liste,
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    SayfaUstu(
                      id: widget.id,
                      geri: () => Navigator.pop(context),
                      menu: () => sayfaMenusuAc(
                        context,
                        widget.id,
                        paylas: _paylas,
                        silmeden: () async {
                          if (_kaydediyor) await _bitir();
                        },
                      ),
                    ),
                    if (i != null) ..._icerik(r, i),
                  ],
                ),
              ),
            ),
            if (i != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  alt > 0 ? alt + 8 : MediaQuery.paddingOf(context).bottom + 20,
                ),
                child: _notKutusu(r),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _icerik(Renkler r, SesIcerigi i) => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
        decoration: BoxDecoration(
          color: r.kart,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_kaydediyor)
              _kayitSatiri(r)
            else if (_kayit.sayfaId == widget.id)
              _bilgi(r, 'Kayıt yazılıyor'.tr)
            else if (_calar case final c?)
              _calarSatiri(r, c, i)
            else
              _bilgi(
                r,
                i.ham != null
                    ? 'Kayıt hazırlanıyor'.tr
                    : 'Bu sayfada ses yok'.tr,
              ),
            if (_kaydediyor || _calar != null) ...[
              const SizedBox(height: 12),
              _cipler(r, i),
            ],
          ],
        ),
      ),
    ),
    const SizedBox(height: 22),
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: Semantics(
        header: true,
        child: Text(
          'Notlar'.tr,
          style: TextStyle(
            fontFamily: baslikYazi,
            fontWeight: FontWeight.w700,
            fontSize: 21,
            color: r.yazi,
          ),
        ),
      ),
    ),
    if (i.notlar.isEmpty)
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
        child: Text(
          _kaydediyor
              ? 'Kaydederken yazdığın not o ana bağlanır.'.tr
              : 'Dinlerken yazdığın not o ana bağlanır, dokununca ses oraya '
                        'gider.'
                    .tr,
          style: TextStyle(fontSize: 15, height: 1.45, color: r.ikincil),
        ),
      ),
    for (final n in i.notlar) _notSatiri(r, n),
  ];

  Widget _bilgi(Renkler r, String metin) => SizedBox(
    height: 56,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(metin, style: TextStyle(fontSize: 15.5, color: r.ikincil)),
    ),
  );

  Widget _calarSatiri(Renkler r, SesCalar c, SesIcerigi i) => Row(
    children: [
      CalDugmesi(caliyor: c.caliyor, onTap: c.calDur),
      const SizedBox(width: 14),
      Expanded(
        child: c.bozuk
            ? _bilgi(r, 'Bu ses dosyası açılamadı'.tr)
            : SoldanSaga(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SesCizgisi(
                      yer: c.yer,
                      sure: c.sure,
                      git: c.git,
                      isaretler: i.isaretler,
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      children: [
                        Text(
                          sureYazisi(c.yer),
                          style: TextStyle(fontSize: 13.5, color: r.ikincil),
                        ),
                        Text(
                          sureYazisi(c.sure),
                          style: TextStyle(fontSize: 13.5, color: r.ikincil),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    ],
  );

  Widget _kayitSatiri(Renkler r) => Row(
    children: [
      Dokun(
        etiket: 'Kaydı bitir'.tr,
        onTap: _bitir,
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VurguRenk.mercan.acikTon,
          ),
          child: const Simge(
            bitirSimgesi,
            boyut: 30,
            renk: Color(0xFF161616),
            dolu: true,
          ),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SesDalgasi(_kayit.dalga),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  sureYazisi(_kayit.sure),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: r.ton(VurguRenk.mercan),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _kayit.duraklatildi ? 'Durakladı'.tr : 'Kaydediliyor'.tr,
                    style: TextStyle(fontSize: 13.5, color: r.ikincil),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(width: 10),
      YuvarlakDugme(
        simge: _kayit.duraklatildi ? S.ses : durSimgesi,
        etiket: _kayit.duraklatildi ? 'Kayda devam et'.tr : 'Kaydı duraklat'.tr,
        onTap: _kayit.duraklatildi ? _kayit.surdur : _kayit.duraklat,
      ),
    ],
  );

  Widget _cipler(Renkler r, SesIcerigi i) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final an in i.isaretler)
        IsaretCipi(
          sureYazisi(an),
          onTap: () => _ana(an),
          onBasili: () => _isaretSil(an),
        ),
      IsaretCipi(
        'İşaretle'.tr,
        etiket: 'Bu anı işaretle'.tr,
        sade: true,
        onTap: () => _degistir((x) => x.isaretle(_simdi)),
      ),
      if (_calar case final c? when !_kaydediyor)
        Dokun(
          etiket: 'Hız {0}'.trp([_hiz(c.hiz)]),
          onTap: c.hizDegis,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: r.cip,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                '${_hiz(c.hiz)}×',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: r.yazi,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  static String _hiz(double h) =>
      ondalik(h == h.roundToDouble() ? '${h.toInt()}' : '$h');

  Widget _notSatiri(Renkler r, SesNotu n) => Dokun(
    etiket: '${sureYazisi(n.an)}, ${n.metin}',
    kucul: .985,
    onTap: () => _calar == null || _kaydediyor ? _notMenusu(n) : _ana(n.an),
    onLongPress: () => _notMenusu(n),
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 11, 20, 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: 2.5, end: 8),
              child: Text(
                sureYazisi(n.an),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: r.ton(VurguRenk.mercan),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              n.metin,
              style: TextStyle(fontSize: 16.5, height: 1.45, color: r.yazi),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _notKutusu(Renkler r) {
    final dolu = _yazi.text.trim().isNotEmpty;
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsetsDirectional.fromSTEB(22, 5, 6, 5),
      decoration: BoxDecoration(
        color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: r.camKenar),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _yazi,
              focusNode: _odak,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.newline,
              style: TextStyle(fontSize: 16.5, color: r.yazi),
              decoration: InputDecoration(
                hintText: _notAni == null
                    ? 'Not yaz'.tr
                    : '{0} için not'.trp([sureYazisi(_notAni!)]),
                hintStyle: TextStyle(color: r.silik),
                counterText: '',
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Dokun(
            etiket: 'Notu ekle'.tr,
            onTap: dolu ? _notGonder : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dolu ? r.vurgu : r.silik.withValues(alpha: .8),
              ),
              child: Simge(S.yukariOk, boyut: 22, renk: r.vurguUstu),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotDuzenle extends StatefulWidget {
  const _NotDuzenle(this.ilk);
  final String ilk;

  @override
  State<_NotDuzenle> createState() => _NotDuzenleState();
}

class _NotDuzenleState extends State<_NotDuzenle> {
  late final _y = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _y.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, bos = _y.text.trim().isEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi('Notu düzenle'.tr),
          const SizedBox(height: 14),
          TextField(
            controller: _y,
            autofocus: true,
            minLines: 2,
            maxLines: 7,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            style: TextStyle(fontSize: 16.5, height: 1.4, color: r.yazi),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: r.koyu
                  ? const Color(0x59000000)
                  : const Color(0x12000000),
              contentPadding: const EdgeInsets.all(18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(26),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AnaDugme(
            'Kaydet'.tr,
            onTap: bos ? null : () => Navigator.pop(context, _y.text.trim()),
          ),
        ],
      ),
    );
  }
}
