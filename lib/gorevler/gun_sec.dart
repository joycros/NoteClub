import 'package:flutter/material.dart';

import '../ortak/bicim.dart';
import '../ortak/pencere.dart';
import '../takvim/ay_izgarasi.dart';

/// Takvimden gün seçtirir; vazgeçilirse boş döner.
Future<DateTime?> gunSec(BuildContext context, DateTime ilk) =>
    altPencere<DateTime>(context, icerik: (_) => _GunSec(ilk));

class _GunSec extends StatefulWidget {
  const _GunSec(this.ilk);
  final DateTime ilk;

  @override
  State<_GunSec> createState() => _GunSecState();
}

class _GunSecState extends State<_GunSec> {
  late DateTime _ay = DateTime(widget.ilk.year, widget.ilk.month);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: PencereBasligi(
            '${aylar[_ay.month - 1]} ${_ay.year}',
            sag: AyOklari(
              degis: (n) =>
                  setState(() => _ay = DateTime(_ay.year, _ay.month + n)),
            ),
          ),
        ),
        const SizedBox(height: 6),
        AyIzgarasi(
          ay: _ay,
          secili: widget.ilk,
          satirBoyu: 52,
          onSec: (g) => Navigator.pop(context, g),
        ),
      ],
    ),
  );
}
