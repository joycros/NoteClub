import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';

/// Tek satır ad sorar; vazgeçilirse boş döner.
Future<String?> adSor(
  BuildContext context, {
  required String baslik,
  required String ilk,
  required String ipucu,
}) => altPencere<String>(
  context,
  icerik: (_) => _AdPenceresi(baslik: baslik, ilk: ilk, ipucu: ipucu),
);

class _AdPenceresi extends StatefulWidget {
  const _AdPenceresi({
    required this.baslik,
    required this.ilk,
    required this.ipucu,
  });
  final String baslik;
  final String ilk;
  final String ipucu;

  @override
  State<_AdPenceresi> createState() => _AdPenceresiState();
}

class _AdPenceresiState extends State<_AdPenceresi> {
  late final _ad = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  void _bitir() {
    final t = _ad.text.trim();
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PencereBasligi(widget.baslik),
        const SizedBox(height: 14),
        YaziKutusu(
          denetleyici: _ad,
          ipucu: widget.ipucu,
          odak: true,
          degisince: (_) => setState(() {}),
          bitince: (_) => _bitir(),
        ),
        const SizedBox(height: 16),
        AnaDugme('Kaydet'.tr, onTap: _ad.text.trim().isEmpty ? null : _bitir),
      ],
    ),
  );
}
