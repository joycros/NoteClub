import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../dil/dil.dart';
import '../ortak/renkler.dart';
import '../ortak/surum.dart';
import 'ayar_parcalari.dart';

const _yaziTipleri = {
  'Baloo 2': 'OFL-baloo2',
  'Inter': 'OFL-inter',
  'Caveat': 'OFL-caveat',
  'KaTeX yazı tipleri': 'katex',
  'AndroidX, CameraX ve Kotlin': 'android',
};

/// Yazı tiplerinin ve Android parçalarının lisansları pakette gelmediği için elle eklenir.
void yaziTipiLisanslariniEkle() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: ad, value: dosya) in _yaziTipleri.entries) {
      yield LicenseEntryWithLineBreaks([
        ad.tr,
      ], await rootBundle.loadString('assets/lisanslar/$dosya.txt'));
    }
  });
}

/// Üstte duran ana parçalar; kalan paketler alfabetik sırayla altlarındadır.
const _once = ['appflowy_editor', 'flutter', 'Baloo 2', 'Inter', 'Caveat'];

const _adlar = {'appflowy_editor': 'AppFlowy Editor', 'flutter': 'Flutter'};

/// Bazı paketler iki lisans seçeneği sunar; Noteclub'ın seçtiği burada yazar.
const _secimler = {
  'appflowy_editor':
      'NoteClub Go bu paketi Mozilla Public License 2.0 seçeneğiyle, '
      'değiştirmeden kullanır.\n'
      'Kaynak kodu: github.com/AppFlowy-IO/appflowy-editor',
};

/// Lisans metninden kısa adını bulur.
String lisansTuru(String ad, String metin) {
  if (ad == 'appflowy_editor') return 'MPL 2.0';
  final m = metin.replaceAll(RegExp(r'\s+'), ' ');
  if (m.contains('SIL OPEN FONT LICENSE')) return 'SIL Open Font 1.1';
  if (m.contains('Apache License')) return 'Apache 2.0';
  if (m.contains('Mozilla Public License')) return 'MPL 2.0';
  if (m.contains('Redistribution and use in source and binary')) {
    return m.contains('Neither the name') ||
            m.contains('may not be used to endorse') ||
            m.contains('used to endorse or promote')
        ? 'BSD 3-Clause'
        : 'BSD 2-Clause';
  }
  if (m.contains('Permission is hereby granted, free of charge')) return 'MIT';
  if (m.contains('Permission to use, copy, modify')) return 'ISC';
  if (m.contains('freely') && m.contains('altered source versions')) {
    return 'zlib';
  }
  return 'Açık kaynak'.tr;
}

typedef _Paket = ({String ad, String tur, List<String> metinler});

Future<List<_Paket>> _topla() async {
  final m = <String, List<String>>{};
  await for (final l in LicenseRegistry.licenses) {
    final metin = l.paragraphs.map((p) => p.text).join('\n\n');
    for (final p in l.packages) {
      (m[p] ??= []).add(metin);
    }
  }
  final adlar = m.keys.toList()
    ..sort((a, b) {
      final x = _once.indexOf(a), y = _once.indexOf(b);
      if (x >= 0 || y >= 0) return (x < 0 ? 99 : x) - (y < 0 ? 99 : y);
      return a.toLowerCase().compareTo(b.toLowerCase());
    });
  return [
    for (final a in adlar)
      (ad: a, tur: lisansTuru(a, m[a]!.first), metinler: m[a]!),
  ];
}

/// Uygulamaya gömülü, internetsiz açılan lisans listesi.
class LisanslarSayfasi extends StatefulWidget {
  const LisanslarSayfasi({super.key});

  @override
  State<LisanslarSayfasi> createState() => _LisanslarSayfasiState();
}

class _LisanslarSayfasiState extends State<LisanslarSayfasi> {
  late final Future<List<_Paket>> _liste = _topla();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return FutureBuilder(
      future: _liste,
      builder: (context, d) => AltSayfa(
        baslik: 'Lisanslar'.tr,
        alt: Text(
          'NoteClub Go {0}\n{1}. Tüm hakları saklıdır.'.trp([
            uygulamaSurumu,
            gelistirici,
          ]),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, height: 1.6, color: r.ikincil),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
            child: Text(
              'NoteClub Go bu açık kaynak parçalarla yapıldı. İnternet olmadan '
                      'da okunur.'
                  .tr,
              style: TextStyle(fontSize: 14, height: 1.4, color: r.ikincil),
            ),
          ),
          if (d.data case final l?)
            AyarKarti(
              cizgiBasi: 16,
              children: [
                for (final p in l)
                  AyarSatiri(
                    ad: _adlar[p.ad] ?? p.ad,
                    aciklama: p.tur,
                    ok: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => _LisansMetni(p)),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LisansMetni extends StatelessWidget {
  const _LisansMetni(this.paket);
  final _Paket paket;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return SelectionArea(
      child: AltSayfa(
        baslik: _adlar[paket.ad] ?? paket.ad,
        children: [
          for (final m in [?_secimler[paket.ad]?.tr, ...paket.metinler])
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 28),
              child: Text(
                m,
                style: TextStyle(fontSize: 13.5, height: 1.5, color: r.yazi),
              ),
            ),
        ],
      ),
    );
  }
}
