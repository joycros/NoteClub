import 'package:flutter/material.dart';

import '../dil/dil.dart';
import 'parcalar.dart';
import 'pencere.dart';

/// Resmin ya da çizimin altına yazılacak yazı; boş bırakılırsa açıklama kalkar.
class AciklamaPenceresi extends StatefulWidget {
  const AciklamaPenceresi(this.ilk, {super.key, this.ipucu});
  final String ilk;
  final String? ipucu;

  @override
  State<AciklamaPenceresi> createState() => _AciklamaPenceresiState();
}

class _AciklamaPenceresiState extends State<AciklamaPenceresi> {
  late final _y = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _y.dispose();
    super.dispose();
  }

  void _bitir() => Navigator.pop(context, _y.text.trim());

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PencereBasligi('Açıklama'.tr),
        const SizedBox(height: 14),
        YaziKutusu(
          denetleyici: _y,
          ipucu: widget.ipucu ?? 'Bu resimde ne var?'.tr,
          odak: true,
          enFazla: 300,
          bitince: (_) => _bitir(),
        ),
        const SizedBox(height: 16),
        AnaDugme('Kaydet'.tr, onTap: _bitir),
      ],
    ),
  );
}
