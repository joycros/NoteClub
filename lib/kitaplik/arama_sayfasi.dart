import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kitaplik_parcalari.dart';
import 'sayfa_ac.dart';

/// Açık çalışma alanında sayfa adı, içerik ve klasör adı arar.
class AramaSayfasi extends StatefulWidget {
  const AramaSayfasi({super.key, required this.klasorAc});

  final void Function(String id) klasorAc;

  static Route<void> yol({KabukState? kabuk}) => MaterialPageRoute(
    builder: (_) => AramaSayfasi(
      klasorAc: (id) => (kabuk ?? Kabuk.anahtar.currentState)?.klasorAc(id),
    ),
  );

  @override
  State<AramaSayfasi> createState() => _AramaSayfasiState();
}

class _AramaSayfasiState extends State<AramaSayfasi> {
  final _yazi = TextEditingController();

  @override
  void dispose() {
    _yazi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final m = MediaQuery.of(context);
    final aranan = _yazi.text.trim();
    final sonuc = depo.ara(aranan);
    final bos = sonuc.klasorler.isEmpty && sonuc.sayfalar.isEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        body: Ortala(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, m.padding.top + 10, 16, 10),
                child: Row(
                  children: [
                    YuvarlakDugme(
                      simge: S.geri,
                      etiket: 'Geri'.tr,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _yazi,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        style: TextStyle(fontSize: 16.5, color: r.yazi),
                        decoration: InputDecoration(
                          hintText: '{0} içinde ara'.trp([depo.alan.ad]),
                          hintStyle: TextStyle(color: r.silik),
                          filled: true,
                          isDense: true,
                          fillColor: r.kart,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                          suffixIcon: aranan.isEmpty
                              ? null
                              : Dokun(
                                  etiket: 'Temizle'.tr,
                                  onTap: () => setState(_yazi.clear),
                                  child: SizedBox(
                                    width: 46,
                                    child: Center(
                                      child: Simge(
                                        S.carpi,
                                        boyut: 19,
                                        renk: r.ikincil,
                                      ),
                                    ),
                                  ),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: aranan.isEmpty || bos
                    ? Center(
                        child: SingleChildScrollView(
                          child: BosYazi(
                            simge: S.ara,
                            baslik: aranan.isEmpty
                                ? 'Not, çizim ve klasörlerinde ara'.tr
                                : '“{0}” bulunamadı'.trp([aranan]),
                          ),
                        ),
                      )
                    : ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          m.padding.bottom + 24,
                        ),
                        children: [
                          if (sonuc.klasorler.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: KlasorIzgarasi(
                                klasorler: sonuc.klasorler,
                                kart: (k) => KlasorKarti(
                                  k,
                                  onTap: () {
                                    Navigator.pop(context);
                                    widget.klasorAc(k.id);
                                  },
                                ),
                              ),
                            ),
                          for (final s in sonuc.sayfalar)
                            SayfaSatiri(
                              s,
                              altYazi: _parca(s, aranan, r, depo),
                              onTap: () => sayfaAc(context, s.id),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// İçerikte bulunan yerin çevresi, aranan kelime kalın; adla bulunduysa
  /// sayfanın yeri.
  InlineSpan _parca(Sayfa s, String aranan, Renkler r, Depo depo) {
    final kelime = aramaHali(aranan.split(RegExp(r'\s+')).first);
    final metin = s.ozet.replaceAll('\n', ' ');
    final i = s.kilitli ? -1 : aramaHali(metin).indexOf(kelime);
    if (i < 0 || metin.length != aramaHali(metin).length) {
      return TextSpan(text: depo.yolYazisi(s.alanId, s.klasorId));
    }
    final bas = i > 18 ? i - 18 : 0;
    return TextSpan(
      children: [
        TextSpan(text: '${bas > 0 ? '…' : ''}${metin.substring(bas, i)}'),
        TextSpan(
          text: metin.substring(i, i + kelime.length),
          style: TextStyle(fontWeight: FontWeight.w700, color: r.yazi),
        ),
        TextSpan(
          text: metin.substring(
            i + kelime.length,
            (i + kelime.length + 80).clamp(0, metin.length),
          ),
        ),
      ],
    );
  }
}
