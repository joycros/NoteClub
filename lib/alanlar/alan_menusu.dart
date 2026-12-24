import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'alan_copu.dart';
import 'alan_duzenle.dart';
import 'alan_rozeti.dart';

/// Üstteki hapa dokununca açılan çalışma alanları menüsü.
Future<void> alanMenusuAc(BuildContext context, {required double ust}) {
  final kok = context;
  return ustMenu<void>(
    context,
    ust: ust,
    sol: 12,
    sag: 12,
    icerik: (context) => _AlanMenusu(kok: kok),
  );
}

class _AlanMenusu extends StatelessWidget {
  const _AlanMenusu({required this.kok});

  /// Menü kapandıktan sonra da geçerli kalan ana sayfa bağlamı.
  final BuildContext kok;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final cop = depo.silinenAlanlar.length;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(10, 18, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 0, 11, 8),
              child: Text(
                'Çalışma alanları'.tr,
                style: TextStyle(fontSize: 14, color: r.ikincil),
              ),
            ),
            for (final a in depo.alanlar) _satir(context, depo, a),
            _altSatir(
              context,
              const _KesikKare(),
              'Yeni çalışma alanı'.tr,
              () => _kapatVe(context, () => alanPenceresi(kok)),
            ),
            _altSatir(
              context,
              Simge(S.cop, renk: r.ikincil),
              'Silinen çalışma alanları'.tr,
              () => _kapatVe(context, () => alanCopunuAc(kok)),
              bilgi: cop == 0 ? null : '$cop',
              ikincil: true,
            ),
          ],
        ),
      ),
    );
  }

  void _kapatVe(BuildContext context, VoidCallback f) {
    Navigator.pop(context);
    if (kok.mounted) f();
  }

  Widget _satir(BuildContext context, Depo depo, Alan a) {
    final r = context.renk;
    final secili = a.id == depo.alan.id;
    return Container(
      decoration: BoxDecoration(
        color: secili ? r.secili : null,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Dokun(
              kucul: .985,
              secili: secili,
              etiket: '{0}, {1} sayfa'.trp([a.ad, depo.alanSayfaSayisi(a.id)]),
              onTap: () {
                context.depoOku.alanSec(a.id);
                Navigator.pop(context);
              },
              onLongPress: () =>
                  _kapatVe(context, () => alanPenceresi(kok, alan: a)),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 11, 4, 11),
                child: Row(
                  children: [
                    AlanRozeti(
                      ad: a.ad,
                      simge: a.simge,
                      renk: a.renk,
                      boyut: 46,
                      kose: 14,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.ad,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: r.yazi,
                            ),
                          ),
                          Text(
                            '{0} sayfa'.trp([depo.alanSayfaSayisi(a.id)]),
                            style: TextStyle(fontSize: 14, color: r.ikincil),
                          ),
                        ],
                      ),
                    ),
                    if (secili) Simge(S.tik, renk: r.yazi, boyut: 24),
                  ],
                ),
              ),
            ),
          ),
          Dokun(
            etiket: '{0} alanını düzenle'.trp([a.ad]),
            onTap: () => _kapatVe(context, () => alanPenceresi(kok, alan: a)),
            child: SizedBox(
              width: 44,
              height: 56,
              child: Center(
                child: Simge(S.ucNokta, boyut: 20, renk: r.ikincil),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _altSatir(
    BuildContext context,
    Widget sol,
    String ad,
    VoidCallback onTap, {
    String? bilgi,
    bool ikincil = false,
  }) {
    final r = context.renk;
    return Dokun(
      kucul: .985,
      onTap: onTap,
      etiket: bilgi == null ? ad : '$ad, $bilgi',
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          10,
          ikincil ? 4 : 11,
          14,
          ikincil ? 6 : 7,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              height: ikincil ? 36 : 46,
              child: Center(child: sol),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                ad,
                style: TextStyle(
                  fontSize: ikincil ? 15 : 16.500,
                  fontWeight: ikincil ? FontWeight.w400 : FontWeight.w500,
                  color: ikincil ? r.ikincil : r.yazi,
                ),
              ),
            ),
            if (bilgi != null)
              Text(bilgi, style: TextStyle(fontSize: 14, color: r.ikincil)),
          ],
        ),
      ),
    );
  }
}

/// "Yeni" satırındaki kesik çizgili kare.
class _KesikKare extends StatelessWidget {
  const _KesikKare();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _KesikBoyaci(context.renk.ikincil),
    child: SizedBox.square(
      dimension: 46,
      child: Center(child: Simge(S.arti, boyut: 21, renk: context.renk.yazi)),
    ),
  );
}

class _KesikBoyaci extends CustomPainter {
  _KesikBoyaci(this.renk);
  final Color renk;

  @override
  void paint(Canvas canvas, Size size) {
    final yol = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(14),
        ),
      );
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.700
      ..strokeCap = StrokeCap.round
      ..color = renk;
    for (final m in yol.computeMetrics()) {
      final adet = (m.length / 9).round();
      final adim = m.length / adet;
      for (var i = 0; i < adet; i++) {
        canvas.drawPath(m.extractPath(i * adim, i * adim + adim * .56), p);
      }
    }
  }

  @override
  bool shouldRepaint(_KesikBoyaci e) => e.renk != renk;
}
