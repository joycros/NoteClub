import 'package:appflowy_editor/appflowy_editor.dart' hide Path;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ayarlar/ayar_parcalari.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../ortak/bicim.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'not_gorunumu.dart';
import 'not_icerigi.dart';

/// Notun eski halleri. Birine dönülürse doğru döner.
class SurumGecmisi extends StatefulWidget {
  const SurumGecmisi(this.sayfaId, {super.key});
  final String sayfaId;

  static Route<bool> yol(String id) =>
      MaterialPageRoute(builder: (_) => SurumGecmisi(id));

  @override
  State<SurumGecmisi> createState() => _SurumGecmisiState();
}

class _SurumGecmisiState extends State<SurumGecmisi> {
  late final _depo = context.depoOku;
  List<Surum>? _liste;

  @override
  void initState() {
    super.initState();
    _oku();
  }

  Future<void> _oku() async {
    final l = await _depo.surumler(widget.sayfaId);
    if (mounted) setState(() => _liste = l);
  }

  Future<void> _temizle() async {
    final evet = await onayla(
      context,
      baslik: 'Geçmiş temizlensin mi?'.tr,
      metin:
          'Bu notun bütün eski halleri kalıcı olarak silinecek. Notun '
                  'kendisi ve diğer notların geçmişi durur. Bu işlem geri '
                  'alınamaz.'
              .tr,
      evet: 'Temizle'.tr,
    );
    if (!evet) return;
    await _depo.gecmisiTemizle(widget.sayfaId);
    await _oku();
  }

  Future<void> _sil(Surum s) async {
    final evet = await onayla(
      context,
      baslik: 'Bu eski hal silinsin mi?'.tr,
      metin:
          '{0} hali kalıcı olarak silinecek. Not değişmez. Bu işlem geri '
                  'alınamaz.'
              .trp([_zaman(s.zaman)]),
      evet: 'Sil'.tr,
    );
    if (!evet) return;
    await _depo.surumSil(s.id);
    await _oku();
  }

  Future<void> _ac(Surum s) async {
    final dondu = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _Onizleme(widget.sayfaId, s)),
    );
    if (!mounted) return;
    if (dondu == true) return Navigator.of(context).pop(true);
    await _oku();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final l = _liste;
    return AltSayfa(
      baslik: 'Sürüm geçmişi'.tr,
      sag: l == null || l.isEmpty
          ? null
          : SilHapi('Geçmişi temizle'.tr, onTap: _temizle),
      children: [
        if (l != null && l.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 110),
            child: BosYazi(
              simge: S.gecmis,
              baslik: 'Henüz eski hali yok'.tr,
              alt: 'Notu değiştirdikçe önceki halleri burada birikir'.tr,
            ),
          ),
        if (l != null && l.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              'Son {0} eski hal saklanır. Birini silmek için üstüne basılı '
                      'tut.'
                  .trp([DepoSurumler.enCok]),
              style: TextStyle(fontSize: 14, height: 1.4, color: r.ikincil),
            ),
          ),
        for (final s in l ?? const <Surum>[])
          Dokun(
            kucul: .985,
            etiket: _zaman(s.zaman),
            onTap: () => _ac(s),
            onLongPress: () => _sil(s),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _zaman(s.zaman),
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.25,
                              fontWeight: FontWeight.w600,
                              color: r.yazi,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (s.baslik.isNotEmpty) s.baslik,
                              if (s.ozet.isNotEmpty)
                                s.ozet.replaceAll('\n', ' '),
                            ].join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13.5, color: r.ikincil),
                          ),
                        ],
                      ),
                    ),
                    Simge(S.ileriOk, boyut: 18, renk: r.silik),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String _zaman(DateTime z) =>
    '${gunYazisi(z)}, ${z.hour.toString().padLeft(2, '0')}:'
    '${z.minute.toString().padLeft(2, '0')}';

class _Onizleme extends StatefulWidget {
  const _Onizleme(this.sayfaId, this.surum);
  final String sayfaId;
  final Surum surum;

  @override
  State<_Onizleme> createState() => _OnizlemeState();
}

class _OnizlemeState extends State<_Onizleme> {
  EditorState? _e;
  bool _donuyor = false;

  @override
  void initState() {
    super.initState();
    context.depoOku.surumIcerigi(widget.surum.id).then((s) {
      if (!mounted) return;
      if (s == null) return _artikYok();
      setState(() => _e = EditorState(document: belgeOku(s))..editable = false);
    });
  }

  @override
  void dispose() {
    _e?.dispose();
    super.dispose();
  }

  /// Eski hal, bu sayfa açılırken ya da açıkken silinmiş.
  void _artikYok() {
    final mesaj = ScaffoldMessenger.of(context);
    Navigator.of(context).pop(false);
    bildirimGoster(mesaj, 'Bu eski hal artık yok'.tr);
  }

  Future<void> _don() async {
    if (_donuyor) return;
    _donuyor = true;
    final gezgin = Navigator.of(context);
    final mesaj = ScaffoldMessenger.of(context);
    final dondu = await context.depoOku.surumeDon(
      widget.sayfaId,
      widget.surum.id,
    );
    if (!mounted) return;
    if (!dondu) return _artikYok();
    gezgin.pop(true);
    bildirimGoster(
      mesaj,
      '{0} haline dönüldü'.trp([_zaman(widget.surum.zaman)]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final m = MediaQuery.paddingOf(context);
    final e = _e;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        body: Ortala(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(12, m.top + 14, 16, 8),
                child: Row(
                  children: [
                    YuvarlakDugme(
                      simge: S.geri,
                      etiket: 'Geri'.tr,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _zaman(widget.surum.zaman),
                        style: TextStyle(fontSize: 16, color: r.ikincil),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: e == null
                    ? const SizedBox.shrink()
                    : AppFlowyEditor(
                        editorState: e,
                        editable: false,
                        disableSelectionService: true,
                        disableKeyboardService: true,
                        editorStyle: notStili(
                          r,
                          boyut: notBoyutu(context.depo),
                        ),
                        blockComponentBuilders: notParcalari(
                          r,
                          boyut: notBoyutu(context.depo),
                          ipucu: '',
                        ),
                        header: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
                          child: BuyukBaslik(
                            widget.surum.baslik.isEmpty
                                ? 'Adsız not'.tr
                                : widget.surum.baslik,
                            boyut: 33,
                          ),
                        ),
                      ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, m.bottom + 16),
                child: AnaDugme(
                  'Bu hale dön'.tr,
                  onTap: e == null ? null : _don,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
