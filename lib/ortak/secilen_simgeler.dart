import 'package:flutter/material.dart';

import '../dil/dil.dart';
import 'parcalar.dart';
import 'renkler.dart';
import 'simgeler.dart';

/// Sayfaya ve çalışma alanına seçilebilen simgeler. Kayıtta anahtar saklanır;
/// anahtarlar değiştirilmez, yalnız yenisi eklenir.
const secilenSimgeler = <String, SimgeVeri>{
  'simsek': SimgeVeri('M13 3.500L6 13.500h5l-1 7 7.500-10.500h-5z'),
  'sigma': SimgeVeri('M17 7V5H7l6 7-6 7h10v-2'),
  'dalga': SimgeVeri('M3.500 12c1.500-6 5-6 8.500 0s7 6 8.500 0'),
  'kitap': SimgeVeri(
    'M12 7c-2-1.500-4.500-2-7.500-2v12.500c3 0 5.500.5 7.500 2 2-1.500 4.500-2 7.500-2V5c-3 0-5.500.5-7.500 2zM12 7v12.500',
  ),
  'kalem': SimgeVeri(
    'M5 19l1-4L15.500 5.500a2 2 0 013 3L9 18zM13.500 7.500l3 3',
  ),
  'sapka': SimgeVeri(
    'M12 5L2.500 9.500 12 14l9.500-4.500zM6.500 11.500V16c1.500 1.500 3.300 2.200 5.500 2.200s4-.7 5.500-2.200v-4.500M21.500 9.500V15',
  ),
  'ampul': SimgeVeri(
    'M9 17h6M10 20h4M9 17c0-2.500-3-3.500-3-7a6 6 0 0112 0c0 3.500-3 4.500-3 7',
  ),
  'beher': SimgeVeri(
    'M9.500 4h5M10.500 4v5.500L5.500 18a1.500 1.500 0 001.300 2h10.400a1.500 1.500 0 001.300-2l-5-8.500V4M8 14.500h8',
  ),
  'atom': SimgeVeri(
    'M12 11.900v.2M12 7.500c5 0 9 2 9 4.500s-4 4.500-9 4.500-9-2-9-4.500 4-4.500 9-4.500zM8.100 9.750c2.500-4.300 6.200-6.800 8.400-5.500s1.900 5.700-.6 10-6.200 6.800-8.400 5.500-1.900-5.700.6-10zM15.900 9.750c2.500 4.300 2.800 8.700.6 10s-5.900-1.200-8.400-5.500-2.800-8.700-.6-10 5.900 1.200 8.400 5.500z',
    kalinlik: 1.500,
  ),
  'kure': SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM3.500 12h17M12 3.500c2.500 2.500 3.500 5.300 3.500 8.500s-1 6-3.500 8.500c-2.500-2.500-3.500-5.300-3.500-8.500s1-6 3.500-8.500z',
  ),
  'hesap': SimgeVeri(
    'M7.500 3.500h9a2 2 0 012 2v13a2 2 0 01-2 2h-9a2 2 0 01-2-2v-13a2 2 0 012-2zM8.500 7.500h7M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01',
  ),
  'grafik': SimgeVeri(
    'M4.500 4v14a1.500 1.500 0 001.500 1.500h14M8 15l3.500-4 3 2.500L19 8',
  ),
  'kod': SimgeVeri('M8.500 7L3.500 12l5 5M15.500 7l5 5-5 5'),
  'islemci': SimgeVeri(
    'M8 6h8a2 2 0 012 2v8a2 2 0 01-2 2H8a2 2 0 01-2-2V8a2 2 0 012-2zM10 10h4v4h-4zM9.500 3v3M14.500 3v3M9.500 18v3M14.500 18v3M3 9.500h3M3 14.500h3M18 9.500h3M18 14.500h3',
    kalinlik: 1.600,
  ),
  'muzik': SimgeVeri(
    'M9 17.500V6l10-2v11.500M6.500 15a2.500 2.500 0 110 5 2.500 2.500 0 010-5zM16.500 13a2.500 2.500 0 110 5 2.500 2.500 0 010-5z',
  ),
  'palet': SimgeVeri(
    'M12 3.500a8.500 8.500 0 100 17c1.500 0 2-1 1.500-2-.8-1.700.2-3 2-3H18a2.500 2.500 0 002.500-2.500c0-5-3.800-9.500-8.500-9.500zM8 11h.01M11 7.500h.01M15.500 8.500h.01',
  ),
  'kamera': SimgeVeri(
    'M5.500 7.500H8L9.500 5h5L16 7.500h2.500a2 2 0 012 2V17a2 2 0 01-2 2h-13a2 2 0 01-2-2V9.500a2 2 0 012-2zM12 9.800a3.200 3.200 0 110 6.400 3.200 3.200 0 010-6.400z',
  ),
  'yildiz': SimgeVeri(
    'M12 3.800l2.500 5.200 5.700.8-4.100 4 1 5.700-5.100-2.700-5.100 2.700 1-5.700-4.100-4 5.700-.8z',
  ),
  'kalp': SimgeVeri(
    'M12 19.500C7 16 3.800 13 3.800 9.300A4.300 4.300 0 0112 7.500a4.300 4.300 0 018.200 1.800c0 3.700-3.200 6.700-8.200 10.200z',
  ),
  'bayrak': SimgeVeri('M6 20.500V4.500M6 5h11.500l-2.500 4 2.500 4H6'),
  'hedef': SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM12 7.800a4.200 4.200 0 110 8.400 4.200 4.200 0 010-8.400zM12 12h.01',
  ),
  'kupa': SimgeVeri(
    'M7.500 4h9v5.500a4.500 4.500 0 01-9 0zM7.500 5.500H4.500c0 3 1 4.500 3.300 5M16.500 5.500h3c0 3-1 4.500-3.300 5M12 14v3.500M8.500 20h7M10 17.500h4V20',
  ),
  'ev': SimgeVeri(
    'M4 11.500L12 4.500l8 7M6 10v8a1.500 1.500 0 001.500 1.500h9A1.500 1.500 0 0018 18v-8M10 19.500V14h4v5.500',
  ),
  'is': SimgeVeri(
    'M5.500 8h13a2 2 0 012 2v7.500a2 2 0 01-2 2h-13a2 2 0 01-2-2V10a2 2 0 012-2zM9 8V6a1.500 1.500 0 011.500-1.500h3A1.500 1.500 0 0115 6v2M3.500 13h17',
  ),
  'kisi': SimgeVeri(
    'M12 4a4 4 0 110 8 4 4 0 010-8zM4.500 20c.5-4 3.500-6 7.500-6s7 2 7.500 6',
  ),
  'kisiler': SimgeVeri(
    'M9 5a3.500 3.500 0 110 7 3.500 3.500 0 010-7zM2.500 19.500c.4-3.500 3-5.300 6.500-5.300s6.100 1.800 6.500 5.300M16 5.300a3.500 3.500 0 010 6.400M18 14.600c2 .7 3.200 2.300 3.500 4.900',
  ),
  'sepet': SimgeVeri(
    'M3.500 5H6l2 10.500h9.500L19.500 8H6.600M9.500 19a.6.6 0 110 .1zM16 19a.6.6 0 110 .1z',
  ),
  'cuzdan': SimgeVeri(
    'M5.500 6.500h12A1.500 1.500 0 0119 8v1.500M5.500 6.500a2 2 0 010-2H16M4 5.500V17a2 2 0 002 2h12.500a1.500 1.500 0 001.500-1.500V11a1.500 1.500 0 00-1.500-1.500H6M16 14.200h.01',
  ),
  'yemek': SimgeVeri(
    'M7 3.500V9a2.500 2.500 0 005 0V3.500M9.500 3.500v17M17 20.500V3.500c-2 1.500-3 4-3 8h3',
  ),
  'kahve': SimgeVeri(
    'M5 9h11.500v5a4.500 4.500 0 01-4.500 4.500H9.500A4.500 4.500 0 015 14zM16.500 10.500h1.300a2.200 2.200 0 010 4.500h-1.500M8.500 3.500V6M13 3.500V6',
  ),
  'spor': SimgeVeri('M7 7v10M4 9.500v5M17 7v10M20 9.500v5M7 12h10'),
  'ucak': SimgeVeri(
    'M10.300 13.500L4 11.500l1-1.500 6 .5L15.500 5.500c1-1 2.500-1.300 3.200-.7s.3 2.200-.7 3.200L13.500 12.500l.5 6-1.500 1-2-6.300L7.500 16v2.500L6.300 19.500 5 17l-2.500-1.300L3.500 14.500H6z',
    kalinlik: 1.600,
  ),
  'araba': SimgeVeri(
    'M5 11l1.700-4.500A2 2 0 018.600 5h6.800a2 2 0 011.900 1.500L19 11M4.500 11h15A1.500 1.500 0 0121 12.500V17H3v-4.500A1.500 1.500 0 014.500 11zM5 17v2M19 17v2M6.800 14h.01M17.200 14h.01',
  ),
  'yaprak': SimgeVeri(
    'M5 19c0-9 5-14 15-14 0 10-5 14.500-12 14-1 0-2-.3-3-1M5 19.500C7 15 10 12 14 10.500',
  ),
  'pati': SimgeVeri(
    'M12 12c2.500 0 5 2.500 5 5 0 1.700-1.300 2.500-2.700 2.300-1.500-.3-3.100-.3-4.600 0C8.300 19.500 7 18.700 7 17c0-2.500 2.500-5 5-5zM5 9.500v1.500M9.500 5.500v2M14.500 5.500v2M19 9.500v1.500',
    kalinlik: 2,
  ),
  'oyun': SimgeVeri(
    'M8 7h8a5 5 0 015 5v2.500a2.700 2.700 0 01-5 1.500l-.8-1H8.800l-.8 1a2.700 2.700 0 01-5-1.500V12a5 5 0 015-5zM8 10v3M6.500 11.500h3M15 11h.01M17.300 12.700h.01',
  ),
  'saat': SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM12 7.500V12l3 2',
  ),
  'kilit': SimgeVeri(
    'M7 10.500h10a2 2 0 012 2V18a2 2 0 01-2 2H7a2 2 0 01-2-2v-5.500a2 2 0 012-2zM8 10.500V8a4 4 0 018 0v2.500M12 14.500v1.500',
  ),
  'kutu': SimgeVeri(
    'M12 3.500l7.500 4v9L12 20.500l-7.500-4v-9zM4.500 7.500l7.500 4 7.500-4M12 11.500v9',
  ),
  'saglik': SimgeVeri('M9.500 4h5v5.500H20v5h-5.500V20h-5v-5.500H4v-5h5.500z'),
};

