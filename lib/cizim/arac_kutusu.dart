import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_araclari.dart';
import 'cizim_simgeleri.dart';
import 'kalem_resmi.dart';
import 'murekkep.dart';
import 'ogeler.dart';
import 'palet.dart';

const _hazirSimge = SimgeVeri(
  'M4.500 19.500l1-4.500L15 5.500a2 2 0 013 0M4.500 19.500l4-1M17 10l1.300 2.700 3 .4-2.200 2.100.5 3-2.600-1.400-2.700 1.400.5-3-2.100-2.100 2.900-.4z',
);
const _yildiz = SimgeVeri(
  'M12 3.800l2.500 5.200 5.700.8-4.100 4 1 5.700-5.100-2.700-5.100 2.700 1-5.700-4.100-4 5.700-.8z',
);

/// Seçili aracın ayar kutusu.
class AracKutusu extends StatefulWidget {
  const AracKutusu({
    super.key,
    required this.araclar,
    required this.degisti,
    required this.kapat,
    required this.hepsiniSil,
    required this.bildir,
    required this.damlalik,
  });

  final AracAyarlari araclar;
  final VoidCallback degisti;
  final VoidCallback kapat;
  final VoidCallback hepsiniSil;
  final ValueChanged<String> bildir;

  /// Kâğıttan renk almayı başlatır; alınan renk geri çağrıya verilir.
  final void Function(ValueChanged<int> al) damlalik;

  @override
  State<AracKutusu> createState() => _AracKutusuState();
}

class _AracKutusuState extends State<AracKutusu> {
  AracAyarlari get a => widget.araclar;

  /// Kalem kutusunda hazır kalemler listesi açık mı?
  bool _hazirlar = false;

  void _yaz(VoidCallback f) {
    setState(f);
    widget.degisti();
  }

  @override
  void didUpdateWidget(AracKutusu eski) {
    super.didUpdateWidget(eski);
    if (a.arac != Arac.kalem && a.arac != Arac.fosforlu) _hazirlar = false;
  }

