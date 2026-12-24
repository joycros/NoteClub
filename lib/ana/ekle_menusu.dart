import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../gorevler/gorev_penceresi.dart';
import '../kitaplik/klasor_sec.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../pdf/pdf_ekle.dart';
import '../resim/resim_sayfasi.dart';
import '../ses/ses_ekle.dart';
import '../tara/tarama.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kabuk.dart';

/// + düğmesinin açtığı "Ekle" menüsü. Her ana sekmede aynıdır.
class EkleMenusu extends StatefulWidget {
  const EkleMenusu({super.key});

  @override
  State<EkleMenusu> createState() => _EkleMenusuState();
}

/// Klasör sorulduktan sonra ne ekleneceği.
enum _Ne {
  not('Yeni not', SayfaTuru.not),
  cizim('Yeni çizim', SayfaTuru.cizim),
  tarama('Yeni tarama'),
  ses('Yeni ses'),
  resim('Yeni resim'),
  pdf('Yeni PDF');

  const _Ne(this.yeni, [this.tur]);
  final String yeni;
  final SayfaTuru? tur;
}

class _EkleMenusuState extends State<EkleMenusu> {
  _Ne? _ne;

  /// "Nereye eklensin?" penceresinde açık olan yer.
  KlasorYeri _yer = (alan: null, klasor: null);

  /// Ses için seçilen klasör; doluysa ses penceresi görünür.
  KlasorYeri? _sesYeri;
  bool _ekleniyor = false;

  late final KabukState _kabuk = Kabuk.of(context);

  @override
  void initState() {
    super.initState();
    _kabuk.pencereGerisi = _geri;
  }

  @override
  void dispose() {
    if (_kabuk.pencereGerisi == _geri) _kabuk.pencereGerisi = null;
    super.dispose();
  }

  /// Telefonun geri tuşu bir adım geri gider; "Ekle" menüsünde kapatır.
  bool _geri() {
    if (_ne == null) return false;
    setState(() {
      if (_sesYeri != null) {
        _sesYeri = null;
      } else if (context.depoOku.ustYer(_yer) case final ust?) {
        _yer = ust;
      } else {
        _ne = null;
      }
    });
    return true;
  }

  /// Kitaplık'ta hangi klasör açıksa seçim orada başlar.
  void _sec(_Ne n) => setState(() {
    _ne = n;
    _yer = (
      alan: context.depoOku.alan.id,
      klasor: _kabuk.sekme == Sekme.kitaplik ? _kabuk.gecerliKlasor : null,
    );
  });

  void _is({required bool etkinlik}) {
    final k = Kabuk.of(context);
    k.pencereAc(
      GorevPenceresi(
        etkinlik: etkinlik,
        gun: k.sekme == Sekme.takvim ? k.takvimGunu.value : null,
      ),
    );
  }

  /// Her yeni sayfada hangi klasöre gideceği sorulur.
  Future<void> _ekle(KlasorYeri yer) async {
    if (_ekleniyor) return;
    final ne = _ne!;
    if (ne == _Ne.ses) return setState(() => _sesYeri = yer);
    _ekleniyor = true;
    final k = Kabuk.of(context);
    k.pencereKapat();
    switch (ne) {
      case _Ne.tarama:
        await taramaSayfasiAc(k.context, klasorId: yer.klasor);
      case _Ne.resim:
        await resimSayfasiAc(k.context, klasorId: yer.klasor);
      case _Ne.pdf:
        await pdfEkle(k.context, klasorId: yer.klasor);
      case _:
        final s = await k.context.depoOku.sayfaEkle(
          ne.tur!,
          klasorId: yer.klasor,
        );
        if (k.mounted) await sayfaAc(k.context, s.id, yeni: true);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
    alignment: Alignment.bottomCenter,
    child: _ne == null
        ? _menu(context)
        : _sesYeri == null
        ? _yerSec(context)
        : _ses(context, _sesYeri!),
  );

  Widget _ses(BuildContext context, KlasorYeri yer) {
    final k = Kabuk.of(context);
    return SesEkle(
      yer: context.depo.yolYazisi(context.depo.alan.id, yer.klasor),
      geri: () => setState(() => _sesYeri = null),
      kaydet: () async {
        if (!await kayitHazir(context)) return;
        k.pencereKapat();
        if (k.mounted) await kayitSayfasiAc(k.context, klasorId: yer.klasor);
      },
      secildi: (s) async {
        k.pencereKapat();
        await sesSayfasiAc(k.context, s, klasorId: yer.klasor);
      },
    );
  }

  Widget _yerSec(BuildContext context) => KlasorSecici(
    baslik: 'Nereye eklensin?'.tr,
    alt: _ne!.yeni.tr,
    eylem: 'Buraya ekle'.tr,
    yer: _yer,
    onYer: (y) => setState(() => _yer = y),
    onSec: _ekle,
    onGeri: () => setState(() => _ne = null),
  );

  Widget _menu(BuildContext context) {
    final r = context.renk;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(15, 20, 15, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: PencereBasligi('Ekle'.tr, alt: context.depo.alan.ad),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buyuk(r, S.notKagidi, 'Not'.tr, VurguRenk.sari, () {
                _sec(_Ne.not);
              }),
              const SizedBox(width: 8),
              _buyuk(r, S.cizim, 'Çizim'.tr, VurguRenk.mavi, () {
                _sec(_Ne.cizim);
              }),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buyuk(r, S.gorevler, 'Görev'.tr, VurguRenk.yesil, () {
                _is(etkinlik: false);
              }),
              const SizedBox(width: 8),
              _buyuk(r, S.takvim, 'Etkinlik'.tr, VurguRenk.mercan, () {
                _is(etkinlik: true);
              }),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kucuk(r, S.tara, 'Tara'.tr, VurguRenk.turkuaz, () {
                _sec(_Ne.tarama);
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.ses, 'Ses'.tr, VurguRenk.mercan, () {
                _sec(_Ne.ses);
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.resim, 'Resim'.tr, VurguRenk.yesil, () {
                _sec(_Ne.resim);
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.pdf, 'PDF', VurguRenk.pembe, () {
                _sec(_Ne.pdf);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Color _kutu(Renkler r) =>
      r.koyu ? const Color(0x59000000) : const Color(0x12000000);

  Widget _buyuk(
    Renkler r,
    SimgeVeri s,
    String ad,
    VurguRenk v,
    VoidCallback f,
  ) => Expanded(
    child: Dokun(
      etiket: ad,
      onTap: f,
      child: Container(
        constraints: const BoxConstraints(minHeight: 73),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: _kutu(r),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: v.acikTon,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Simge(s, boyut: 22, renk: const Color(0xFF161616)),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                ad,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: r.yazi,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _kucuk(
    Renkler r,
    SimgeVeri s,
    String ad,
    VurguRenk v,
    VoidCallback f,
  ) => Expanded(
    child: Dokun(
      etiket: ad,
      onTap: f,
      child: Column(
        children: [
          Container(
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _kutu(r),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Simge(s, renk: r.ton(v)),
          ),
          const SizedBox(height: 7),
          Text(
            ad,
            maxLines: 1,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: r.yazi,
            ),
          ),
        ],
      ),
    ),
  );
}
