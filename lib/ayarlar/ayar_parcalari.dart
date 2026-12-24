import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dil/dil.dart';
import '../ortak/duzen.dart';
import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';

/// Üstte geri düğmesi, altında büyük başlık olan alt sayfa.
class AltSayfa extends StatelessWidget {
  const AltSayfa({
    super.key,
    required this.baslik,
    required this.children,
    this.alt,
    this.sag,
  });

  final String baslik;
  final List<Widget> children;

  /// Sayfanın en altında duran küçük yazı.
  final Widget? alt;
  final Widget? sag;

  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.paddingOf(context);
    // Tablette satırlar ekran boyunca uzamaz.
    final yan = yanBosluk(MediaQuery.sizeOf(context).width);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sistemCubugu(context.renk),
      child: Scaffold(
        body: UstPerde(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16 + yan, m.top + 10, 16 + yan, 0),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        YuvarlakDugme(
                          simge: S.geri,
                          etiket: 'Geri'.tr,
                          boyut: 46,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                        // Büyük yazıda da ekrana sığsın.
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: sag,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: BuyukBaslik(baslik, boyut: 33),
                    ),
                    const SizedBox(height: 14),
                    ...children,
                  ],
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    24 + yan,
                    10,
                    24 + yan,
                    m.bottom + 34,
                  ),
                  child: Align(alignment: Alignment.bottomCenter, child: alt),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sayfanın sağ üstünde duran, kalıcı silen işin düğmesi.
class SilHapi extends StatelessWidget {
  const SilHapi(this.metin, {super.key, this.etiket, required this.onTap});

  final String metin;
  final String? etiket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Dokun(
      etiket: etiket ?? metin,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        decoration: BoxDecoration(
          color: r.dugme.withValues(alpha: r.koyu ? .55 : 1),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: r.camKenar),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            metin,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: r.sil,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ayarlardaki kart: üstünde küçük başlık, içinde ince çizgiyle ayrılmış
/// satırlar.
class AyarKarti extends StatelessWidget {
  const AyarKarti({
    super.key,
    required this.children,
    this.baslik,
    this.cizgiBasi = 51,
  });

  final List<Widget> children;
  final String? baslik;
  final double cizgiBasi;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (baslik != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              baslik!,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: r.ikincil,
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 3),
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
            color: r.kart,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, c) in children.indexed) ...[
                if (i > 0)
                  Container(
                    height: 1,
                    margin: EdgeInsetsDirectional.only(
                      start: cizgiBasi,
                      end: 16,
                    ),
                    color: r.cizgi.withValues(alpha: .8),
                  ),
                c,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Ayar satırı: simge, ad, altında açıklama, sağda değer ya da tuş.
class AyarSatiri extends StatelessWidget {
  const AyarSatiri({
    super.key,
    this.simge,
    required this.ad,
    this.aciklama,
    this.deger,
    this.sag,
    this.onTap,
    this.ok = false,
  });

  final SimgeVeri? simge;
  final String ad;
  final String? aciklama;
  final String? deger;
  final Widget? sag;
  final VoidCallback? onTap;

  /// Başka sayfaya giden satırlardaki ok.
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final satir = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 7, 14, 7),
        child: Row(
          children: [
            if (simge != null) ...[
              Simge(simge!, boyut: 22, renk: r.yazi),
              const SizedBox(width: 13),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ad,
                    // Anahtarın kendi adı okunur, iki kez söylenmesin.
                    semanticsLabel: sag is Anahtar ? '' : null,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: r.yazi,
                    ),
                  ),
                  if (aciklama != null)
                    Text(
                      aciklama!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: r.ikincil,
                      ),
                    ),
                ],
              ),
            ),
            // Uzun değer (başka dilde ya da büyük yazıda) adı ezmeden kırılır.
            if (deger != null)
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .42,
                ),
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: Text(
                  deger!,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 15.5, color: r.ikincil),
                ),
              ),
            if (sag != null) ...[const SizedBox(width: 10), sag!],
            if (ok)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 5),
                child: Simge(S.ileriOk, boyut: 18, renk: r.ikincil),
              ),
          ],
        ),
      ),
    );
    if (sag case final Anahtar a when onTap == null) {
      // Yalnız küçük anahtar değil, satırın her yeri açıp kapatır.
      return MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () => a.onDegis(!a.acik),
          child: satir,
        ),
      );
    }
    if (onTap == null) return satir;
    return Dokun(
      kucul: .985,
      etiket: [ad, ?deger, ?aciklama].join(', '),
      onTap: onTap,
      child: satir,
    );
  }
}

/// Seçeneklerden biri seçili duran hap (Son değişen / Ad / Tür gibi).
class SecimHapi<T> extends StatelessWidget {
  const SecimHapi({
    super.key,
    required this.secenekler,
    required this.secili,
    required this.onSec,
    this.genis = true,
    this.cocuk,
  });

  /// Yanlışsa hap yalnız içeriği kadar yer kaplar (ayar satırlarında).
  final bool genis;

  /// Yazı yerine özel görünüş (yazı boyutundaki A harfleri gibi).
  final Widget Function(T, Color)? cocuk;
  final Map<T, String> secenekler;
  final T secili;
  final ValueChanged<T> onSec;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: r.koyu ? const Color(0x59000000) : const Color(0x12000000),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        mainAxisSize: genis ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final MapEntry(:key, :value) in secenekler.entries)
            Flexible(
              fit: genis ? FlexFit.tight : FlexFit.loose,
              child: Dokun(
                etiket: value,
                secili: key == secili,
                onTap: () => onSec(key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: genis ? 37 : 32,
                  alignment: genis ? Alignment.center : null,
                  padding: EdgeInsets.symmetric(horizontal: genis ? 4 : 11),
                  decoration: BoxDecoration(
                    color: key == secili
                        ? r.vurgu
                        : r.vurgu.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: cocuk != null
                        ? cocuk!(key, key == secili ? r.vurguUstu : r.ikincil)
                        : Text(
                            value,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: key == secili
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: key == secili ? r.vurguUstu : r.yazi,
                            ),
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
