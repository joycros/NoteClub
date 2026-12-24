import 'package:flutter/material.dart';

import '../ayarlar/ayar_parcalari.dart';
import '../kilit/kilit_ekrani.dart';
import '../ortak/bicim.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import 'kitaplik_islemleri.dart';
import 'kitaplik_parcalari.dart';
import 'klasor_simgesi.dart';

/// Açık çalışma alanının çöp kutusu. Başka alanların silinenleri görünmez.
class CopSayfasi extends StatelessWidget {
  const CopSayfasi({super.key});

  String _gun(CopOgesi o) => gunYazisi(
    o.silinme,
  ).replaceFirst('Bugün', 'bugün').replaceFirst('Dün', 'dün');

  Future<void> _ogeyeDokun(BuildContext context, CopOgesi o) async {
    final depo = context.depoOku;
    final is_ = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.geriAl,
              ad: 'Geri getir',
              onTap: () => Navigator.pop(context, 'getir'),
            ),
            MenuSatiri(
              simge: S.cop,
              ad: 'Kalıcı sil',
              sil: true,
              onTap: () => Navigator.pop(context, 'sil'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (is_ == 'getir') await _getir(context, o);
    if (is_ == 'sil' && context.mounted) {
      final evet = await onayla(
        context,
        baslik: 'Kalıcı olarak silinsin mi?',
        metin:
            '${secimYazisi(depo, o.secim)} silinecek. Bu işlem geri alınamaz.',
        evet: 'Kalıcı sil',
      );
      if (!evet || !context.mounted) return;
      if (await kilitGec(context, o.secim, alt: '“${o.ad}” kilitli')) {
        await depo.yokEt(o.secim);
      }
    }
  }

  Future<void> _getir(BuildContext context, CopOgesi o) async {
    final depo = context.depoOku;
    final mesaj = ScaffoldMessenger.of(context);
    await depo.geriGetir(o.secim);
    final yer = o.sayfa != null
        ? depo.sayfa(o.sayfa!.id)?.klasorId
        : depo.klasorBul(o.klasor!.id)?.ustId;
    bildirimGoster(
      mesaj,
      'Geri getirildi: ${depo.yolYazisi(depo.alan.id, yer)}',
    );
  }

  Future<void> _bosalt(BuildContext context, int adet) async {
    final depo = context.depoOku;
    final evet = await onayla(
      context,
      baslik: 'Çöp kutusu boşaltılsın mı?',
      metin: '$adet öğe kalıcı olarak silinecek. Bu işlem geri alınamaz.',
      evet: 'Boşalt',
    );
    if (!evet || !context.mounted) return;
    final hepsi = Secim(
      sayfalar: {for (final o in depo.cop) ?o.sayfa?.id},
      klasorler: {for (final o in depo.cop) ?o.klasor?.id},
    );
    if (await kilitGec(context, hepsi, alt: 'Çöpte kilitli sayfa var')) {
      await depo.copuBosalt();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final l = depo.cop;
    return AltSayfa(
      baslik: 'Çöp kutusu',
      sag: l.isEmpty
          ? null
          : Dokun(
              etiket: 'Çöp kutusunu boşalt',
              onTap: () => _bosalt(context, l.length),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(color: r.camKenar),
                ),
                child: Text(
                  'Boşalt',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: r.sil,
                  ),
                ),
              ),
            ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(
            'Yalnız “${depo.alan.ad}” alanından silinenler burada durur.',
            style: TextStyle(fontSize: 14, height: 1.4, color: r.ikincil),
          ),
        ),
        if (l.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 110),
            child: BosYazi(simge: S.cop, baslik: 'Çöp kutusu boş'),
          ),
        for (final o in l)
          Row(
            children: [
              Expanded(
                child: Dokun(
                  kucul: .985,
                  etiket: '${o.ad}, ${_gun(o)} silindi',
                  onTap: () => _ogeyeDokun(context, o),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 64),
                    child: Row(
                      children: [
                        const SizedBox(width: 6),
                        if (o.sayfa != null)
                          SayfaIsareti(o.sayfa!)
                        else
                          SizedBox(
                            width: 46,
                            child: Center(
                              child: KlasorSimgesi(
                                o.klasor!.renk,
                                genislik: 34,
                              ),
                            ),
                          ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.ad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.25,
                                  fontWeight: FontWeight.w600,
                                  color: r.yazi,
                                ),
                              ),
                              Text(
                                '${o.klasor != null ? 'Klasör' : o.sayfa!.tur.ad}, '
                                '${_gun(o)} silindi',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.4,
                                  color: r.ikincil,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              YuvarlakDugme(
                simge: S.geriAl,
                etiket: '${o.ad} geri getir',
                boyut: 42,
                simgeBoyut: 20,
                onTap: () => _getir(context, o),
              ),
            ],
          ),
      ],
    );
  }
}
