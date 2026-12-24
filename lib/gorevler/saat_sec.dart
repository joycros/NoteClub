import 'package:flutter/cupertino.dart';

import '../dil/dil.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';

/// Saat seçtirir. Vazgeçilirse boş döner; "Saatsiz" seçilirse dakika boştur.
Future<({int? dakika})?> saatSec(
  BuildContext context,
  int? secili,
  DateTime gun,
) => altPencere<({int? dakika})>(
  context,
  icerik: (_) => _SaatSec(secili ?? hazirSaat(DateTime.now(), gun)),
);

/// Hazır gelen saat: bir sonraki tam saat. Bugünün son saatinde gece yarısını
/// aşıp geçmişe düşmez.
int hazirSaat(DateTime simdi, DateTime gun) {
  if (simdi.hour < 23) return (simdi.hour + 1) * 60;
  return gunFarki(simdi, gun) == 0 ? 23 * 60 + 59 : 9 * 60;
}

class _SaatSec extends StatefulWidget {
  const _SaatSec(this.ilk);
  final int ilk;

  @override
  State<_SaatSec> createState() => _SaatSecState();
}

class _SaatSecState extends State<_SaatSec> {
  late int _dk = widget.ilk;
  late final _s = FixedExtentScrollController(initialItem: _dk ~/ 60);
  late final _d = FixedExtentScrollController(initialItem: _dk % 60);

  @override
  void dispose() {
    _s.dispose();
    _d.dispose();
    super.dispose();
  }

  Widget _teker(
    String etiket,
    FixedExtentScrollController c,
    int n,
    ValueChanged<int> f,
  ) {
    final r = context.renk;
    return SizedBox(
      width: 86,
      child: Semantics(
        label: etiket,
        child: CupertinoPicker.builder(
          scrollController: c,
          itemExtent: 46,
          squeeze: 1.05,
          diameterRatio: 1.6,
          selectionOverlay: null,
          onSelectedItemChanged: (i) => f(i % n),
          itemBuilder: (_, i) => Center(
            child: Text(
              '${i % n}'.padLeft(2, '0'),
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w600,
                color: r.yazi,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi('Saat'.tr),
          const SizedBox(height: 6),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: SizedBox(
              height: 178,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: r.vurgu.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  SoldanSaga(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _teker(
                          'Saat'.tr,
                          _s,
                          24,
                          (i) => _dk = i * 60 + _dk % 60,
                        ),
                        Text(
                          ':',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w600,
                            color: r.yazi,
                          ),
                        ),
                        _teker(
                          'Dakika'.tr,
                          _d,
                          60,
                          (i) => _dk = _dk ~/ 60 * 60 + i,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AnaDugme(
                  'Saatsiz'.tr,
                  ikincil: true,
                  onTap: () => Navigator.pop(context, (dakika: null)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnaDugme(
                  'Tamam'.tr,
                  onTap: () => Navigator.pop(context, (dakika: _dk)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
