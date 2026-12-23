import 'package:flutter/material.dart';

import '../gorevler/gorev_penceresi.dart';
import '../kitaplik/klasor_sec.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'kabuk.dart';

/// + düğmesinin açtığı "Ekle" menüsü. Her ana sekmede aynıdır.
class EkleMenusu extends StatefulWidget {
  const EkleMenusu({super.key});

  @override
  State<EkleMenusu> createState() => _EkleMenusuState();
}

class _EkleMenusuState extends State<EkleMenusu> {
  SayfaTuru? _tur;
  bool _ekleniyor = false;

  void _yakinda(String ne) {
    final k = Kabuk.of(context);
    k.pencereKapat();
    yakinda(k.context, ne);
  }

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
    _ekleniyor = true;
    final k = Kabuk.of(context);
    final tur = _tur!;
    k.pencereKapat();
    final s = await k.context.depoOku.sayfaEkle(tur, klasorId: yer.id);
    if (k.mounted) await sayfaAc(k.context, s.id, yeni: true);
  }

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
    alignment: Alignment.bottomCenter,
    child: _tur == null ? _menu(context) : _yerSec(context),
  );

  Widget _yerSec(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Dokun(
              etiket: 'Geri',
              onTap: () => setState(() => _tur = null),
              child: const SizedBox(
                width: 40,
                height: 44,
                child: Center(child: Simge(S.geri)),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: PencereBasligi(
                'Nereye eklensin?',
                alt:
                    'Yeni ${_tur!.ad == 'PDF' ? 'PDF' : _tur!.ad.toLowerCase()}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Flexible(child: KlasorSecici(onSec: _ekle)),
      ],
    ),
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
            child: PencereBasligi('Ekle', alt: context.depo.alan.ad),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buyuk(r, S.notKagidi, 'Not', VurguRenk.sari, () {
                setState(() => _tur = SayfaTuru.not);
              }),
              const SizedBox(width: 8),
              _buyuk(r, S.cizim, 'Çizim', VurguRenk.mavi, () {
                setState(() => _tur = SayfaTuru.cizim);
              }),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buyuk(r, S.gorevler, 'Görev', VurguRenk.yesil, () {
                _is(etkinlik: false);
              }),
              const SizedBox(width: 8),
              _buyuk(r, S.takvim, 'Etkinlik', VurguRenk.mercan, () {
                _is(etkinlik: true);
              }),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kucuk(r, S.tara, 'Tara', VurguRenk.turkuaz, () {
                _yakinda('Belge tarama');
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.ses, 'Ses', VurguRenk.mercan, () {
                _yakinda('Ses');
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.resim, 'Resim', VurguRenk.yesil, () {
                _yakinda('Resim');
              }),
              const SizedBox(width: 8),
              _kucuk(r, S.pdf, 'PDF', VurguRenk.pembe, () {
                _yakinda('PDF');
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