/// Simge ve renk seçme ızgarası.
class SimgeSecici extends StatelessWidget {
  const SimgeSecici({
    super.key,
    required this.simge,
    required this.renk,
    required this.onSimge,
    required this.onRenk,
    this.ilk,
  });

  final String? simge;
  final VurguRenk? renk;
  final ValueChanged<String?> onSimge;
  final ValueChanged<VurguRenk?> onRenk;

  /// "Simge yok" seçeneğinin görünüşü.
  final Widget? ilk;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final c = renk == null ? r.yazi : r.ton(renk!);
    Widget kare(String etiket, bool secili, Widget icerik, VoidCallback f) =>
        Semantics(
          button: true,
          selected: secili,
          label: etiket,
          excludeSemantics: true,
          onTap: f,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: f,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: secili
                    ? r.panelSecili
                    : r.panelKutu.withValues(alpha: .5),
                border: secili ? Border.all(color: c, width: 1.6) : null,
              ),
              child: icerik,
            ),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 34,
          child: KayanSira(
            children: [
              for (final v in [null, ...VurguRenk.values])
                RenkDairesi(
                  renk: v?.acikTon ?? r.yazi,
                  etiket: v == null
                      ? 'Renksiz'.tr
                      : 'Renk: {0}'.trp([v.okunus]),
                  secili: v == renk,
                  boyut: 26,
                  onTap: () => onRenk(v),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Flexible(
          child: GridView.extent(
            maxCrossAxisExtent: 56,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              if (ilk != null)
                kare('Simge yok'.tr, simge == null, ilk!, () => onSimge(null)),
              for (final MapEntry(:key, :value) in secilenSimgeler.entries)
                kare(
                  'Simge: {0}'.trp([simgeAdlari[key]?.tr]),
                  simge == key,
                  Simge(value, renk: c),
                  () => onSimge(key),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Renk seçimindeki yuvarlak; seçiliyken dışında halka olur.
class RenkDairesi extends StatelessWidget {
  const RenkDairesi({
    super.key,
    required this.renk,
    required this.etiket,
    required this.secili,
    required this.onTap,
    this.boyut = 28,
  });

  final Color renk;
  final String etiket;
  final bool secili;
  final VoidCallback onTap;
  final double boyut;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: secili,
    label: etiket,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: boyut + 9,
        height: boyut + 9,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: secili ? context.renk.yazi : Colors.transparent,
            width: 2,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: renk),
        ),
      ),
    ),
  );
}

/// Ekran okuyucunun söylediği adlar.
const simgeAdlari = {
  'simsek': 'Şimşek',
  'sigma': 'Toplam',
  'dalga': 'Dalga',
  'kitap': 'Kitap',
  'kalem': 'Kalem@simge',
  'sapka': 'Mezuniyet',
  'ampul': 'Ampul',
  'beher': 'Deney',
  'atom': 'Atom',
  'kure': 'Dünya',
  'hesap': 'Hesap makinesi',
  'grafik': 'Grafik',
  'kod': 'Kod',
  'islemci': 'İşlemci',
  'muzik': 'Müzik',
  'palet': 'Palet',
  'kamera': 'Kamera',
  'yildiz': 'Yıldız',
  'kalp': 'Kalp',
  'bayrak': 'Bayrak',
  'hedef': 'Hedef',
  'kupa': 'Kupa',
  'ev': 'Ev',
  'is': 'İş',
  'kisi': 'Kişi',
  'kisiler': 'Kişiler',
  'sepet': 'Sepet',
  'cuzdan': 'Cüzdan',
  'yemek': 'Yemek',
  'kahve': 'Kahve',
  'spor': 'Spor',
  'ucak': 'Uçak',
  'araba': 'Araba',
  'yaprak': 'Yaprak',
  'pati': 'Pati',
  'oyun': 'Oyun',
  'saat': 'Saat@simge',
  'kilit': 'Kilit',
  'kutu': 'Kutu',
  'saglik': 'Sağlık',
};
