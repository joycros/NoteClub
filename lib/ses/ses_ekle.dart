import 'dart:async';

import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/bicim.dart';
import '../ortak/cihaz.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kayit_denetimi.dart';
import 'ses_calar.dart';
import 'ses_icerigi.dart';
import 'ses_motoru.dart';
import 'ses_parcalari.dart';

const sesTurleri = ['audio/*', 'application/ogg'];

/// Uygulamaya alınmış ses.
typedef AlinanSes = ({String dosya, String ad, Duration sure});

/// Gelen dosyayı uygulamanın içine alır. Ses değilse ya da bozuksa hata verir.
Future<AlinanSes> sesiAl(Depo depo, GelenDosya g) async {
  final m = SesMotoru.ornek;
  final ad = await depo.dosyalar.tasi(g.dosya);
  try {
    final sure = await m.ac(depo.dosyalar.dosya(ad).path);
    await m.kapat();
    return (dosya: ad, ad: g.ad, sure: sure);
  } on Object {
    await depo.dosyalar.sil(ad);
    rethrow;
  }
}

/// "Ses ekle" penceresi: yeni kayıt, telefondaki sesler ya da başka dosya.
class SesEkle extends StatefulWidget {
  const SesEkle({
    super.key,
    required this.yer,
    required this.kaydet,
    required this.secildi,
    this.geri,
  });

  /// Başlığın altında yazan yer.
  final String yer;
  final VoidCallback kaydet;
  final Future<void> Function(AlinanSes) secildi;
  final VoidCallback? geri;

  @override
  State<SesEkle> createState() => _SesEkleState();
}

class _SesEkleState extends State<SesEkle> {
  List<TelefonSesi>? _sesler;
  bool _izinli = false;
  bool _mesgul = false;
  SesCalar? _calar;
  String? _dinlenen;

  @override
  void initState() {
    super.initState();
    unawaited(_bak());
  }

  @override
  void dispose() {
    _calar?.dispose();
    super.dispose();
  }

  Future<void> _bak() async {
    try {
      if (!await Cihaz.ornek.izinVar(Izin.sesler)) return;
      final l = await Cihaz.ornek.telefondakiSesler();
      if (!mounted) return;
      setState(() {
        _izinli = true;
        _sesler = l;
      });
    } on Object catch (e) {
      debugPrint('Telefondaki sesler okunamadı: $e');
    }
  }

  Future<void> _izin() async {
    if (await izinAl(
      context,
      Izin.sesler,
      'Ses dosyaları izni olmadan telefondaki sesler listelenemez'.tr,
    )) {
      await _bak();
    }
  }

  Future<void> _ekle(Future<GelenDosya?> Function() al) async {
    if (_mesgul) return;
    setState(() => _mesgul = true);
    final depo = context.depoOku;
    await _calar?.dur();
    try {
      final g = await al();
      if (g == null || !mounted) return;
      final s = await sesiAl(depo, g);
      if (mounted) await widget.secildi(s);
    } on Object catch (e) {
      debugPrint('Ses alınamadı: $e');
      if (mounted) {
        bildir(
          context,
          kayitHatasi(e) ? kayitHatasiYazisi : 'Bu ses dosyası açılamadı'.tr,
        );
      }
    } finally {
      if (mounted) setState(() => _mesgul = false);
    }
  }

