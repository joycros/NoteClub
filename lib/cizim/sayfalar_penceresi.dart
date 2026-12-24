import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import 'cizim_belgesi.dart';
import 'cizim_boyaci.dart';
import 'cizim_denetimi.dart';

/// Bütün kâğıtların küçük resimleri: dokununca gidilir, seçili kâğıt
/// taşınır, kopyalanır, silinir.
Future<void> sayfalariGoster(
  BuildContext context,
  CizimDenetimi d,
  ResimBellegi resimler,
) => altPencere<void>(context, icerik: (_) => _Sayfalar(d, resimler));

class _Sayfalar extends StatefulWidget {
  const _Sayfalar(this.d, this.resimler);
  final CizimDenetimi d;
  final ResimBellegi resimler;

  @override
  State<_Sayfalar> createState() => _SayfalarState();
}

class _SayfalarState extends State<_Sayfalar> {
  late int _secili = widget.d.gorunum.ortadaki;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final r = context.renk, l = d.belge.sayfalar;
        _secili = _secili.clamp(0, l.length - 1);
        Widget dugme(SimgeVeri s, String ad, VoidCallback? f, {Color? c}) =>
            Expanded(
              child: Dokun(
                etiket: ad,
                onTap: f,
                child: Opacity(
                  opacity: f == null ? .35 : 1,
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      Simge(s, renk: c ?? r.yazi, boyut: 22),
                      const SizedBox(height: 4),
                      Text(
                        ad,
                        maxLines: 1,
                        style: TextStyle(fontSize: 12, color: c ?? r.yazi),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
            );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: PencereBasligi('Sayfalar'.tr, alt: '${l.length} sayfa'),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: GridView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: .62,
                        ),
                    itemCount: l.length,
                    itemBuilder: (_, i) => Dokun(
                      etiket: 'Sayfa {0}'.trp([i + 1]),
                      secili: i == _secili,
                      onTap: () {
                        if (i == _secili) {
                          Navigator.pop(context);
                          return;
                        }
                        setState(() => _secili = i);
                        d.gorunum.sayfayaGit(i);
                      },
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  width: 2,
                                  color: i == _secili
                                      ? r.vurgu
                                      : r.vurgu.withValues(alpha: .1),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: _Kucuk(l[i], widget.resimler),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${i + 1}',
                            style: TextStyle(fontSize: 12.5, color: r.ikincil),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  dugme(S.arti, 'Ekle'.tr, () {
                    setState(() => _secili = d.sayfaEkle(sonra: _secili));
                    d.gorunum.sayfayaGit(_secili);
                  }),
                  dugme(S.kopyala, 'Kopyala'.tr, () {
                    d.sayfaKopyala(_secili);
                    setState(() => _secili++);
                    d.gorunum.sayfayaGit(_secili);
                  }),
                  dugme(
                    S.geriOk,
                    'Öne al'.tr,
                    _secili == 0
                        ? null
                        : () {
                            d.sayfaTasi(_secili, _secili - 1);
                            setState(() => _secili--);
                          },
                  ),
                  dugme(
                    S.ileriOk,
                    'Arkaya al'.tr,
                    _secili >= l.length - 1
                        ? null
                        : () {
                            d.sayfaTasi(_secili, _secili + 1);
                            setState(() => _secili++);
                          },
                  ),
                  dugme(S.cop, 'Sil'.tr, () async {
                    // Boş sayfada kaybolacak bir şey yok, sorulmaz.
                    if (!(l[_secili].bos && l[_secili].arka == null) &&
                        !await onayla(
                          context,
                          baslik: '{0}. sayfa silinsin mi?'.trp([_secili + 1]),
                          metin:
                              'Sayfa, üstündeki her şeyle birlikte silinecek. Çizimden '
                                      'çıkmadan geri al ile dönebilir.'
                                  .tr,
                          evet: 'Sil'.tr,
                        )) {
                      return;
                    }
                    if (!context.mounted) return;
                    d.sayfaSil(_secili);
                    bildir(context, 'Sayfa silindi, geri al ile döner'.tr);
                  }, c: r.sil),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Kucuk extends CustomPainter {
  _Kucuk(this.s, this.resimler) : super(repaint: resimler);
  final CizimSayfa s;
  final ResimBellegi resimler;

  @override
  void paint(Canvas t, Size b) {
    t.drawRect(Offset.zero & b, Paint()..color = s.kagit.renk.zemin);
    final k = b.width / s.boyut.width;
    t
      ..clipRect(Offset.zero & b)
      ..scale(k);
    zeminCiz(t, s, resimler, olcek: k * 2, kat: 1.8);
    for (final o in s.ogeler) {
      ogeCiz(t, o, s.kagit.renk, resimler);
    }
  }

  @override
  bool shouldRepaint(_Kucuk e) => e.s != s;
}
