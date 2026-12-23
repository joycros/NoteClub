import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../ortak/resim_goster.dart';
import '../veri/depo.dart';
import '../veri/kimlik.dart';
import '../veri/modeller.dart';

class GaleriResmi {
  const GaleriResmi({
    required this.id,
    required this.dosya,
    required this.en,
    required this.boy,
    this.aciklama = '',
  });

  final String id;
  final String dosya;
  final double en;
  final double boy;
  final String aciklama;

  GaleriResmi degistir({required String aciklama}) =>
      GaleriResmi(id: id, dosya: dosya, en: en, boy: boy, aciklama: aciklama);
}

/// Resim sayfasının içeriği; sayfa kaydında JSON olarak durur.
class ResimIcerigi {
  const ResimIcerigi([this.resimler = const []]);

  factory ResimIcerigi.oku(String s) {
    if (s.isEmpty) return const ResimIcerigi();
    try {
      return ResimIcerigi([
        for (final m in (jsonDecode(s) as Map)['resimler'] as List)
          GaleriResmi(
            id: (m as Map)['id'] as String,
            dosya: m['dosya'] as String,
            en: (m['en'] as num).toDouble(),
            boy: (m['boy'] as num).toDouble(),
            aciklama: m['aciklama'] as String? ?? '',
          ),
      ]);
    } on Object {
      return const ResimIcerigi();
    }
  }

  final List<GaleriResmi> resimler;

  String get yaz => jsonEncode({
    'v': 1,
    'resimler': [
      for (final r in resimler)
        {
          'id': r.id,
          'dosya': r.dosya,
          'en': r.en,
          'boy': r.boy,
          if (r.aciklama.isNotEmpty) 'aciklama': r.aciklama,
        },
    ],
  });

  String get ozet => [
    for (final r in resimler)
      if (r.aciklama.isNotEmpty) r.aciklama,
  ].join('\n');

  ResimIcerigi ekle(List<GaleriResmi> l, {int? sira}) => ResimIcerigi(
    [...resimler]
      ..insertAll((sira ?? resimler.length).clamp(0, resimler.length), l),
  );
  ResimIcerigi sil(String id) => ResimIcerigi([
    for (final r in resimler)
      if (r.id != id) r,
  ]);
  ResimIcerigi aciklamaYaz(String id, String a) => ResimIcerigi([
    for (final r in resimler) r.id == id ? r.degistir(aciklama: a) : r,
  ]);
  ResimIcerigi tasi(String id, int hedef) {
    final i = resimler.indexWhere((r) => r.id == id);
    if (i < 0) return this;
    final l = [...resimler];
    final r = l.removeAt(i);
    return ResimIcerigi(l..insert(hedef.clamp(0, l.length), r));
  }
}

extension ResimSayfasiDepo on Depo {
  Future<ResimIcerigi> resimOku(String id) async =>
      ResimIcerigi.oku(await icerikOku(id));

  Future<void> resimYaz(String id, ResimIcerigi i) => sayfaKaydet(
    id,
    icerik: i.yaz,
    ozet: i.ozet,
    ek: {'adet': i.resimler.length},
  );

  Future<Sayfa> resimSayfasiEkle(
    ResimIcerigi i, {
    required String baslik,
    String? klasorId,
  }) => sayfaEkle(
    SayfaTuru.resim,
    klasorId: klasorId,
    baslik: baslik,
    icerik: i.yaz,
    ozet: i.ozet,
    ek: {'adet': i.resimler.length},
  );
}

typedef SecilenResimler = ({List<GaleriResmi> resimler, int bozuk});

/// Galeriden ya da kameradan resim alır ve uygulamanın içine kopyalar.
/// Açılamayan resimler atlanır, sayısı [SecilenResimler.bozuk] olarak döner.
Future<SecilenResimler> resimSec(Depo depo, {bool kamera = false}) async {
  final s = ImagePicker();
  final l = kamera
      ? [
          ?await s.pickImage(
            source: ImageSource.camera,
            maxWidth: 2600,
            maxHeight: 2600,
            imageQuality: 90,
            requestFullMetadata: false,
          ),
        ]
      : await s.pickMultiImage(
          maxWidth: 2600,
          maxHeight: 2600,
          imageQuality: 90,
          requestFullMetadata: false,
        );
  final r = <GaleriResmi>[];
  var bozuk = 0;
  for (final x in l) {
    final f = File(x.path);
    try {
      final b = await resimBoyutu(f);
      r.add(
        GaleriResmi(
          id: yeniKimlik(),
          dosya: await depo.dosyalar.ekle(f),
          en: b.width,
          boy: b.height,
        ),
      );
    } on FileSystemException {
      rethrow;
    } on Object {
      bozuk++;
    }
  }
  return (resimler: r, bozuk: bozuk);
}
