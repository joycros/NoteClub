import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/tema.dart';
import 'cizim_belgesi.dart';
import 'kagit.dart';
import 'murekkep.dart';

/// Kâğıt penceresi: arka plan, şablon, renk ve aralık. Her dokunuş arkadaki
/// kâğıtta hemen görünür.
Future<void> kagitSec(
  BuildContext context, {
  required Kagit ilk,
  required ValueChanged<Kagit> degisti,
}) => altPencere<void>(
  context,
  karartma: Colors.transparent,
  icerik: (_) => _KagitPenceresi(ilk, degisti),
);

class _KagitPenceresi extends StatefulWidget {
  const _KagitPenceresi(this.ilk, this.degisti);
  final Kagit ilk;
  final ValueChanged<Kagit> degisti;

  @override
  State<_KagitPenceresi> createState() => _KagitPenceresiState();
}

class _KagitPenceresiState extends State<_KagitPenceresi> {
  late Kagit _k = widget.ilk;
  late bool _sablon = KagitDeseni.sablonlar.contains(_k.desen);

  void _yaz(Kagit k) {
    setState(() => _k = k);
    widget.degisti(k);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Kâğıt'.tr,
                      style: TextStyle(
                        fontFamily: baslikYazi,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        color: r.yazi,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 198,
                  child: _Bolmeli(
                    adlar: ['Arka plan'.tr, 'Şablon'.tr],
                    secili: _sablon ? 1 : 0,
                    onSec: (i) => setState(() => _sablon = i == 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: _sablon
                  ? Column(
                      children: [
                        _sira(KagitDeseni.sablonlar.sublist(0, 4), 1.24),
                        const SizedBox(height: 10),
                        _sira(KagitDeseni.sablonlar.sublist(4), 1.24),
                      ],
                    )
                  : _sira(KagitDeseni.arkaPlanlar, 1),
            ),
            const SizedBox(height: 14),
            _etiket('Renk'.tr),
            Row(
              children: [
                for (final (i, c) in KagitRengi.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _renk(c)),
                ],
              ],
            ),
            if (_k.desen != KagitDeseni.duz &&
                _k.desen != KagitDeseni.gunluk) ...[
              const SizedBox(height: 14),
              _etiket('Aralık'.tr),
              _Bolmeli(
                adlar: [for (final a in Aralik.values) a.ad],
                secili: _k.aralik.index,
                onSec: (i) => _yaz(_k.degistir(aralik: Aralik.values[i])),
              ),
            ],
            const SizedBox(height: 16),
            AnaDugme('Tamam'.tr, onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }

  Widget _etiket(String s) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 0, 7),
    child: Text(s, style: TextStyle(fontSize: 13, color: context.renk.ikincil)),
  );

  Widget _sira(List<KagitDeseni> l, double oran) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, d) in l.indexed) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(child: _desen(d, oran)),
      ],
    ],
  );

  Widget _desen(KagitDeseni d, double oran) {
    final r = context.renk, secili = _k.desen == d;
    return Dokun(
      etiket: d.ad,
      secili: secili,
      onTap: () => _yaz(_k.degistir(desen: d)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                width: 2,
                color: secili ? r.vurgu : Colors.transparent,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: AspectRatio(
                aspectRatio: 1 / oran,
                child: CustomPaint(
                  painter: _OrnekBoyaci(_k.degistir(desen: d)),
                  foregroundPainter: secili
                      ? null
                      : _KenarBoyaci(r.vurgu.withValues(alpha: .1)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            d.ad,
            maxLines: 1,
            style: TextStyle(fontSize: 12.5, color: r.yazi),
          ),
        ],
      ),
    );
  }

  Widget _renk(KagitRengi c) {
    final r = context.renk, secili = _k.renk == c;
    return Dokun(
      etiket: 'Kâğıt rengi: {0}'.trp([c.ad]),
      secili: secili,
      onTap: () => _yaz(_k.degistir(renk: c)),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          border: Border.all(
            width: 2,
            color: secili ? r.vurgu : Colors.transparent,
          ),
        ),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.zemin,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: r.vurgu.withValues(alpha: .1)),
          ),
          child: Text(
            c.ad,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: switch (c) {
                KagitRengi.koyu => const Color(0xFFF2F2F2),
                KagitRengi.beyaz => const Color(0xFF1B1B1C),
                KagitRengi.krem => const Color(0xFF4F4630),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Deseni küçük karede gösterir: tam kâğıt şablonlarda bütünü, düzenli
/// desenlerde bir köşesi.
class _OrnekBoyaci extends CustomPainter {
  _OrnekBoyaci(this.k);
  final Kagit k;

  @override
  void paint(Canvas t, Size b) {
    final butun = const {
      KagitDeseni.cornell,
      KagitDeseni.haftalik,
      KagitDeseni.gunluk,
      KagitDeseni.zihin,
      KagitDeseni.nota,
    }.contains(k.desen);
    final olcek = butun ? b.width / a4.width : .5;
    final boy = Size(b.width / olcek, b.height / olcek);
    t.scale(olcek);
    // Küçük karede aralık sıkışmasın; ince çizgi de biraz belirginleşir.
    final ornek = butun ? k.degistir(aralik: Aralik.genis) : k;
    kagitCiz(t, boy, ornek, kat: butun ? 2.6 : 1.8, ornek: true);
  }

  @override
  bool shouldRepaint(_OrnekBoyaci e) => e.k != k;
}

class _KenarBoyaci extends CustomPainter {
  _KenarBoyaci(this.renk);
  final Color renk;

  @override
  void paint(Canvas t, Size b) => t.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & b).deflate(.5),
      const Radius.circular(17),
    ),
    Paint()
      ..color = renk
      ..style = PaintingStyle.stroke,
  );

  @override
  bool shouldRepaint(_KenarBoyaci e) => e.renk != renk;
}

/// Koyu yuvanın içinde kayan seçili hap.
class _Bolmeli extends StatelessWidget {
  const _Bolmeli({
    required this.adlar,
    required this.secili,
    required this.onSec,
  });
  final List<String> adlar;
  final int secili;
  final ValueChanged<int> onSec;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: r.koyu ? const Color(0x73000000) : const Color(0x14000000),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (final (i, ad) in adlar.indexed)
            Expanded(
              child: Dokun(
                etiket: ad,
                secili: i == secili,
                onTap: () => onSec(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == secili ? r.vurgu : r.vurgu.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    ad,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: i == secili
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: i == secili ? r.vurguUstu : r.ikincil,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
