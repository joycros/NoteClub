import 'package:flutter/material.dart';

import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../veri/modeller.dart';
import 'ay_izgarasi.dart';

/// Tabletin büyük takvimi: her günün altında işlerin adı yazar. Bir ay ya da
/// tek hafta gösterir; verilen alanı doldurur.
class AyTablosu extends StatelessWidget {
  const AyTablosu({
    super.key,
    required this.ay,
    this.hafta,
    required this.secili,
    required this.isler,
    required this.onSec,
  });

  final DateTime ay;

  /// Doluysa yalnız bu haftanın günleri gösterilir.
  final DateTime? hafta;
  final DateTime secili;
  final List<Gorev> Function(DateTime) isler;
  final ValueChanged<DateTime> onSec;

  @override
  Widget build(BuildContext context) {
    final r = context.renk, ilk = hafta ?? AyIzgarasi.ilkGun(ay);
    final n = hafta == null ? AyIzgarasi.haftaSayisi(ay) : 1;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        decoration: BoxDecoration(
          color: r.kart,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            Row(
              children: [
                for (final g in kisaGunler)
                  Expanded(
                    child: Text(
                      g,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: r.yazi.withValues(alpha: .65),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (var h = 0; h < n; h++)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: _gun(
                          r,
                          DateTime(ilk.year, ilk.month, ilk.day + h * 7 + i),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gun(Renkler r, DateTime g) {
    final s = gunFarki(g, secili) == 0;
    final bu = hafta != null || g.month == ay.month;
    final bugun = gunFarki(g, DateTime.now()) == 0;
    final l = isler(g);
    return Dokun(
      etiket: [uzunGun(g), for (final x in l) x.ad].join(', '),
      secili: s,
      kucul: .985,
      onTap: () => onSec(g),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        margin: const EdgeInsets.all(2),
        padding: const EdgeInsets.fromLTRB(5, 5, 5, 4),
        decoration: BoxDecoration(
          color: s ? r.vurgu : r.vurgu.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            width: 1.4,
            color: !s && bugun ? r.silik : r.silik.withValues(alpha: 0),
          ),
        ),
        child: LayoutBuilder(
          builder: (_, k) {
            const satir = 22.0;
            final sigan = ((k.maxHeight - 26) / satir).floor().clamp(0, 20);
            final goster = l.length <= sigan
                ? l
                : l.take((sigan - 1).clamp(0, 20)).toList();
            final kalan = l.length - goster.length;
            return ClipRect(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 24,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: Text(
                        '${g.day}',
                        style: TextStyle(
                          fontSize: 16.5,
                          height: 1.2,
                          fontWeight: s ? FontWeight.w700 : FontWeight.w500,
                          color: s
                              ? r.vurguUstu
                              : bu
                              ? r.yazi
                              : r.silik,
                        ),
                      ),
                    ),
                  ),
                  for (final x in goster) _is(x, bu || s),
                  if (kalan > 0 && sigan > 0)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6),
                      child: Text(
                        '+$kalan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: s
                              ? r.vurguUstu.withValues(alpha: .7)
                              : r.ikincil,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _is(Gorev x, bool canli) => Opacity(
    opacity: x.bitti || !canli ? .45 : 1,
    child: Container(
      height: 19,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: x.renk.acikTon,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        hafta != null && x.saat != null
            ? '${saatYazisi(x.saat!)} ${x.ad}'
            : x.ad,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF161616),
          decoration: x.bitti ? TextDecoration.lineThrough : null,
        ),
      ),
    ),
  );
}
