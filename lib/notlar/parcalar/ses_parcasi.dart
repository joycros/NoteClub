import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../dil/dil.dart';
import '../../ortak/bicim.dart';
import '../../ortak/pencere.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';
import '../../ses/kayit_denetimi.dart';
import '../../ses/ses_calar.dart';
import '../../ses/ses_ekle.dart';
import '../../ses/ses_parcalari.dart';
import '../../veri/depo.dart';

/// Notun içindeki ses.
abstract final class SesParcasi {
  static const tur = 'ses';
  static const dosya = 'dosya';
  static const ad = 'ad';
  static const sure = 'sure';
}

Node sesDugumu(AlinanSes s) => Node(
  type: SesParcasi.tur,
  attributes: {
    SesParcasi.dosya: s.dosya,
    SesParcasi.ad: s.ad,
    SesParcasi.sure: s.sure.inMilliseconds,
  },
);

/// Paylaşılan yazıda sesin yerinde görünen: adı ve süresi.
String sesYazisi(Node n) {
  final ms = n.attributes[SesParcasi.sure] as int? ?? 0;
  return '${n.attributes[SesParcasi.ad] ?? 'Ses'.tr}, '
      '${sureYazisi(Duration(milliseconds: ms))}';
}

Widget sesYap(BuildContext context, Node n, EditorState e) =>
    _SesKutusu(n, e, key: ValueKey(n.attributes[SesParcasi.dosya]));

class _SesKutusu extends StatefulWidget {
  const _SesKutusu(this.node, this.editor, {super.key});
  final Node node;
  final EditorState editor;

  @override
  State<_SesKutusu> createState() => _SesKutusuState();
}

class _SesKutusuState extends State<_SesKutusu> {
  late final _c = SesCalar(
    context.depoOku.dosyalar
        .dosya(widget.node.attributes[SesParcasi.dosya] as String? ?? '')
        .path,
    sure: Duration(
      milliseconds: widget.node.attributes[SesParcasi.sure] as int? ?? 0,
    ),
  )..addListener(() => mounted ? setState(() {}) : null);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _menu() async {
    final e = widget.editor;
    if (!e.editable) return;
    e.selection = null;
    final sil = await altPencere<bool>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: MenuSatiri(
          simge: S.cop,
          ad: 'Sesi kaldır'.tr,
          sil: true,
          onTap: () => Navigator.pop(context, true),
        ),
      ),
    );
    if (sil ?? false) await e.apply(e.transaction..deleteNode(widget.node));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return GestureDetector(
      onLongPress: _menu,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 6, 10),
        decoration: BoxDecoration(
          color: r.panelKutu,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            CalDugmesi(caliyor: _c.caliyor, onTap: _c.calDur, boyut: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _c.bozuk
                        ? 'Bu ses açılamadı'.tr
                        : widget.node.attributes[SesParcasi.ad] as String? ??
                              'Ses'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: r.yazi,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: SesCizgisi(
                          yer: _c.yer,
                          sure: _c.sure,
                          git: _c.git,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        sureYazisi(_c.yer > Duration.zero ? _c.yer : _c.sure),
                        style: TextStyle(fontSize: 13, color: r.ikincil),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Dokun(
              etiket: 'Ses menüsü'.tr,
              onTap: _menu,
              child: SizedBox(
                width: 44,
                height: 46,
                child: Center(child: Simge(S.ucNokta, renk: r.ikincil)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Notun içine ses: pencere açar, seçilen ya da kaydedilen sesi döndürür.
Future<AlinanSes?> notaSesSec(BuildContext context, String yer) =>
    altPencere<AlinanSes>(context, icerik: (_) => _NotaSes(yer));

class _NotaSes extends StatefulWidget {
  const _NotaSes(this.yer);
  final String yer;

  @override
  State<_NotaSes> createState() => _NotaSesState();
}

class _NotaSesState extends State<_NotaSes> {
  final _k = KayitDenetimi.ornek;
  bool _kayit = false;
  bool _bitiyor = false;
  String _ad = '';

  @override
  void initState() {
    super.initState();
    _k.addListener(_degisti);
  }

  @override
  void dispose() {
    _k.removeListener(_degisti);
    // Pencere geri tuşuyla kapandıysa kayıt ayrı bir ses sayfası olarak durur.
    if (_kayit && !_bitiyor) {
      unawaited(_k.bitir().then((_) {}, onError: (_) {}));
    }
    super.dispose();
  }

  void _degisti() {
    if (mounted) setState(() {});
  }

  Future<void> _basla() async {
    final depo = context.depoOku;
    if (!await kayitHazir(context) || !mounted) return;
    _ad = kayitAdi(DateTime.now());
    try {
      await _k.basla(
        depo,
        ham: KayitDenetimi.hamAd(),
        ad: _ad,
        bitince: (k) async {
          if (k.dosya == null) return;
          if (mounted) {
            _bitiyor = true;
            Navigator.pop(context, (dosya: k.dosya!, ad: _ad, sure: k.sure));
          } else {
            await KayitDenetimi.sayfayaYaz(depo, '')(k);
          }
        },
      );
      if (mounted) setState(() => _kayit = true);
    } on Object catch (e) {
      debugPrint('Kayıt başlamadı: $e');
      if (mounted) bildir(context, 'Kayıt başlatılamadı'.tr);
    }
  }

  Future<void> _bitir() async {
    _bitiyor = true;
    try {
      final r = await _k.bitir();
      if (r.dosya != null || !mounted) return;
      bildir(context, 'Hiç ses kaydedilmedi'.tr);
    } on Object {
      if (mounted) bildir(context, 'Kayıt yazılamadı'.tr);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!_kayit) {
      return SesEkle(
        yer: widget.yer,
        kaydet: _basla,
        secildi: (s) async => Navigator.pop(context, s),
      );
    }
    final r = context.renk;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi(
            _k.duraklatildi ? 'Kayıt durakladı'.tr : 'Kaydediliyor'.tr,
            alt: widget.yer,
          ),
          const SizedBox(height: 18),
          SesDalgasi(_k.dalga),
          const SizedBox(height: 12),
          Text(
            sureYazisi(_k.sure),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: r.yazi,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: AnaDugme(
                  _k.duraklatildi ? 'Devam et'.tr : 'Duraklat'.tr,
                  ikincil: true,
                  onTap: _k.duraklatildi ? _k.surdur : _k.duraklat,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AnaDugme(
                  'Bitir ve ekle'.tr,
                  onTap: _k.suruyor ? _bitir : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
