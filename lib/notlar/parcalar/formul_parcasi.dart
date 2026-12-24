import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../dil/dil.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';

abstract final class FormulParcasi {
  static const tur = 'formul';
  static const yazi = 'yazi';
}

Node formulDugumu(String yazi) =>
    Node(type: FormulParcasi.tur, attributes: {FormulParcasi.yazi: yazi});

String formulYazisi(Node n) =>
    n.attributes[FormulParcasi.yazi] as String? ?? '';

Widget formulYap(BuildContext context, Node n, EditorState e) {
  final r = context.renk;
  final yazi = formulYazisi(n);
  Future<void> ac() async {
    if (!e.editable) return;
    e.selection = null;
    final y = await formulSor(context, ilk: yazi);
    if (y == null) return;
    await e.apply(
      y.isEmpty
          ? (e.transaction..deleteNode(n))
          : (e.transaction..updateNode(n, {FormulParcasi.yazi: y})),
    );
  }

  return Semantics(
    button: true,
    label: 'Formül: {0}'.trp([yazi]),
    excludeSemantics: true,
    onTap: ac,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: ac,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: r.panelKutu.withValues(alpha: r.koyu ? .55 : .7),
          borderRadius: BorderRadius.circular(16),
        ),
        child: FormulGoster(yazi, renk: r.yazi),
      ),
    ),
  );
}

/// Formülü çizer; yazımı yanlışsa yazıldığı gibi gösterir.
class FormulGoster extends StatelessWidget {
  const FormulGoster(
    this.yazi, {
    super.key,
    required this.renk,
    this.boyut = 20,
  });

  final String yazi;
  final Color renk;
  final double boyut;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Math.tex(
        yazi,
        textStyle: TextStyle(fontSize: boyut, color: renk),
        onErrorFallback: (_) => Text(
          yazi,
          style: TextStyle(
            fontSize: boyut * .8,
            fontFamily: 'monospace',
            color: renk,
          ),
        ),
      ),
    ),
  );
}

/// Formül yazma penceresi. Boş kaydedilirse boş yazı, vazgeçilirse null.
Future<String?> formulSor(BuildContext context, {String ilk = ''}) =>
    altPencere<String>(context, icerik: (_) => _FormulPenceresi(ilk));

class _FormulPenceresi extends StatefulWidget {
  const _FormulPenceresi(this.ilk);
  final String ilk;

  @override
  State<_FormulPenceresi> createState() => _FormulPenceresiState();
}

class _FormulPenceresiState extends State<_FormulPenceresi> {
  late final _yazi = TextEditingController(text: widget.ilk);
  final _odak = FocusNode();

  /// Düğmede görünen, eklenen; ▢ imlecin duracağı yer.
  static const _tuslar = [
    ('x²', '^{▢}'),
    ('x₂', '_{▢}'),
    ('a/b', r'\frac{▢}{}'),
    ('√', r'\sqrt{▢}'),
    ('·', r'\cdot '),
    ('×', r'\times '),
    ('±', r'\pm '),
    ('≤', r'\le '),
    ('≥', r'\ge '),
    ('≠', r'\ne '),
    ('≈', r'\approx '),
    ('∞', r'\infty '),
    ('→', r'\to '),
    ('∫', r'\int_{▢}^{}'),
    ('∑', r'\sum_{▢}^{}'),
    ('lim', r'\lim_{▢}'),
    ('π', r'\pi '),
    ('α', r'\alpha '),
    ('β', r'\beta '),
    ('θ', r'\theta '),
    ('λ', r'\lambda '),
    ('μ', r'\mu '),
    ('φ', r'\varphi '),
    ('ω', r'\omega '),
    ('Ω', r'\Omega '),
    ('Δ', r'\Delta '),
    ('ε', r'\varepsilon '),
    ('∂', r'\partial '),
    ('v⃗', r'\vec{▢}'),
    ('( )', r'\left(▢\right)'),
  ];

  @override
  void dispose() {
    _yazi.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _ekle(String s) {
    final t = _yazi.text;
    final sec = _yazi.selection.isValid
        ? _yazi.selection
        : TextSelection.collapsed(offset: t.length);
    final secili = sec.textInside(t);
    final i = s.indexOf('▢');
    final yeni = s.replaceFirst('▢', secili);
    _yazi.value = TextEditingValue(
      text: sec.textBefore(t) + yeni + sec.textAfter(t),
      selection: TextSelection.collapsed(
        offset: sec.start + (i < 0 ? yeni.length : i + secili.length),
      ),
    );
    setState(() {});
    _odak.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final y = _yazi.text.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi('Formül'.tr),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            alignment: Alignment.center,
            child: y.isEmpty
                ? Text(
                    'Örnek: V = I \\cdot R'.tr,
                    style: TextStyle(fontSize: 15, color: r.silik),
                  )
                : FormulGoster(y, renk: r.yazi, boyut: 23),
          ),
          const SizedBox(height: 8),
          YaziKutusu(
            denetleyici: _yazi,
            ipucu: 'Formülü yaz'.tr,
            odak: true,
            odakDugumu: _odak,
            duzYazi: true,
            degisince: (_) => setState(() {}),
            bitince: (s) => Navigator.pop(context, s.trim()),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (ad, ek) in _tuslar)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Dokun(
                      etiket: 'Ekle: {0}'.trp([ad]),
                      onTap: () => _ekle(ek),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 46),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: r.koyu
                              ? const Color(0x59000000)
                              : const Color(0x12000000),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          ad,
                          style: TextStyle(fontSize: 17, color: r.yazi),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnaDugme(
            widget.ilk.isEmpty ? 'Ekle'.tr : 'Kaydet'.tr,
            onTap: y.isEmpty && widget.ilk.isEmpty
                ? null
                : () => Navigator.pop(context, y),
          ),
        ],
      ),
    );
  }
}
