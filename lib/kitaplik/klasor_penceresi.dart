import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'klasor_simgesi.dart';

/// Yeni klasör ekler ya da [klasor] verilirse onu düzenler.
/// Vazgeçilirse boş döner.
Future<Klasor?> klasorPenceresi(
  BuildContext context, {
  String? ustId,
  String? alanId,
  Klasor? klasor,
}) => altPencere<Klasor>(
  context,
  icerik: (_) => _KlasorPenceresi(
    ustId: klasor?.ustId ?? ustId,
    alanId: klasor?.alanId ?? alanId,
    klasor: klasor,
  ),
);

class _KlasorPenceresi extends StatefulWidget {
  const _KlasorPenceresi({this.ustId, this.alanId, this.klasor});
  final String? ustId;

  /// Boşsa açık alan.
  final String? alanId;
  final Klasor? klasor;

  @override
  State<_KlasorPenceresi> createState() => _KlasorPenceresiState();
}

class _KlasorPenceresiState extends State<_KlasorPenceresi> {
  late final _ad = TextEditingController(text: widget.klasor?.ad ?? '');

  /// Kullanıcı bir renge dokunana kadar boş kalır.
  VurguRenk? _secilen;
  bool _kaydediliyor = false;
  VurguRenk get _renk =>
      _secilen ??
      widget.klasor?.renk ??
      context.depoOku.yeniKlasorRengi(widget.ustId, widget.alanId);

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  Future<void> _ekle() async {
    // Çift dokunuş iki klasör eklemesin.
    if (_ad.text.trim().isEmpty || _kaydediliyor) return;
    _kaydediliyor = true;
    final gezgin = Navigator.of(context);
    final depo = context.depoOku;
    final eski = widget.klasor;
    try {
      if (eski != null) {
        await depo.klasorDuzenle(eski.id, ad: _ad.text, renk: _secilen);
        gezgin.pop(depo.klasorBul(eski.id));
      } else {
        gezgin.pop(
          await depo.klasorEkle(
            _ad.text,
            renk: _secilen,
            ustId: widget.ustId,
            alanId: widget.alanId,
          ),
        );
      }
    } finally {
      _kaydediliyor = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final depo = context.depoOku;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi(
            widget.klasor == null ? 'Yeni klasör'.tr : 'Klasörü düzenle'.tr,
            alt: depo.yolYazisi(widget.alanId ?? depo.alan.id, widget.ustId),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              KlasorSimgesi(_renk, genislik: 52),
              const SizedBox(width: 14),
              Expanded(
                child: YaziKutusu(
                  denetleyici: _ad,
                  ipucu: 'Klasör adı'.tr,
                  odak: widget.klasor == null,
                  enFazla: 60,
                  degisince: (_) => setState(() {}),
                  bitince: (_) => _ekle(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          RenkSirasi(secili: _renk, onSec: (v) => setState(() => _secilen = v)),
          const SizedBox(height: 16),
          AnaDugme(
            widget.klasor == null ? 'Ekle'.tr : 'Kaydet'.tr,
            onTap: _ad.text.trim().isEmpty ? null : _ekle,
          ),
        ],
      ),
    );
  }
}

/// Sekiz uygulama renginin yan yana sırası.
class RenkSirasi extends StatelessWidget {
  const RenkSirasi({
    super.key,
    required this.secili,
    required this.onSec,
    this.renkler = VurguRenk.values,
  });

  final VurguRenk secili;
  final ValueChanged<VurguRenk> onSec;
  final List<VurguRenk> renkler;

  @override
  Widget build(BuildContext context) => KayanSira(
    children: [
      for (final v in renkler)
        RenkDairesi(
          renk: v.acikTon,
          etiket: 'Renk: {0}'.trp([v.okunus]),
          secili: v == secili,
          onTap: () => onSec(v),
        ),
    ],
  );
}
