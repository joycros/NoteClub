import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../dil/dil.dart';
import '../kitaplik/sayfa_ac.dart';
import '../kitaplik/sayfa_isleri.dart';
import '../ortak/bicim.dart';
import '../ortak/hata.dart';
import '../ortak/parcalar.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';
import '../veri/depo.dart';
import 'galeri_goster.dart';
import 'resim_icerigi.dart';

/// Resim sayfası: ilk resim geniş, sonrakiler ikişer ikişer.
class ResimSayfasi extends StatefulWidget {
  const ResimSayfasi({super.key, required this.id});
  final String id;

  static Route<void> yol(String id) =>
      MaterialPageRoute(builder: (_) => ResimSayfasi(id: id));

  @override
  State<ResimSayfasi> createState() => _ResimSayfasiState();
}

class _ResimSayfasiState extends State<ResimSayfasi> {
  late final Depo _depo = context.depoOku;
  ResimIcerigi? _i;
  bool _ekliyor = false;
  Future<void> _sira = Future.value();

  @override
  void initState() {
    super.initState();
    _depo.resimOku(widget.id).then((i) {
      if (mounted) setState(() => _i = i);
    });
  }

  Future<void> _yaz(ResimIcerigi y) {
    setState(() => _i = y);
    return _sira = _sira.then((_) async {
      try {
        await _depo.resimYaz(widget.id, y);
      } on Object catch (e) {
        if (!kayitHatasi(e)) rethrow;
        if (mounted) bildir(context, kayitHatasiYazisi);
      }
    });
  }

