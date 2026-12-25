import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_araclari.dart';
import 'murekkep.dart';
import 'renk_secici.dart';

/// Renk sırasının sayfaları. İlki uygulamanın kâğıda göre ton değiştiren
/// renkleri; diğerleri hep aynı kalan renkler.
const paletler = <(String, List<int>)>[
  ('Uygulama renkleri', [0, 1, 2, 3, 4, 5, 6, 7]),
  (
    'Canlı renkler',
    [
      0xFFE5252A,
      0xFFFF7A1A,
      0xFFFFD60A,
      0xFF2DBE60,
      0xFF14B8B8,
      0xFF1E7BFF,
      0xFF7A3DF0,
      0xFFE8388F,
    ],
  ),
  (
    'Yumuşak renkler',
    [
      0xFFF7B5AE,
      0xFFFAD3A3,
      0xFFF6EBA3,
      0xFFB8E3B4,
      0xFFAEE3E0,
      0xFFB1CDF7,
      0xFFD0BEF5,
      0xFFF5BCD6,
    ],
  ),
  (
    'Koyu renkler ve griler',
    [
      0xFF8C1D18,
      0xFF8A5A22,
      0xFF2F5D34,
      0xFF1D4E6B,
      0xFF2B2F77,
      0xFF55565B,
      0xFF9C9DA3,
      0xFFDADBDF,
    ],
  ),
];

/// Son kullanılan renkler; en yenisi başta, en çok yedi tane.
void renkKullanildi(AracAyarlari a, int renk) => a.sonRenkler = [
  renk,
  ...a.sonRenkler.where((x) => x != renk),
].take(7).toList();

String renkAdi(int r) {
  if (!Murekkep.ozel(r)) return Murekkep.adlar[r.clamp(0, 7)];
  for (final (ad, l) in paletler) {
    final i = l.indexOf(r);
    if (i >= 0) return '${ad.tr} ${i + 1}';
  }
  return 'özel'.tr;
}

/// Yana kaydırılan renk sırası: önce son kullanılanlar, sonra paletler.
/// Altındaki noktalar hangi sayfada olunduğunu gösterir.
class RenkSirasi extends StatefulWidget {
  const RenkSirasi({
    super.key,
    required this.secili,
    required this.araclar,
    required this.onSec,
    this.damlalik,
  });

  final int secili;
  final AracAyarlari araclar;
  final ValueChanged<int> onSec;

  /// Kâğıttan renk alma; boşsa düğmesi çıkmaz.
  final VoidCallback? damlalik;

  @override
  State<RenkSirasi> createState() => _RenkSirasiState();
}

class _RenkSirasiState extends State<RenkSirasi> {
  late int _sayfa = _ilkSayfa();
  late final _denetim = PageController(initialPage: _sayfa);

  int _ilkSayfa() {
    for (final (i, (_, l)) in paletler.indexed) {
      if (l.contains(widget.secili)) return i + 1;
    }
    return 0;
  }

  @override
  void dispose() {
    _denetim.dispose();
    super.dispose();
  }

  Future<void> _baska() async {
    final s = widget.secili;
    final y = await renkSec(
      context,
      Murekkep.ornek(s, koyu: KagitTonu.of(context)),
      sonlar: widget.araclar.sonRenkler,
    );
    if (y != null && mounted) widget.onSec(y);
  }

