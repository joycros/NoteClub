import 'package:flutter/material.dart';

import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'resim_icerigi.dart';

/// Kitaplık kutusunda resim sayfasının ilk resmi.
class ResimOnizleme extends StatefulWidget {
  const ResimOnizleme(this.sayfa, {super.key, required this.yoksa});
  final Sayfa sayfa;
  final Widget yoksa;

  @override
  State<ResimOnizleme> createState() => _ResimOnizlemeState();
}

class _ResimOnizlemeState extends State<ResimOnizleme> {
  String? _dosya;
  bool _hazir = false;

  @override
  void initState() {
    super.initState();
    _oku();
  }

  @override
  void didUpdateWidget(ResimOnizleme eski) {
    super.didUpdateWidget(eski);
    if (eski.sayfa.id != widget.sayfa.id ||
        eski.sayfa.degisme != widget.sayfa.degisme) {
      _oku();
    }
  }

  Future<void> _oku() async {
    final i = await context.depoOku.resimOku(widget.sayfa.id);
    if (!mounted) return;
    setState(() {
      _dosya = i.resimler.firstOrNull?.dosya;
      _hazir = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _dosya;
    if (d == null) return _hazir ? widget.yoksa : const SizedBox.expand();
    return SizedBox.expand(
      child: Image.file(
        context.depoOku.dosyalar.dosya(d),
        fit: BoxFit.cover,
        cacheWidth: 480,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => widget.yoksa,
      ),
    );
  }
}