  Future<void> _ekle() async {
    final nereden = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.resim,
              ad: 'Galeriden seç'.tr,
              onTap: () => Navigator.pop(context, 'galeri'),
            ),
            MenuSatiri(
              simge: kameraSimgesi,
              ad: 'Fotoğraf çek'.tr,
              onTap: () => Navigator.pop(context, 'kamera'),
            ),
          ],
        ),
      ),
    );
    if (nereden == null || !mounted || _ekliyor) return;
    setState(() => _ekliyor = true);
    try {
      final s = await resimSec(_depo, kamera: nereden == 'kamera');
      if (!mounted) return;
      if (s.resimler.isNotEmpty) await _yaz(_i!.ekle(s.resimler));
      if (s.bozuk > 0 && mounted) bildir(context, _bozukYazisi(s.bozuk));
    } on Object catch (e) {
      if (mounted) bildir(context, resimHatasi(e));
    } finally {
      if (mounted) setState(() => _ekliyor = false);
    }
  }

  Future<void> _aciklama(GaleriResmi x) async {
    final y = await altPencere<String>(
      context,
      icerik: (_) => AciklamaPenceresi(x.aciklama),
    );
    if (y != null && mounted) await _yaz(_i!.aciklamaYaz(x.id, y));
  }

  Future<void> _sil(GaleriResmi x) async {
    final evet = await onayla(
      context,
      baslik: 'Resim silinsin mi?'.tr,
      metin:
          'Resim çöpe gitmez. Yalnız silindikten hemen sonra “Geri al” '
                  'ile dönebilir.'
              .tr,
      evet: 'Sil'.tr,
    );
    if (!evet || !mounted) return;
    final sira = _i!.resimler.indexWhere((r) => r.id == x.id);
    await _yaz(_i!.sil(x.id));
    if (!mounted) return;
    bildir(
      context,
      'Resim silindi'.tr,
      eylem: 'Geri al'.tr,
      onEylem: () => _yaz(_i!.ekle([x], sira: sira)),
    );
  }

  Future<void> _resimMenusu(GaleriResmi x) async {
    final ilk = _i!.resimler.first.id == x.id;
    final is_ = await altPencere<String>(
      context,
      icerik: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuSatiri(
              simge: S.kalem,
              ad: x.aciklama.isEmpty
                  ? 'Açıklama yaz'.tr
                  : 'Açıklamayı değiştir'.tr,
              onTap: () => Navigator.pop(context, 'aciklama'),
            ),
            if (!ilk)
              MenuSatiri(
                simge: S.yukariOk,
                ad: 'Başa al'.tr,
                onTap: () => Navigator.pop(context, 'basa'),
              ),
            MenuSatiri(
              simge: S.paylas,
              ad: 'Paylaş'.tr,
              onTap: () => Navigator.pop(context, 'paylas'),
            ),
            MenuSatiri(
              simge: S.cop,
              ad: 'Sil'.tr,
              sil: true,
              onTap: () => Navigator.pop(context, 'sil'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (is_) {
      case 'aciklama':
        await _aciklama(x);
      case 'basa':
        await _yaz(_i!.tasi(x.id, 0));
      case 'paylas':
        await _paylas([x]);
      case 'sil':
        await _sil(x);
    }
  }

  Future<void> _paylas(List<GaleriResmi> l) async {
    final dosyalar = [
      for (final x in l)
        if (_depo.dosyalar.dosya(x.dosya) case final f when f.existsSync())
          XFile(f.path),
    ];
    if (dosyalar.isEmpty) return bildir(context, 'Paylaşılacak resim yok'.tr);
    try {
      await SharePlus.instance.share(ShareParams(files: dosyalar));
    } on Object catch (e) {
      debugPrint('Paylaşılamadı: $e');
      if (mounted) bildir(context, 'Paylaşılamadı'.tr);
    }
  }

  Future<void> _goster(int i) async {
    await Navigator.of(context).push(
      GaleriGoster.yol([for (final x in _i!.resimler) x], _depo.dosyalar, i),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk, i = _i;
    final alt = MediaQuery.paddingOf(context).bottom;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(r),
      child: Scaffold(
        body: Stack(
          children: [
            UstPerde(
              child: ListView(
                padding: EdgeInsets.only(bottom: alt + 110),
                children: [
                  SayfaUstu(
                    id: widget.id,
                    geri: () => Navigator.pop(context),
                    menu: () => sayfaMenusuAc(
                      context,
                      widget.id,
                      paylas: () => _paylas(_i?.resimler ?? const []),
                    ),
                  ),
                  if (i != null && i.resimler.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 90),
                      child: _Bos(),
                    ),
                  if (i != null && i.resimler.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _izgara(r, i.resimler),
                    ),
                ],
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: AltGecis(yukseklik: alt + 90),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: alt + 20,
              child: Center(child: _ekleDugmesi(r)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _izgara(Renkler r, List<GaleriResmi> l) => LayoutBuilder(
    builder: (context, k) {
      const ara = 8.0;
      final sutun = math.max(2, (k.maxWidth / 230).floor());
      final en = (k.maxWidth - ara * (sutun - 1)) / sutun;
      return Wrap(
        spacing: ara,
        runSpacing: ara,
        children: [
          for (final (i, x) in l.indexed)
            _kare(
              r,
              x,
              i,
              i == 0 ? math.min(k.maxWidth, 700) : en,
              i == 0 ? math.min(k.maxWidth, 700) * .68 : en * .945,
            ),
        ],
      );
    },
  );

  Widget _kare(Renkler r, GaleriResmi x, int i, double en, double boy) {
    final px = MediaQuery.devicePixelRatioOf(context);
    return Dokun(
      etiket: x.aciklama.isEmpty
          ? 'Resim {0}'.trp([i + 1])
          : 'Resim, {0}'.trp([x.aciklama]),
      onTap: () => _goster(i),
      onLongPress: () => _resimMenusu(x),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: en,
          height: boy,
          child: ColoredBox(
            color: r.kart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Image.file(
                    _depo.dosyalar.dosya(x.dosya),
                    fit: BoxFit.cover,
                    // Büyük fotoğraflar belleği doldurmasın.
                    cacheWidth: (en * px * math.max(1, x.en / x.boy * boy / en))
                        .clamp(100, 1800)
                        .round(),
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        'Resim bulunamadı'.tr,
                        style: TextStyle(fontSize: 13, color: r.ikincil),
                      ),
                    ),
                  ),
                ),
                if (x.aciklama.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
                    child: Text(
                      x.aciklama,
                      maxLines: i == 0 ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: r.yazi,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ekleDugmesi(Renkler r) => Dokun(
    etiket: 'Resim ekle'.tr,
    onTap: _i == null || _ekliyor ? null : _ekle,
    child: Container(
      height: 58,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 26, 0),
      decoration: BoxDecoration(
        color: r.vurgu,
        borderRadius: BorderRadius.circular(29),
        boxShadow: [BoxShadow(color: r.golge, blurRadius: 20)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_ekliyor)
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: r.vurguUstu,
              ),
            )
          else
            Simge(S.arti, renk: r.vurguUstu, boyut: 23, kalinlik: 2.2),
          const SizedBox(width: 10),
          Text(
            'Resim ekle'.tr,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: r.vurguUstu,
            ),
          ),
        ],
      ),
    ),
  );
}

const kameraSimgesi = SimgeVeri(
  'M8.500 6l1.200-1.700a1.500 1.500 0 011.200-.6h2.200a1.500 1.500 0 011.200.6L15.500 6H18a2.500 2.500 0 012.500 2.500V17a2.500 2.500 0 01-2.500 2.500H6A2.500 2.500 0 013.500 17V8.500A2.500 2.500 0 016 6zM12 9.200a3.500 3.500 0 110 7 3.500 3.500 0 010-7z',
);

class _Bos extends StatelessWidget {
  const _Bos();
  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Column(
      children: [
        Simge(S.resim, boyut: 40, renk: r.silik),
        const SizedBox(height: 12),
        Text(
          'Henüz resim yok'.tr,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: r.yazi,
          ),
        ),
      ],
    );
  }
}

String _bozukYazisi(int n) =>
    n == 1 ? 'Bir resim açılamadı'.tr : '{0} resim açılamadı'.trp([n]);

/// Resim alırken çıkan hatanın kullanıcıya söylenecek hali.
String resimHatasi(Object e) {
  debugPrint('Resim alınamadı: $e');
  if (kayitHatasi(e)) return kayitHatasiYazisi;
  if (e is PlatformException && e.code == 'camera_access_denied') {
    return 'Kamera izni olmadan fotoğraf çekilemez'.tr;
  }
  return 'Resim alınamadı'.tr;
}

/// + menüsünden: resim seçtirir, seçilenlerle yeni sayfa açar.
Future<void> resimSayfasiAc(BuildContext context, {String? klasorId}) async {
  final depo = context.depoOku;
  try {
    final s = await resimSec(depo);
    if (s.resimler.isEmpty) {
      if (s.bozuk > 0 && context.mounted) {
        bildir(context, _bozukYazisi(s.bozuk));
      }
      return;
    }
    final t = DateTime.now();
    final y = await depo.resimSayfasiEkle(
      ResimIcerigi(s.resimler),
      baslik: 'Resimler, {0}'.trp([gunAyYazisi(t)]),
      klasorId: klasorId,
    );
    if (!context.mounted) return;
    if (s.bozuk > 0) bildir(context, _bozukYazisi(s.bozuk));
    await sayfaAc(context, y.id, yeni: true);
  } on Object catch (e) {
    if (context.mounted) bildir(context, resimHatasi(e));
  }
}

/// Resmin altına yazılacak yazı; boş bırakılırsa açıklama kalkar.
class AciklamaPenceresi extends StatefulWidget {
  const AciklamaPenceresi(this.ilk, {super.key});
  final String ilk;

  @override
  State<AciklamaPenceresi> createState() => _AciklamaPenceresiState();
}

class _AciklamaPenceresiState extends State<AciklamaPenceresi> {
  late final _y = TextEditingController(text: widget.ilk);

  @override
  void dispose() {
    _y.dispose();
    super.dispose();
  }

  void _bitir() => Navigator.pop(context, _y.text.trim());

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PencereBasligi('Açıklama'.tr),
        const SizedBox(height: 14),
        YaziKutusu(
          denetleyici: _y,
          ipucu: 'Bu resimde ne var?'.tr,
          odak: true,
          enFazla: 300,
          bitince: (_) => _bitir(),
        ),
        const SizedBox(height: 16),
        AnaDugme('Kaydet'.tr, onTap: _bitir),
      ],
    ),
  );
}