  Future<void> _palet() async {
    final y = await paletSec(
      context,
      widget.secili,
      kagitKoyu: KagitTonu.of(context),
    );
    if (y == paletBaska) return mounted ? _baska() : null;
    if (y != null && mounted) widget.onSec(y);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget yer(Widget w) => Expanded(child: Center(child: w));
    Widget renk(int c) =>
        yer(_RenkNoktasi(c, widget.secili == c, () => widget.onSec(c)));
    Widget dugme(String ad, Widget w, VoidCallback f) => yer(
      Dokun(
        etiket: ad,
        onTap: f,
        child: SizedBox(width: 28, height: 40, child: Center(child: w)),
      ),
    );
    final sonlar = widget.araclar.sonRenkler;
    final sayfalar = [
      Row(
        children: [
          for (var i = 0; i < 7; i++)
            if (i < sonlar.length)
              renk(sonlar[i])
            else
              yer(
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: r.silik.withValues(alpha: .45),
                      width: 1.3,
                    ),
                  ),
                ),
              ),
          if (widget.damlalik case final f?)
            dugme(
              'Kâğıttan renk al'.tr,
              Simge(S.damlalik, boyut: 22, renk: r.yazi),
              f,
            ),
          dugme(
            'Bütün renkler'.tr,
            CustomPaint(size: const Size(20, 14), painter: _Izgara()),
            _palet,
          ),
        ],
      ),
      for (final (_, l) in paletler)
        Row(
          children: [
            for (final c in l) renk(c),
            dugme(
              'Başka renk'.tr,
              Container(
                width: 25,
                height: 25,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: renkCarki,
                ),
              ),
              _baska,
            ),
          ],
        ),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: PageView(
              controller: _denetim,
              onPageChanged: (i) => setState(() => _sayfa = i),
              children: sayfalar,
            ),
          ),
          Semantics(
            label: 'Renk sayfası'.tr,
            value: '${_sayfa + 1} / ${sayfalar.length}',
            onIncrease: _sayfa < sayfalar.length - 1
                ? () => _git(_sayfa + 1)
                : null,
            onDecrease: _sayfa > 0 ? () => _git(_sayfa - 1) : null,
            increasedValue: _sayfa < sayfalar.length - 1
                ? '${_sayfa + 2} / ${sayfalar.length}'
                : null,
            decreasedValue: _sayfa > 0 ? '$_sayfa / ${sayfalar.length}' : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < sayfalar.length; i++)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: () => _git(i),
                    child: SizedBox(
                      width: 20,
                      height: 22,
                      child: Center(
                        child: i == 0
                            ? Simge(
                                S.saat,
                                boyut: 13,
                                kalinlik: 2.4,
                                renk: _sayfa == 0 ? r.yazi : r.silik,
                              )
                            : AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _sayfa == i
                                      ? r.yazi
                                      : r.silik.withValues(alpha: .6),
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _git(int i) => _denetim.animateToPage(
    i,
    duration: const Duration(milliseconds: 240),
    curve: Curves.easeOutCubic,
  );
}

class _RenkNoktasi extends StatelessWidget {
  const _RenkNoktasi(this.renk, this.secili, this.onTap, {this.boyut = 25});
  final int renk;
  final bool secili;
  final VoidCallback onTap;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final c = Murekkep.ornek(renk, koyu: KagitTonu.of(context));
    return Dokun(
      etiket: 'Renk: {0}'.trp([renkAdi(renk)]),
      secili: secili,
      onTap: onTap,
      child: SizedBox(
        width: boyut + 3,
        height: 40,
        child: Center(
          child: Container(
            width: boyut,
            height: boyut,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c,
              border: Border.all(color: r.camKenar),
            ),
            child: secili
                ? Center(
                    child: Simge(
                      S.tik,
                      boyut: 18,
                      kalinlik: 2,
                      renk: c.computeLuminance() > .4
                          ? const Color(0xFF222222)
                          : Colors.white,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Palet penceresi düğmesindeki renkli kareler.
class _Izgara extends CustomPainter {
  static const _renkler = [
    Color(0xFFFF5C5C),
    Color(0xFFFFB03A),
    Color(0xFFF0E04A),
    Color(0xFF5FD68A),
    Color(0xFF5AA0F5),
    Color(0xFFB07CF5),
  ];

  @override
  void paint(Canvas t, Size b) {
    for (final (i, c) in _renkler.indexed) {
      t.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i % 3 * 7.5, i ~/ 3 * 7.5, 5, 5),
          const Radius.circular(1.6),
        ),
        Paint()..color = c,
      );
    }
  }

  @override
  bool shouldRepaint(_Izgara e) => false;
}

/// Paletten "Başka renk" seçildi.
const paletBaska = -1;

/// Bütün paletler tek pencerede.
Future<int?> paletSec(
  BuildContext context,
  int secili, {
  required bool kagitKoyu,
}) => altPencere<int>(
  context,
  icerik: (context) => KagitTonu(
    koyu: kagitKoyu,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi('Renkler'.tr),
          for (final (ad, l) in paletler) ...[
            const SizedBox(height: 12),
            Text(
              ad.tr,
              style: TextStyle(fontSize: 13.5, color: context.renk.ikincil),
            ),
            Row(
              children: [
                for (final c in l)
                  Expanded(
                    child: Center(
                      child: _RenkNoktasi(
                        c,
                        c == secili,
                        () => Navigator.pop(context, c),
                        boyut: 28,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          AnaDugme(
            'Başka renk'.tr,
            ikincil: true,
            onTap: () => Navigator.pop(context, paletBaska),
          ),
        ],
      ),
    ),
  ),
);