  Future<void> _dinle(TelefonSesi s) async {
    if (_dinlenen == s.adres) return _calar!.calDur();
    _calar?.dispose();
    _dinlenen = s.adres;
    final c = _calar = SesCalar(s.adres, sure: s.sure)
      ..addListener(() => mounted ? setState(() {}) : null);
    await c.cal();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, l = _sesler;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (widget.geri != null) ...[
                Dokun(
                  etiket: 'Geri'.tr,
                  onTap: widget.geri,
                  child: const SizedBox(
                    width: 40,
                    height: 44,
                    child: Center(child: Simge(S.geri)),
                  ),
                ),
                const SizedBox(width: 6),
              ] else
                const SizedBox(width: 5),
              Expanded(child: PencereBasligi('Ses ekle'.tr, alt: widget.yer)),
            ],
          ),
          const SizedBox(height: 12),
          Dokun(
            etiket: 'Kayda başla'.tr,
            onTap: _mesgul ? null : widget.kaydet,
            child: Container(
              height: 62,
              decoration: BoxDecoration(
                color: VurguRenk.mercan.acikTon,
                borderRadius: BorderRadius.circular(31),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Simge(S.ses, renk: Color(0xFF161616), boyut: 23),
                  SizedBox(width: 10),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Kayda başla'.tr,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF161616),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!_izinli) ...[
            const SizedBox(height: 14),
            AnaDugme(
              'Telefondaki sesleri göster'.tr,
              ikincil: true,
              onTap: _izin,
            ),
          ] else if (l != null && l.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
              child: Text(
                'Telefondaki sesler'.tr,
                style: TextStyle(fontSize: 14.5, color: r.ikincil),
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: l.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 7),
                  itemBuilder: (_, i) => _satir(r, l[i]),
                ),
              ),
            ),
          ] else if (l != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 16, 6, 4),
              child: Text(
                'Telefonda ses dosyası bulunamadı'.tr,
                style: TextStyle(fontSize: 14.5, color: r.ikincil),
              ),
            ),
          const SizedBox(height: 8),
          AnaDugme(
            'Başka dosya seç'.tr,
            ikincil: true,
            onTap: _mesgul
                ? null
                : () => _ekle(
                    () async =>
                        (await Cihaz.ornek.dosyaSec(sesTurleri)).firstOrNull,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _satir(Renkler r, TelefonSesi s) {
    final caliyor = _dinlenen == s.adres && (_calar?.caliyor ?? false);
    final m = r.ton(VurguRenk.mercan);
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      decoration: BoxDecoration(
        color: r.koyu ? const Color(0x59000000) : const Color(0x12000000),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Dokun(
            etiket: '${s.ad}, ${caliyor ? 'durdur'.tr : 'dinle'.tr}',
            onTap: () => _dinle(s),
            child: Container(
              width: 46,
              height: 46,
              margin: const EdgeInsets.all(8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: m.withValues(alpha: r.koyu ? .28 : .16),
              ),
              child: Simge(
                caliyor ? durSimgesi : calSimgesi,
                boyut: 22,
                kalinlik: 2.1,
                renk: m,
              ),
            ),
          ),
          Expanded(
            child: Dokun(
              etiket: '{0}, {1}, ekle'.trp([s.ad, sureYazisi(s.sure)]),
              kucul: .98,
              onTap: _mesgul ? null : () => _ekle(() => Cihaz.ornek.sesAl(s)),
              child: SizedBox(
                height: 62,
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: r.yazi,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      sureYazisi(s.sure),
                      style: TextStyle(fontSize: 14, color: r.ikincil),
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kayıt başlatılabilir mi: başka kayıt sürüyorsa ya da izin yoksa söyler.
Future<bool> kayitHazir(BuildContext context) async {
  if (KayitDenetimi.ornek.suruyor) {
    bildir(context, 'Bir ses kaydı zaten sürüyor'.tr);
    return false;
  }
  return izinAl(
    context,
    Izin.mikrofon,
    'Mikrofon izni olmadan ses kaydedilemez'.tr,
  );
}

/// Yeni ses sayfası açar ve hemen kayda başlar.
Future<void> kayitSayfasiAc(BuildContext context, {String? klasorId}) async {
  final depo = context.depoOku;
  if (!await kayitHazir(context) || !context.mounted) return;
  final ham = KayitDenetimi.hamAd(), ad = kayitAdi(DateTime.now());
  final s = await depo.sesSayfasiEkle(
    SesIcerigi(ham: ham),
    baslik: ad,
    klasorId: klasorId,
  );
  try {
    await KayitDenetimi.ornek.basla(
      depo,
      ham: ham,
      ad: ad,
      sayfaId: s.id,
      bitince: KayitDenetimi.sayfayaYaz(depo, s.id),
    );
  } on Object catch (e) {
    debugPrint('Kayıt başlamadı: $e');
    await depo.sayfaYokEt(s.id);
    if (context.mounted) {
      bildir(
        context,
        'Kayıt başlatılamadı. Mikrofonu başka bir uygulama kullanıyor '
                'olabilir.'
            .tr,
      );
    }
    return;
  }
  if (context.mounted) await sayfaAc(context, s.id, yeni: true);
}

/// Telefondan alınan sesle yeni sayfa açar.
Future<void> sesSayfasiAc(
  BuildContext context,
  AlinanSes a, {
  String? klasorId,
}) async {
  final s = await context.depoOku.sesSayfasiEkle(
    SesIcerigi(dosya: a.dosya, sure: a.sure),
    baslik: a.ad,
    klasorId: klasorId,
  );
  if (context.mounted) await sayfaAc(context, s.id, yeni: true);
}
