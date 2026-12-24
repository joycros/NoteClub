import 'package:flutter/material.dart';

import '../dil/dil.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/secilen_simgeler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';
import 'alan_rozeti.dart';

/// Yeni alan ekleme ya da var olanın adını, simgesini, rengini değiştirme
/// ve silme penceresi.
Future<void> alanPenceresi(BuildContext context, {Alan? alan}) =>
    altPencere<void>(context, icerik: (_) => _AlanPenceresi(alan, context));

class _AlanPenceresi extends StatefulWidget {
  const _AlanPenceresi(this.alan, this.kok);
  final Alan? alan;
  final BuildContext kok;

  @override
  State<_AlanPenceresi> createState() => _AlanPenceresiState();
}

class _AlanPenceresiState extends State<_AlanPenceresi> {
  late final _ad = TextEditingController(text: widget.alan?.ad ?? '');
  late String? _simge = widget.alan?.simge;
  late VurguRenk? _renk = widget.alan?.renk == null
      ? null
      : VurguRenk.bul(widget.alan!.renk);

  @override
  void dispose() {
    _ad.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    final ad = _ad.text.trim();
    if (ad.isEmpty) return;
    final depo = context.depoOku;
    Navigator.pop(context);
    final a = widget.alan;
    if (a == null) {
      await depo.alanEkle(ad, simge: _simge, renk: _renk?.ad);
    } else {
      await depo.alanDuzenle(a.id, ad: ad, simge: _simge, renk: _renk?.ad);
    }
  }

  Future<void> _sil() async {
    final depo = context.depoOku;
    final kok = widget.kok;
    final a = widget.alan!;
    Navigator.pop(context);
    if (!kok.mounted) return;
    if (depo.alanlar.length < 2) {
      bildir(kok, 'Son çalışma alanı silinemez'.tr);
      return;
    }
    final n = depo.alanSayfaSayisi(a.id);
    final evet = await onayla(
      kok,
      baslik: '“{0}” silinsin mi?'.trp([a.ad]),
      metin:
          '{0} Çalışma alanı bütün olarak “Silinen çalışma alanları” '
                  'bölümüne gider, oradan geri getirebilirsin.'
              .trp([
                n == 0
                    ? 'İçinde sayfa yok.'.tr
                    : 'İçinde {0} sayfa var.'.trp([n]),
              ]),
      evet: 'Sil'.tr,
    );
    if (!evet || !kok.mounted) return;
    if (depo.alandaKilitli(a.id) &&
        !await sifreSor(kok, alt: 'İçinde kilitli sayfa var'.tr)) {
      return;
    }
    if (!await depo.alanSil(a.id) || !kok.mounted) return;
    bildir(
      kok,
      '“{0}” silindi'.trp([a.ad]),
      eylem: 'Geri al'.tr,
      onEylem: () async {
        await depo.alanGeriGetir(a.id);
        await depo.alanSec(a.id);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final yeni = widget.alan == null;
    final yaziKati = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(
      builder: (context, k) {
        // Küçük ekranda büyük yazıyla hepsi sığmaz; o zaman pencere kayar.
        final kayar = k.maxHeight < 250 * yaziKati + 110;
        final icerik = _icerik(r, yeni, kayar);
        return kayar ? SingleChildScrollView(child: icerik) : icerik;
      },
    );
  }

  Widget _icerik(Renkler r, bool yeni, bool kayar) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PencereBasligi(
            yeni ? 'Yeni çalışma alanı'.tr : 'Çalışma alanını düzenle'.tr,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              AlanRozeti(
                ad: _ad.text,
                simge: _simge,
                renk: _renk?.ad,
                boyut: 52,
                kose: 16,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: YaziKutusu(
                  denetleyici: _ad,
                  ipucu: 'Adı'.tr,
                  odak: yeni,
                  enFazla: 40,
                  degisince: (_) => setState(() {}),
                  bitince: (_) => _kaydet(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Flexible(
            // Kayan pencerede yüksekliği kendisi belirler.
            fit: FlexFit.loose,
            flex: kayar ? 0 : 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 238),
              child: SimgeSecici(
                simge: _simge,
                renk: _renk,
                onSimge: (s) => setState(() => _simge = s),
                onRenk: (v) => setState(() => _renk = v),
                ilk: Text(
                  AlanRozeti.harf(_ad.text),
                  style: TextStyle(
                    fontFamily: baslikYazi,
                    fontWeight: FontWeight.w700,
                    fontSize: 21,
                    height: 1.25,
                    color: _renk == null ? r.yazi : r.ton(_renk!),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AnaDugme(
            yeni ? 'Ekle'.tr : 'Kaydet'.tr,
            onTap: _ad.text.trim().isEmpty ? null : _kaydet,
          ),
          if (!yeni)
            Dokun(
              etiket: 'Çalışma alanını sil'.tr,
              onTap: _sil,
              child: Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Simge(S.cop, boyut: 20, renk: r.sil),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Çalışma alanını sil'.tr,
                        style: TextStyle(
                          fontSize: 15.500,
                          fontWeight: FontWeight.w500,
                          color: r.sil,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
