import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';

/// Kâğıda konacak yazıyı sorar. Vazgeçilirse boş döner; boş yazı da
/// "kaldır" demektir.
Future<String?> yaziSor(BuildContext context, {String ilk = ''}) =>
    altPencere<String>(context, icerik: (_) => _YaziPenceresi(ilk));

class _YaziPenceresi extends StatefulWidget {
  const _YaziPenceresi(this.ilk);
  final String ilk;

  @override
  State<_YaziPenceresi> createState() => _YaziPenceresiState();
}

class _YaziPenceresiState extends State<_YaziPenceresi> {
  late final _d = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _d.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi(
            widget.ilk.isEmpty ? 'Yazı ekle'.tr : 'Yazıyı düzenle'.tr,
          ),
          const SizedBox(height: 14),
          Flexible(
            child: TextField(
              controller: _d,
              autofocus: true,
              minLines: 2,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(fontSize: 17, color: r.yazi),
              decoration: InputDecoration(
                hintText: 'Yazı'.tr,
                hintStyle: TextStyle(color: r.silik),
                filled: true,
                fillColor: r.koyu
                    ? const Color(0x59000000)
                    : const Color(0x12000000),
                contentPadding: const EdgeInsets.all(18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AnaDugme(
            'Tamam'.tr,
            onTap: () => Navigator.pop(context, _d.text.trim()),
          ),
        ],
      ),
    );
  }
}
