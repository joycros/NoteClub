import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../ana/kabuk.dart';
import '../kitaplik/sil_onayi.dart';
import '../ortak/bicim.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'gun_sec.dart';
import 'hatirlatici.dart';
import 'saat_sec.dart';

/// Yeni görev ya da etkinlik; [gorev] verilirse onu düzenler.
class GorevPenceresi extends StatefulWidget {
  const GorevPenceresi({
    super.key,
    this.gorev,
    required this.etkinlik,
    this.gun,
  });

  final Gorev? gorev;
  final bool etkinlik;

  /// Yeni işin hazır gelen günü.
  final DateTime? gun;

  @override
  State<GorevPenceresi> createState() => _GorevPenceresiState();
}

class _GorevPenceresiState extends State<GorevPenceresi> {
  late final _ad = TextEditingController(text: widget.gorev?.ad ?? '');
  final _odak = FocusNode();
  late DateTime _gun = gunBasi(
    widget.gorev?.gun ?? widget.gun ?? DateTime.now(),
  );
  late int? _saat = widget.gorev?.saat;
  late VurguRenk _renk = widget.gorev?.renk ?? VurguRenk.sari;
  bool _yaziliyor = false;

  static const _renkler = [
    VurguRenk.sari,
    VurguRenk.mavi,
    VurguRenk.lila,
    VurguRenk.yesil,
    VurguRenk.mercan,
    VurguRenk.pembe,
  ];

  @override
  void dispose() {
    _ad.dispose();
    _odak.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final ad = _ad.text.trim();
    if (ad.isEmpty || _yaziliyor) return;
    _yaziliyor = true;
    final k = Kabuk.of(context), depo = context.depoOku;
    final g = widget.gorev;
    try {
      if (g == null) {
        await depo.gorevEkle(
          ad: ad,
          gun: _gun,
          saat: _saat,
          renk: _renk,
          etkinlik: widget.etkinlik,
        );
      } else {
        await depo.gorevDuzenle(
          g.id,
          ad: ad,
          gun: _gun,
          saat: _saat,
          renk: _renk,
        );
      }
    } on Object catch (e) {
      _yaziliyor = false;
      if (!kayitHatasi(e)) rethrow;
      if (k.mounted) bildir(k.context, kayitHatasiYazisi);
      return;
    }
    k.pencereKapat();
    if (_saat != null && k.mounted) await bildirimIzniSor(k.context);
  }

  Future<void> _sil() async {
    final k = Kabuk.of(context), depo = context.depoOku, g = widget.gorev!;
    _odak.unfocus();
    if (!await gorevOnayi(context, g.ad, etkinlik: widget.etkinlik)) return;
    k.pencereKapat();
    await depo.gorevSil(g.id);
    if (!k.mounted) return;
    bildir(
      k.context,
      widget.etkinlik ? 'Etkinlik silindi'.tr : 'Görev silindi'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => depo.gorevKoy(g),
    );
  }

  Future<void> _gunSor() async {
    _odak.unfocus();
    final g = await gunSec(context, _gun);
    if (g != null && mounted) setState(() => _gun = g);
  }

  Future<void> _saatSor() async {
    _odak.unfocus();
    final s = await saatSec(context, _saat, _gun);
    if (s != null && mounted) setState(() => _saat = s.dakika);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, bugun = gunBasi(DateTime.now());
    final fark = gunFarki(bugun, _gun);
    final kutu = r.koyu ? const Color(0x59000000) : const Color(0x12000000);
    final yeni = widget.gorev == null;
    Widget cip(String ad, int f) => Cip(
      ad,
      secili: fark == f,
      zemin: kutu,
      onTap: () => setState(
        () => _gun = DateTime(bugun.year, bugun.month, bugun.day + f),
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: PencereBasligi(
              yeni
                  ? (widget.etkinlik ? 'Yeni etkinlik'.tr : 'Yeni görev'.tr)
                  : widget.etkinlik
                  ? 'Etkinliği düzenle'.tr
                  : 'Görevi düzenle'.tr,
              sag: yeni
                  ? null
                  : Dokun(
                      etiket: 'Sil'.tr,
                      onTap: _sil,
                      child: SizedBox(
                        width: 44,
                        height: 40,
                        child: Center(child: Simge(S.cop, renk: r.sil)),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          YaziKutusu(
            denetleyici: _ad,
            odakDugumu: _odak,
            odak: yeni,
            ipucu: widget.etkinlik ? 'Ne var?'.tr : 'Ne yapacaksın?'.tr,
            enFazla: 200,
            degisince: (_) => setState(() {}),
            bitince: (_) => _kaydet(),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                cip('Bugün'.tr, 0),
                const SizedBox(width: 8),
                cip('Yarın'.tr, 1),
                const SizedBox(width: 8),
                cip('Haftaya'.tr, 7),
                const SizedBox(width: 8),
                Cip(
                  const {0, 1, 7}.contains(fark)
                      ? 'Tarih'.tr
                      : gunAyYazisi(_gun, yil: _gun.year != bugun.year),
                  secili: !const {0, 1, 7}.contains(fark),
                  zemin: kutu,
                  onTap: _gunSor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Dokun(
            etiket: _saat == null
                ? 'Saat, yok'.tr
                : 'Saat, {0}'.trp([saatYazisi(_saat!)]),
            kucul: .98,
            onTap: _saatSor,
            child: Container(
              height: 54,
              padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 14, 0),
              decoration: BoxDecoration(
                color: kutu,
                borderRadius: BorderRadius.circular(27),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Saat'.tr,
                      style: TextStyle(fontSize: 14.5, color: r.yazi),
                    ),
                  ),
                  Text(
                    _saat == null ? '--:--' : saatYazisi(_saat!),
                    style: TextStyle(fontSize: 16, color: r.yazi),
                  ),
                  const SizedBox(width: 12),
                  Simge(
                    const SimgeVeri(
                      'M12 4.500a7.500 7.500 0 110 15 7.500 7.500 0 010-15zM12 8v4.300l2.800 1.700',
                    ),
                    boyut: 21,
                    renk: r.yazi,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          KayanSira(
            children: [
              for (final c in _renkler)
                Dokun(
                  etiket: 'Renk: {0}'.trp([c.okunus]),
                  secili: _renk == c,
                  onTap: () => setState(() => _renk = c),
                  child: Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 2,
                        color: _renk == c
                            ? r.vurgu
                            : r.vurgu.withValues(alpha: 0),
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.acikTon,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnaDugme(
            yeni ? 'Ekle'.tr : 'Kaydet'.tr,
            onTap: _ad.text.trim().isEmpty ? null : _kaydet,
          ),
        ],
      ),
    );
  }
}