  @override
  Widget build(BuildContext context) {
    final l = switch (a.arac) {
      Arac.kalem || Arac.fosforlu => _hazirlar ? _hazirListe() : _kalem(),
      Arac.silgi => _silgi(),
      Arac.sec => _sec(),
      Arac.lazer => _lazer(),
      Arac.stil => _stil(),
      Arac.sekil => _sekil(),
    };
    return SizedBox(
      width: 306,
      child: Cam(
        kose: 30,
        golge: true,
        dolgu: const EdgeInsets.fromLTRB(0, 10, 0, 16),
        child: Material(
          type: MaterialType.transparency,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.25,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 160),
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: l,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Ortak parçalar

  Widget _bas(String metin, {List<Widget> sol = const [], Widget? sag}) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 20, 0),
      child: SizedBox(
        height: 42,
        child: Row(
          children: [
            ...sol,
            Expanded(
              child: Text(
                metin,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: r.yazi,
                ),
              ),
            ),
            ?sag,
            Dokun(
              etiket: 'Kapat'.tr,
              onTap: widget.kapat,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Center(
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: r.panelSecili,
                    ),
                    child: Simge(S.carpi, boyut: 19, renk: r.yazi),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ic(List<Widget> l) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
  );

  Widget _haplar(List<(String, Widget)> l, int secili, ValueChanged<int> f) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          for (final (i, (ad, w)) in l.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Dokun(
                etiket: ad,
                secili: i == secili,
                onTap: () => _yaz(() => f(i)),
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(17),
                    color: i == secili
                        ? (r.koyu
                              ? const Color(0xFF58585C)
                              : const Color(0xFFCFCFD5))
                        : r.panelKutu,
                  ),
                  child: w,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _anahtar(String metin, bool acik, ValueChanged<bool> f) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Text(metin, style: TextStyle(fontSize: 15, color: r.yazi)),
            ),
          ),
          Transform.scale(
            scale: .8,
            alignment: AlignmentDirectional.centerEnd,
            child: Anahtar(
              acik: acik,
              etiket: metin,
              onDegis: (v) => _yaz(() => f(v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _secenek(
    String metin,
    bool secili,
    VoidCallback f, {
    CizimSimgesi? simge,
  }) {
    final r = context.renk;
    return Dokun(
      etiket: metin,
      secili: secili,
      kucul: .98,
      onTap: () => _yaz(f),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secili ? Colors.white : Colors.transparent,
                border: Border.all(
                  width: secili ? 5 : 1.6,
                  color: secili ? const Color(0xFF4B83F0) : r.silik,
                ),
              ),
            ),
            const SizedBox(width: 14),
            if (simge != null) ...[
              CizimSimge(simge, yazi: r.yazi),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(metin, style: TextStyle(fontSize: 15, color: r.yazi)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _renkler(int secili, ValueChanged<int> f) => RenkSirasi(
    key: ValueKey(a.arac),
    secili: secili,
    araclar: a,
    onSec: (c) => _yaz(() {
      f(c);
      renkKullanildi(a, c);
    }),
    damlalik: () => widget.damlalik((c) {
      f(c);
      renkKullanildi(a, c);
    }),
  );

  Widget _kaydirac(
    String ad,
    int deger,
    ValueChanged<int> f, {
    Color? opaklik,
  }) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: NumaraliKaydirac(
      ad: ad,
      deger: deger,
      opaklikRengi: opaklik,
      onDegis: (v) => _yaz(() => f(v)),
    ),
  );

  // Araçlar

  void _kalemYaz(KalemAyari k) =>
      a.arac == Arac.fosforlu ? a.fosforlu = k : a.kalem = k;

  List<Widget> _kalem() {
    final r = context.renk;
    final fosfor = a.arac == Arac.fosforlu, k = a.etkinKalem;
    final turler = fosfor
        ? const [CizgiTuru.fosforUclu, CizgiTuru.fosforYuvarlak]
        : const [
            CizgiTuru.dolma,
            CizgiTuru.kaligrafi,
            CizgiTuru.tukenmez,
            CizgiTuru.kursun,
            CizgiTuru.keceli,
            CizgiTuru.firca,
          ];
    final renk = Murekkep.ornek(k.renk, koyu: KagitTonu.of(context));
    final hatli = a.hazirKalemler.contains(k);
    return [
      _bas(
        '',
        sol: [
          _ustDugme('Hazır kalemlerim'.tr, _hazirSimge, () {
            setState(() => _hazirlar = true);
          }),
        ],
        sag: _ustDugme(
          hatli ? 'Hazır kalemlerden çıkar'.tr : 'Hazır kalem olarak kaydet'.tr,
          _yildiz,
          () {
            _yaz(() {
              hatli ? a.hazirKalemler.remove(k) : a.hazirKalemler.insert(0, k);
              if (a.hazirKalemler.length > 20) a.hazirKalemler.removeLast();
            });
            widget.bildir(
              hatli
                  ? 'Hazır kalemlerden çıkarıldı'.tr
                  : 'Hazır kalemlere eklendi'.tr,
            );
          },
          dolu: hatli,
        ),
      ),
      Container(
        height: 98,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: r.panelSecili)),
        ),
        child: Row(
          children: [
            for (final t in turler)
              Expanded(
                child: Dokun(
                  etiket: t.ad,
                  secili: k.tur == t,
                  onTap: () => _yaz(() => _kalemYaz(k.degistir(tur: t))),
                  child: Center(
                    child: KalemResmi(t, renk: renk, secili: k.tur == t),
                  ),
                ),
              ),
          ],
        ),
      ),
      _ic([
        _kaydirac(
          'Kalınlık'.tr,
          k.kalinlik,
          (v) => _kalemYaz(a.etkinKalem.degistir(kalinlik: v)),
        ),
        if (k.koyuluklu)
          _kaydirac(
            'Koyuluk'.tr,
            k.opaklik,
            (v) => _kalemYaz(a.etkinKalem.degistir(opaklik: v)),
            opaklik: renk,
          ),
        if (!fosfor)
          _haplar(
            [for (final h in HatTuru.values) (h.ad, _HatOrnegi(h, r.yazi))],
            k.hat.index,
            (i) => _kalemYaz(k.degistir(hat: HatTuru.values[i])),
          ),
        _anahtar(
          'Çizgileri düzleştir'.tr,
          k.duzlestir,
          (v) => _kalemYaz(k.degistir(duzlestir: v)),
        ),
        if (fosfor)
          _anahtar(
            'Metin kalınlığını ayarla'.tr,
            k.metneUy,
            (v) => _kalemYaz(k.degistir(metneUy: v)),
          ),
        _renkler(k.renk, (c) => _kalemYaz(a.etkinKalem.degistir(renk: c))),
      ]),
    ];
  }

  Widget _ustDugme(
    String ad,
    SimgeVeri s,
    VoidCallback f, {
    bool dolu = false,
  }) => Dokun(
    etiket: ad,
    onTap: f,
    child: SizedBox(
      width: 42,
      height: 42,
      child: Center(
        child: Simge(
          s,
          boyut: 24,
          kalinlik: 1.7,
          renk: dolu ? context.renk.ton(VurguRenk.sari) : context.renk.yazi,
        ),
      ),
    ),
  );

  List<Widget> _hazirListe() {
    final r = context.renk;
    final fosfor = a.arac == Arac.fosforlu;
    final l = [
      for (final k in a.hazirKalemler)
        if (k.tur.fosforlu == fosfor) k,
    ];
    return [
      _bas(
        'Hazır kalemlerim'.tr,
        sol: [
          Transform.translate(
            offset: const Offset(-10, 0),
            child: _ustDugme(
              'Geri'.tr,
              S.geri,
              () => setState(() => _hazirlar = false),
            ),
          ),
        ],
      ),
      if (l.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
          child: Text(
            'Sık kullandığın kalemi yıldızla buraya ekle.'.tr,
            style: TextStyle(fontSize: 14.5, height: 1.4, color: r.ikincil),
          ),
        )
      else
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 290),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final k in l)
                  Row(
                    children: [
                      Expanded(
                        child: Dokun(
                          etiket: '{0}, kalınlık {1}'.trp([
                            k.tur.ad,
                            k.kalinlik,
                          ]),
                          kucul: .98,
                          onTap: () => _yaz(() {
                            _kalemYaz(k);
                            _hazirlar = false;
                          }),
                          child: SizedBox(
                            height: 52,
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 24,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 70,
                                    child: _KalemOrnegi(
                                      k,
                                      Murekkep.ornek(
                                        k.renk,
                                        koyu: KagitTonu.of(context),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      '${k.tur.ad} ${k.kalinlik}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: r.yazi,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 16),
                        child: Dokun(
                          etiket: '{0} {1}, listeden çıkar'.trp([
                            k.tur.ad,
                            k.kalinlik,
                          ]),
                          onTap: () => _yaz(() => a.hazirKalemler.remove(k)),
                          child: SizedBox(
                            width: 44,
                            height: 52,
                            child: Center(
                              child: Simge(S.cop, boyut: 20, renk: r.ikincil),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
    ];
  }

  List<Widget> _silgi() {
    final r = context.renk;
    return [
      _bas('Silgi'.tr),
      _ic([
        _secenek(
          'Çizgiyi tamamen sil'.tr,
          !a.alanSilgisi,
          () => a.alanSilgisi = false,
        ),
        _secenek(
          'Değdiğin yeri sil'.tr,
          a.alanSilgisi,
          () => a.alanSilgisi = true,
        ),
        if (a.alanSilgisi)
          _kaydirac('Silgi boyu'.tr, a.silgiBoyu, (v) => a.silgiBoyu = v),
        _anahtar(
          'Sadece fosforluyu sil'.tr,
          a.yalnizFosforlu,
          (v) => a.yalnizFosforlu = v,
        ),
        const SizedBox(height: 8),
        Container(height: 1, color: r.panelSecili),
        Dokun(
          etiket: 'Hepsini sil'.tr,
          onTap: widget.hepsiniSil,
          child: SizedBox(
            height: 46,
            child: Center(
              child: Text(
                'Hepsini sil'.tr,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: r.yazi,
                ),
              ),
            ),
          ),
        ),
      ]),
    ];
  }

  List<Widget> _sec() => [
    _bas('Seçim'.tr),
    _ic([
      _secenek(
        'Serbest'.tr,
        !a.dikdortgenSecim,
        () => a.dikdortgenSecim = false,
        simge: CizimSimgesi.kement,
      ),
      _secenek(
        'Dikdörtgen'.tr,
        a.dikdortgenSecim,
        () => a.dikdortgenSecim = true,
        simge: CizimSimgesi.dikdortgen,
      ),
      _anahtar(
        'Bir kısmı değeni de seç'.tr,
        a.kismenSec,
        (v) => a.kismenSec = v,
      ),
    ]),
  ];

  List<Widget> _lazer() {
    final c = context.renk.yazi;
    Widget sekil(BoxDecoration d, double en) =>
        Container(width: en, height: 7, decoration: d);
    return [
      _bas('Lazer işaretçi'.tr),
      _ic([
        _haplar(
          [
            (
              'Çizgi'.tr,
              sekil(
                BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
                34,
              ),
            ),
            (
              'İçi beyaz çizgi'.tr,
              sekil(
                BoxDecoration(
                  border: Border.all(color: c, width: 1.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                34,
              ),
            ),
            (
              'Nokta'.tr,
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: c, width: 3),
                ),
              ),
            ),
          ],
          a.lazer,
          (i) => a.lazer = i,
        ),
        const SizedBox(height: 6),
        _secenek('Tek renk'.tr, !a.gokkusagi, () => a.gokkusagi = false),
        _secenek('Gökkuşağı'.tr, a.gokkusagi, () => a.gokkusagi = true),
        if (!a.gokkusagi) _renkler(a.lazerRengi, (c) => a.lazerRengi = c),
      ]),
    ];
  }

  List<Widget> _stil() => [
    _bas('Stili değiştir'.tr),
    _ic([
      _kaydirac('Kalınlık'.tr, a.stilKalinligi, (v) => a.stilKalinligi = v),
      _renkler(a.stilRengi, (c) => a.stilRengi = c),
    ]),
  ];

  List<Widget> _sekil() {
    const yollar = [
      'M12 4a8 8 0 110 16 8 8 0 010-16z',
      'M4 6h16v12H4z',
      'M12 4.500L20.500 19h-17z',
      'M4 12h15M13.500 6.500L19 12l-5.500 5.500',
      'M5 19L19 5',
    ];
    return [
      _bas('Şekil'.tr),
      _ic([
        _haplar(
          [
            for (final s in SekilTuru.values)
              (
                s.ad,
                Simge(
                  SimgeVeri(yollar[s.index], kalinlik: 1.7),
                  boyut: 20,
                  renk: context.renk.yazi,
                ),
              ),
          ],
          a.sekil.index,
          (i) => a.sekil = SekilTuru.values[i],
        ),
        _kaydirac('Kalınlık'.tr, a.sekilKalinligi, (v) => a.sekilKalinligi = v),
        _renkler(a.sekilRengi, (c) => a.sekilRengi = c),
      ]),
    ];
  }
}

/// − ve + düğmeli, üstünde numara yazan kaydıraç.
class NumaraliKaydirac extends StatelessWidget {
  const NumaraliKaydirac({
    super.key,
    required this.ad,
    required this.deger,
    required this.onDegis,
    this.opaklikRengi,
  });

  final String ad;
  final int deger;
  final ValueChanged<int> onDegis;
  final Color? opaklikRengi;

  void _yaz(num v) {
    final n = v.round().clamp(1, 100);
    if (n != deger) onDegis(n);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget dugme(SimgeVeri s, String etiket, int fark) => Dokun(
      etiket: etiket,
      onTap: () => _yaz(deger + fark),
      child: SizedBox(
        width: 38,
        height: 48,
        child: Center(child: Simge(s, boyut: 24, renk: r.yazi)),
      ),
    );
    return SizedBox(
      height: 56,
      child: OverflowBox(
        maxWidth: 276,
        minWidth: 276,
        child: SoldanSaga(
          child: Row(
            children: [
              dugme(S.ayrac, '{0} azalt'.trp([ad]), -5),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, k) {
                    final en = k.maxWidth;
                    void surukle(Offset p) =>
                        _yaz((p.dx - 14) / (en - 28) * 100);
                    return Semantics(
                      slider: true,
                      label: ad,
                      value: '$deger',
                      increasedValue: '${(deger + 5).clamp(1, 100)}',
                      decreasedValue: '${(deger - 5).clamp(1, 100)}',
                      onIncrease: () => _yaz(deger + 5),
                      onDecrease: () => _yaz(deger - 5),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => surukle(d.localPosition),
                        onHorizontalDragUpdate: (d) => surukle(d.localPosition),
                        child: CustomPaint(
                          size: Size(en, 48),
                          painter: _KaydiracBoyaci(
                            deger,
                            r.koyu
                                ? const Color(0xFF48484B)
                                : const Color(0xFFD6D6DB),
                            r.koyu
                                ? const Color(0xFF949497)
                                : const Color(0xFF9B9BA0),
                            opaklikRengi,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              dugme(S.arti, '{0} artır'.trp([ad]), 5),
            ],
          ),
        ),
      ),
    );
  }
}

class _KaydiracBoyaci extends CustomPainter {
  _KaydiracBoyaci(this.deger, this.yol, this.nokta, this.opaklik);
  final int deger;
  final Color yol;
  final Color nokta;
  final Color? opaklik;

  @override
  void paint(Canvas t, Size b) {
    final y = b.height / 2;
    final serit = RRect.fromLTRBR(
      0,
      y - 7,
      b.width,
      y + 7,
      const Radius.circular(7),
    );
    if (opaklik == null) {
      t.drawRRect(serit, Paint()..color = yol);
      for (var i = 0; i < 10; i++) {
        t.drawCircle(
          Offset(b.width * (13 + i * 17.1) / 180, y),
          1 + i * .14,
          Paint()..color = nokta,
        );
      }
    } else {
      t
        ..save()
        ..clipRRect(serit)
        ..drawRect(serit.outerRect, Paint()..color = const Color(0xFF2A2A2A));
      final p = Paint()..color = const Color(0xFF555555);
      for (var x = 0; x * 3.5 < b.width; x++) {
        for (var s = 0; s < 4; s++) {
          if ((x + s).isEven) {
            t.drawRect(Rect.fromLTWH(x * 3.5, y - 7 + s * 3.5, 3.5, 3.5), p);
          }
        }
      }
      t
        ..drawRect(
          serit.outerRect,
          Paint()
            ..shader = LinearGradient(
              colors: [opaklik!.withValues(alpha: 0), opaklik!],
            ).createShader(serit.outerRect),
        )
        ..restore();
    }
    final o = Offset(14 + (b.width - 28) * deger / 100, y);
    final yuvarlak = opaklik == null
        ? const Color(0xFF88888B)
        : Color.lerp(const Color(0xFF88888B), opaklik, .45)!;
    t
      ..drawCircle(
        o.translate(0, 1),
        14,
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      )
      ..drawCircle(o, 14, Paint()..color = yuvarlak);
    final m = TextPainter(
      text: TextSpan(
        text: '$deger',
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: Color(0xFFFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    m.paint(t, o - Offset(m.width / 2, m.height / 2));
    m.dispose();
  }

  @override
  bool shouldRepaint(_KaydiracBoyaci e) =>
      e.deger != deger || e.opaklik != opaklik || e.yol != yol;
}

class _HatOrnegi extends StatelessWidget {
  const _HatOrnegi(this.hat, this.renk);
  final HatTuru hat;
  final Color renk;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(44, 8), painter: _HatBoyaci(hat, renk));
}

class _HatBoyaci extends CustomPainter {
  _HatBoyaci(this.hat, this.renk);
  final HatTuru hat;
  final Color renk;

  @override
  void paint(Canvas t, Size b) {
    final p = Paint()
      ..color = renk
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    switch (hat) {
      case HatTuru.duz:
        t.drawLine(const Offset(4, 4), const Offset(40, 4), p);
      case HatTuru.incelen:
        t.drawPath(
          svgYolu(
            'M4 1.800q18 .7 36 .9v2.200q-18 .2-36 1.300a2.200 2.200 0 010-4.400z',
          ),
          Paint()..color = renk,
        );
      case HatTuru.kesikli:
        for (var x = 4.0; x < 38; x += 14) {
          t.drawLine(Offset(x, 4), Offset(x + 7, 4), p);
        }
      case HatTuru.noktali:
        for (var x = 4.0; x <= 40; x += 7) {
          t.drawCircle(Offset(x, 4), 2, Paint()..color = renk);
        }
    }
  }

  @override
  bool shouldRepaint(_HatBoyaci e) => e.hat != hat || e.renk != renk;
}

/// Hazır kalemin küçük dalgalı örneği.
class _KalemOrnegi extends StatelessWidget {
  const _KalemOrnegi(this.k, this.renk);
  final KalemAyari k;
  final Color renk;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(70, 30), painter: _OrnekBoyaci(k, renk));
}

class _OrnekBoyaci extends CustomPainter {
  _OrnekBoyaci(this.k, this.renk);
  final KalemAyari k;
  final Color renk;

  @override
  void paint(Canvas t, Size b) => t.drawPath(
    Path()
      ..moveTo(6, b.height * .65)
      ..cubicTo(24, -4, 34, b.height + 6, b.width - 6, b.height * .3),
    Paint()
      ..color = renk.withValues(alpha: k.etkinOpaklik)
      ..style = PaintingStyle.stroke
      ..strokeWidth = k.tur.kalinlik(k.kalinlik.toDouble()).clamp(1.2, 18)
      ..strokeCap = StrokeCap.round,
  );

  @override
  bool shouldRepaint(_OrnekBoyaci e) => e.k != k || e.renk != renk;
}
