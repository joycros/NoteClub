import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'ana_bolumler.dart';

Future<void> ozellestirAc(BuildContext context) =>
    altPencere<void>(context, icerik: (_) => const _Ozellestir());

class _Ozellestir extends StatelessWidget {
  const _Ozellestir();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final l = depo.anaBolumler;

    void tasi(int i, int yon) {
      final y = [...l];
      y.insert(i + yon, y.removeAt(i));
      depo.anaBolumleriYaz(y);
    }

    Widget ok(SimgeVeri s, String etiket, VoidCallback? f) => Dokun(
      etiket: etiket,
      onTap: f,
      child: SizedBox(
        width: 40,
        height: 48,
        child: Center(
          child: Simge(
            s,
            boyut: 21,
            renk: r.yazi.withValues(alpha: f == null ? .25 : 1),
          ),
        ),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(15, 24, 15, 15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: PencereBasligi(
              'Ana sayfayı özelleştir'.tr,
              sag: Dokun(
                etiket: 'Sıfırla'.tr,
                onTap: depo.anaBolumleriSifirla,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Sıfırla'.tr,
                    style: TextStyle(fontSize: 14.5, color: r.ikincil),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final (i, b) in l.indexed)
            Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsetsDirectional.fromSTEB(4, 3, 12, 3),
              decoration: BoxDecoration(
                color: r.koyu
                    ? const Color(0x59000000)
                    : const Color(0x0F000000),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  ok(
                    S.yukari,
                    '{0} yukarı'.trp([b.bolum.ad]),
                    i == 0 ? null : () => tasi(i, -1),
                  ),
                  ok(
                    S.asagi,
                    '{0} aşağı'.trp([b.bolum.ad]),
                    i == l.length - 1 ? null : () => tasi(i, 1),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      b.bolum.ad,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: r.yazi,
                      ),
                    ),
                  ),
                  Anahtar(
                    acik: b.acik,
                    etiket: b.bolum.ad,
                    onDegis: (v) => depo.anaBolumleriYaz([
                      for (final x in l) x == b ? (bolum: b.bolum, acik: v) : x,
                    ]),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 7),
          AnaDugme('Tamam'.tr, onTap: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
