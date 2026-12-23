import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ortak/parcalar.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../ortak/tema.dart';

/// Yazı tiplerinin lisansları pakette gelmediği için elle eklenir.
void yaziTipiLisanslariniEkle() {
  LicenseRegistry.addLicense(() async* {
    for (final (ad, dosya) in [
      ('Baloo 2', 'baloo2'),
      ('Inter', 'inter'),
      ('Caveat', 'caveat'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        '$ad (yazı tipi)',
      ], await rootBundle.loadString('assets/lisanslar/OFL-$dosya.txt'));
    }
  });
}

/// Bazı paketler iki lisans seçeneği sunar; Noteclub'ın seçtiği burada yazar.
const _secimler = {
  'appflowy_editor':
      'Noteclub bu paketi MPL-2.0 seçeneğiyle, değiştirmeden kullanır. '
      'Kaynak kodu: github.com/AppFlowy-IO/appflowy-editor',
};

/// Uygulamaya gömülü, internetsiz açılan lisans listesi.
class LisanslarSayfasi extends StatefulWidget {
  const LisanslarSayfasi({super.key});

  @override
  State<LisanslarSayfasi> createState() => _LisanslarSayfasiState();
}

class _LisanslarSayfasiState extends State<LisanslarSayfasi> {
  late final Future<Map<String, List<LicenseEntry>>> _liste = _topla();

  static Future<Map<String, List<LicenseEntry>>> _topla() async {
    final m = <String, List<LicenseEntry>>{};
    await for (final l in LicenseRegistry.licenses) {
      for (final p in l.packages) {
        (m[p] ??= []).add(l);
      }
    }
    final adlar = m.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return {for (final a in adlar) a: m[a]!};
  }

  @override
  Widget build(BuildContext context) => _Kabuk(
    baslik: 'Lisanslar',
    child: FutureBuilder(
      future: _liste,
      builder: (context, d) {
        final m = d.data;
        if (m == null) return const SizedBox.shrink();
        final r = context.renk;
        final adlar = m.keys.toList();
        return ListView.builder(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          itemCount: adlar.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 14),
                child: Text(
                  'Noteclub © 2026 Zencros. Tüm hakları saklıdır.\n'
                  'Kullanılan açık kaynak paketler:',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: r.ikincil,
                  ),
                ),
              );
            }
            final ad = adlar[i - 1];
            return Dokun(
              kucul: .985,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _LisansMetni(ad, m[ad]!),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 6,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        ad,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          color: r.yazi,
                        ),
                      ),
                    ),
                    Simge(S.ileriOk, boyut: 18, renk: r.silik),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class _LisansMetni extends StatelessWidget {
  const _LisansMetni(this.ad, this.lisanslar);
  final String ad;
  final List<LicenseEntry> lisanslar;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final parcalar = [
      if (_secimler[ad] case final s?) s,
      for (final l in lisanslar) l.paragraphs.map((p) => p.text).join('\n\n'),
    ];
    return _Kabuk(
      baslik: ad,
      child: SelectionArea(
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(
            22,
            0,
            22,
            MediaQuery.paddingOf(context).bottom + 24,
          ),
          itemCount: parcalar.length,
          separatorBuilder: (_, _) => Divider(height: 40, color: r.cizgi),
          itemBuilder: (_, i) => Text(
            parcalar[i],
            style: TextStyle(fontSize: 13.5, height: 1.5, color: r.yazi),
          ),
        ),
      ),
    );
  }
}

class _Kabuk extends StatelessWidget {
  const _Kabuk({required this.baslik, required this.child});
  final String baslik;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: sistemCubugu(context.renk),
    child: Scaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              12,
              MediaQuery.paddingOf(context).top + 14,
              16,
              14,
            ),
            child: Row(
              children: [
                YuvarlakDugme(
                  simge: S.geri,
                  etiket: 'Geri',
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 14),
                Expanded(child: BuyukBaslik(baslik, boyut: 26)),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
