import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

/// Uygulamanın kendi çizgi simgeleri. Yollar 24x24 alanda yazılıdır.
class SimgeVeri {
  const SimgeVeri(
    this.cizgi, {
    this.dolu,
    this.oyuk,
    this.uclu,
    this.ucluKenar = 1.2,
    this.kalinlik = 1.8,
  });

  /// Dış çizgi olarak çizilen yol.
  final String cizgi;

  /// İçi boyanan yol (seçili alt menü simgeleri gibi).
  final String? dolu;

  /// Dolu simgenin içinde zemin görünsün diye kesilen çizgi.
  final String? oyuk;

  /// Köşeleri hafif yuvarlak, hep dolu parça (aç kapa oku gibi).
  final String? uclu;
  final double ucluKenar;
  final double kalinlik;
}

abstract final class S {
  /// Yön gösterenler; sağdan sola yazılan dillerde aynalanır.
  static const yonlu = {
    geri,
    ileriOk,
    geriOk,
    geriAl,
    yinele,
    gorevler,
    satirlar,
    surguler,
    liste,
    acKapa,
    ucgen,
    yanaEkle,
    aciklama,
    yapilacak,
    alinti,
    araclaraDon,
    girinti,
    girintiAzalt,
    altaYaz,
    klasorEkle,
    tasi,
    sagaOk,
  };

  // Gezinme
  static const dunya = SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM3.500 12h17M12 3.500c2.500 2.500 3.500 5.300 3.500 8.500s-1 6-3.500 8.500c-2.500-2.500-3.500-5.300-3.500-8.500s1-6 3.500-8.500z',
  );
  static const geri = SimgeVeri('M19 12H5M11 6l-6 6 6 6');
  static const ileriOk = SimgeVeri('M9.5 6l6 6-6 6');
  static const geriOk = SimgeVeri('M14.5 6l-6 6 6 6');
  static const yukari = SimgeVeri('M6 14.5l6-6 6 6');
  static const asagi = SimgeVeri('M6 9.5l6 6 6-6');
  static const yukariOk = SimgeVeri('M12 19V5M6 11l6-6 6 6');
  static const geriAl = SimgeVeri('M8 5L4 9l4 4M4 9h14a2 2 0 012 2v6');
  static const yinele = SimgeVeri('M16 5l4 4-4 4M20 9H6a2 2 0 00-2 2v6');
  static const ucNokta = SimgeVeri(
    'M5.5 12h.01M12 12h.01M18.5 12h.01',
    kalinlik: 2.6,
  );
  static const arti = SimgeVeri('M12 5v14M5 12h14');
  static const carpi = SimgeVeri('M6.5 6.5l11 11M17.5 6.5l-11 11');
  static const tik = SimgeVeri('M5 12.5l5 4.5 9-9.5');
  static const ara = SimgeVeri(
    'M11 4.5a6.5 6.5 0 110 13 6.5 6.5 0 010-13zM16 16l4 4',
  );
  static const kutucuk = SimgeVeri(
    'M5.5 4h4A1.500 1.500 0 0111 5.500v4A1.500 1.500 0 019.500 11h-4A1.500 1.500 0 014 9.500v-4A1.500 1.500 0 015.500 4zM5.500 14h4A1.500 1.500 0 0111 15.500v4A1.500 1.500 0 019.500 21h-4A1.500 1.500 0 014 19.500v-4A1.500 1.500 0 015.500 14zM15.500 14h4a1.500 1.500 0 011.500 1.500v4a1.500 1.500 0 01-1.500 1.500h-4a1.500 1.500 0 01-1.500-1.500v-4a1.500 1.500 0 011.500-1.500zM17.500 4a3.500 3.500 0 110 7 3.500 3.500 0 010-7z',
  );

  // Alt menü (dolu halleriyle)
  static const ev = SimgeVeri(
    'M13.300 4.300l5.500 4.600A2 2 0 0119.500 10.400V17.500A2.500 2.500 0 0117 20H7A2.500 2.500 0 014.500 17.500V10.400A2 2 0 015.200 8.900L10.700 4.300A2 2 0 0113.300 4.300zM10 15.500h4',
    dolu:
        'M13.300 4.300l5.500 4.600A2 2 0 0119.500 10.400V17.500A2.500 2.500 0 0117 20H7A2.500 2.500 0 014.500 17.500V10.400A2 2 0 015.200 8.900L10.700 4.300A2 2 0 0113.300 4.300z',
    oyuk: 'M10 15.500h4',
  );
  static const kitaplik = SimgeVeri(
    'M6 4.500h3.300a2 2 0 011.500.700l1.200 1.400h6A2.500 2.500 0 0120.500 9.100V17a2.500 2.500 0 01-2.500 2.500H6A2.500 2.500 0 013.500 17V7A2.500 2.500 0 016 4.500zM3.500 10.800h17',
    dolu:
        'M6 4.500h3.300a2 2 0 011.500.700l1.200 1.400h6A2.500 2.500 0 0120.500 9.100V17a2.500 2.500 0 01-2.500 2.500H6A2.500 2.500 0 013.500 17V7A2.500 2.500 0 016 4.500z',
    oyuk: 'M7 10.800h10',
  );
  static const gorevler = SimgeVeri(
    'M4 7.500l2 2 3.500-4M12.500 7.500H20M12.500 16.500H20M6.700 14.200a2.300 2.300 0 110 4.600 2.300 2.300 0 010-4.600z',
    dolu: 'M6.700 14.200a2.300 2.300 0 110 4.600 2.300 2.300 0 010-4.600z',
  );
  static const takvim = SimgeVeri(
    'M7 5.500h10A2.500 2.500 0 0119.500 8v9.500A2.500 2.500 0 0117 20H7a2.500 2.500 0 01-2.500-2.500V8A2.500 2.500 0 017 5.500zM4.500 10.500h15M8.500 3.500v3M15.500 3.500v3',
    dolu:
        'M7 5.500h10A2.500 2.500 0 0119.500 8v9.500A2.500 2.500 0 0117 20H7a2.500 2.500 0 01-2.500-2.500V8A2.500 2.500 0 017 5.500zM8.500 3.500v3M15.500 3.500v3',
    oyuk: 'M6 10.700h12',
  );

  // Sayfa türleri
  static const notKagidi = SimgeVeri(
    'M14 3.500H7.500a2 2 0 00-2 2v13a2 2 0 002 2h9a2 2 0 002-2V8zM14 3.500V8h4.500M9 12.800h6M9 16h4',
    kalinlik: 1.700,
  );
  static const cizim = SimgeVeri(
    'M8 4h10a2 2 0 012 2v12a2 2 0 01-2 2H8a2 2 0 01-2-2V6a2 2 0 012-2zM4 7.500h4M4 12h4M4 16.500h4M11 14.500c1-5 3-5.500 3.300-3.200s-.3 3.500 2.700 2',
  );
  static const ses = SimgeVeri(
    'M12 3.500a3 3 0 013 3V11a3 3 0 01-6 0V6.500a3 3 0 013-3zM5.500 11a6.500 6.500 0 0013 0M12 17.500V21',
  );
  static const resim = SimgeVeri(
    'M7 4.500h10A2.500 2.500 0 0119.500 7v10a2.500 2.500 0 01-2.500 2.500H7A2.500 2.500 0 014.500 17V7A2.500 2.500 0 017 4.500zM5 16.500l4.500-4.500 4 4 2-2 3.500 3.500M15 8.700h.01',
  );
  static const pdf = SimgeVeri(
    'M14 3.500H7.500a2 2 0 00-2 2v13a2 2 0 002 2h9a2 2 0 002-2V8zM14 3.500V8h4.500',
    kalinlik: 1.700,
  );
  static const tara = SimgeVeri(
    'M4 8V6a2 2 0 012-2h2M16 4h2a2 2 0 012 2v2M20 16v2a2 2 0 01-2 2h-2M8 20H6a2 2 0 01-2-2v-2M5 12h14',
  );

  // Menüler
  static const surguler = SimgeVeri(
    'M4 7h9M18 7h2M4 12h2M11 12h9M4 17h8M17 17h3M15.500 4.800a2.200 2.200 0 110 4.400 2.200 2.200 0 010-4.400zM8.500 9.800a2.200 2.200 0 110 4.400 2.200 2.200 0 010-4.400zM14.500 14.800a2.200 2.200 0 110 4.400 2.200 2.200 0 010-4.400z',
  );
  static const ay = SimgeVeri(
    'M19.500 14.500A8 8 0 019.500 4.500a8 8 0 1010 10z',
  );
  static const gunes = SimgeVeri(
    'M12 8a4 4 0 110 8 4 4 0 010-8zM12 3v1.500M12 19.500V21M3 12h1.500M19.500 12H21M5.600 5.600l1.100 1.100M17.300 17.300l1.100 1.100M18.400 5.600l-1.100 1.100M6.700 17.300l-1.100 1.100',
  );
  static const cop = SimgeVeri(
    'M5 7h14M10 7V4.500h4V7M7 7l1 12.500h8L17 7M10.500 11v5M13.500 11v5',
  );
  static const cark = SimgeVeri(
    'M12 9a3 3 0 110 6 3 3 0 010-6zM10.300 3.500h3.400l.6 2.400 1.700 1 2.400-.7 1.700 3-1.800 1.700v2.200l1.800 1.700-1.700 3-2.400-.7-1.700 1-.6 2.400h-3.400l-.6-2.400-1.700-1-2.400.7-1.700-3 1.800-1.700v-2.200L3.900 9.200l1.700-3 2.400.7 1.700-1z',
    kalinlik: 1.700,
  );
  static const bilgi = SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM12 11.500v4.500M12 8h.01',
  );
  static const klasorEkle = SimgeVeri(
    'M4 7.500A1.500 1.500 0 015.500 6H10l2 2.500h6.500A1.500 1.500 0 0120 10v7.500a1.500 1.500 0 01-1.500 1.500h-13A1.500 1.500 0 014 17.500zM12 11.300v5M9.500 13.800h5',
  );
  // Kitaplık menüsü: sıra ve görünüm
  static const saat = SimgeVeri(
    'M12 4a8 8 0 110 16 8 8 0 010-16zM12 7.800v4.500l3 1.800',
  );
  static const adaGore = SimgeVeri(
    'M3.800 10.500l3-6.500 3 6.500M4.900 8.300h3.800M4.500 13.500h4.800l-4.800 6h4.800M16.800 5v14M13.300 15.500l3.500 3.500 3.500-3.500',
  );
  static const ture = SimgeVeri(
    'M12 3.800l3.800 6.400H8.200zM4.300 14h5.700v5.700H4.300zM17 13.900a2.900 2.900 0 110 5.800 2.900 2.900 0 010-5.800z',
  );
  static const satirlar = SimgeVeri(
    'M4.500 6.500h15M4.500 12h15M4.500 17.500h15',
  );
  static const kutular = SimgeVeri(
    'M5 4h4.500a1 1 0 011 1v4.500a1 1 0 01-1 1h-4.500a1 1 0 01-1-1v-4.500a1 1 0 011-1zM14.5 4h4.500a1 1 0 011 1v4.500a1 1 0 01-1 1h-4.500a1 1 0 01-1-1v-4.500a1 1 0 011-1zM5 13.5h4.500a1 1 0 011 1v4.500a1 1 0 01-1 1h-4.500a1 1 0 01-1-1v-4.500a1 1 0 011-1zM14.5 13.5h4.500a1 1 0 011 1v4.500a1 1 0 01-1 1h-4.500a1 1 0 01-1-1v-4.500a1 1 0 011-1z',
  );
  static const secTik = SimgeVeri(
    'M12 3.500a8.500 8.500 0 110 17 8.500 8.500 0 010-17zM8.300 12.300l2.700 2.500 4.800-5.100',
  );
  static const gulen = SimgeVeri(
    'M12 4a8 8 0 110 16 8 8 0 010-16zM9 10h.01M15 10h.01M8.800 14.200a4 4 0 006.400 0',
  );
  static const igne = SimgeVeri(
    'M9 4h6l-.8 6 3.300 3.500h-11L9.800 10zM12 13.500V20',
  );
  static const tasi = SimgeVeri(
    'M4 7.500A1.500 1.500 0 015.500 6H10l2 2.500h6.500A1.500 1.500 0 0120 10v7.500a1.500 1.500 0 01-1.500 1.500h-13A1.500 1.500 0 014 17.500zM9.500 13.500h5M12.500 11.500l2 2-2 2',
  );
  static const paylas = SimgeVeri(
    'M12 15V4M8 7.500L12 4l4 3.500M5 13v5a2 2 0 002 2h10a2 2 0 002-2v-5',
  );
  static const yazici = SimgeVeri(
    'M7 8.500V4.500a1 1 0 011-1h8a1 1 0 011 1v4M7 16.500H5.500a2 2 0 01-2-2v-4a2 2 0 012-2h13a2 2 0 012 2v4a2 2 0 01-2 2H17M7 13.500h10v6a1 1 0 01-1 1H8a1 1 0 01-1-1zM17 11.300h.01',
    kalinlik: 1.7,
  );
  static const kopyala = SimgeVeri(
    'M10 8h8a2 2 0 012 2v8a2 2 0 01-2 2h-8a2 2 0 01-2-2v-8a2 2 0 012-2zM5 16a1 1 0 01-1-1V6a2 2 0 012-2h9a1 1 0 011 1',
  );
  static const gecmis = SimgeVeri(
    'M4.500 12a7.500 7.500 0 107.500-7.500A8 8 0 006 7.200L4.500 9M4.500 4.500V9H9M12 8v4.500l3 1.500',
  );
  static const kalem = SimgeVeri(
    'M5 19l1-4L15.500 5.500a2 2 0 013 3L9 18zM13.500 7.500l3 3',
  );

  // Yazı şeridi
  static const yapilacak = SimgeVeri(
    'M8 4h8a4 4 0 014 4v8a4 4 0 01-4 4H8a4 4 0 01-4-4V8a4 4 0 014-4zM8.500 12.500l2.500 2.500 5-5.500',
  );
  static const liste = SimgeVeri(
    'M5 6.500h.01M5 12h.01M5 17.500h.01M10 6.500h10M10 12h10M10 17.500h10',
  );
  static const numarali = SimgeVeri(
    'M4.500 5.500L6 4.500v5M4.500 14.500h2.300L4.500 19h2.500M11 7h9M11 17h9',
  );
  static const vurgula = SimgeVeri('M9 14l-2 4 4-1 9-9-3-3-8 9zM4 21h16');
  static const kilit = SimgeVeri(
    'M7 11h10a2.500 2.500 0 012.500 2.500v5A2.500 2.500 0 0117 21H7a2.500 2.500 0 01-2.500-2.500v-5A2.500 2.500 0 017 11zM8 11V7.500a4 4 0 018 0V11',
  );
  static const kilitAcik = SimgeVeri(
    'M7 11h10a2.500 2.500 0 012.500 2.500v5A2.500 2.500 0 0117 21H7a2.500 2.500 0 01-2.500-2.500v-5A2.500 2.500 0 017 11zM8 11V7a4 4 0 017.700-1.500',
  );
  static const klavye = SimgeVeri(
    'M5 5h14a2 2 0 012 2v6a2 2 0 01-2 2H5a2 2 0 01-2-2V7a2 2 0 012-2zM7 8.500h.01M10.500 8.500h.01M14 8.500h.01M17 8.500h.01M8 11.700h8M9.500 18.500l2.500 2 2.500-2',
  );
  static const baglanti = SimgeVeri(
    'M9.500 14.500l5-5M11 7l1.500-1.500a4 4 0 016 6L17 13M13 17l-1.500 1.500a4 4 0 01-6-6L7 11',
  );
  static const tablo = SimgeVeri(
    'M6 5h12a2 2 0 012 2v10a2 2 0 01-2 2H6a2 2 0 01-2-2V7a2 2 0 012-2zM4 10h16M10 10v9',
  );
  static const formul = SimgeVeri('M17 7V5H7l6 7-6 7h10v-2');
  static const alinti = SimgeVeri(
    'M5 7h5v5a4 4 0 01-4 4M14 7h5v5a4 4 0 01-4 4',
  );
  static const ayrac = SimgeVeri('M4 12h16');
  static const acKapa = SimgeVeri(
    'M12 7.600H20.500M12 16.400H20.500',
    uclu: 'M4 5l4 2.600-4 2.600zM4 13.800l4 2.600-4 2.600z',
  );

  /// Aç kapa satırının başındaki dolu ok.
  static const ucgen = SimgeVeri(
    '',
    uclu: 'M8.667 7L17 12 8.667 17z',
    ucluKenar: 2,
  );
  static const yanaEkle = SimgeVeri(
    'M5.500 5h4A1.500 1.500 0 0111 6.500v11A1.500 1.500 0 019.500 19h-4A1.500 1.500 0 014 17.500v-11A1.500 1.500 0 015.500 5zM17.500 8.500v7M14 12h7',
  );
  static const aciklama = SimgeVeri('M4 6h16M4 11h16M4 17h9');
  static const araclaraDon = SimgeVeri('M12 6l-6 6 6 6M19 6l-6 6 6 6');
  static const girinti = SimgeVeri(
    'M4 6h16M11 12h9M4 18h16M4 9.500l3.500 2.500L4 14.500',
  );
  static const bilgiKutusu = SimgeVeri(
    'M7.500 4h9A3.500 3.500 0 0120 7.500v9a3.500 3.500 0 01-3.500 3.500h-9A3.500 3.500 0 014 16.500v-9A3.500 3.500 0 017.500 4zM12 11.500V16M12 8h.01',
  );
  static const damlalik = SimgeVeri(
    'M13.500 6.500l4 4M15.500 8.500l2.700-2.700a1.900 1.900 0 00-2.700-2.700l-2.700 2.700M12 8L5.500 14.500 4.500 19.500l5-1L16 12',
  );

  /// Gezinme: açık el.
  static const el = SimgeVeri(
    'M7.300 13V6.600a1.550 1.550 0 013.100 0V11M10.400 10.500V4.700a1.550 1.550 0 013.100 0v5.800M13.500 10.500V5.700a1.550 1.550 0 013.100 0V11M16.600 9.300a1.550 1.550 0 013.100 0v4.900c0 4-2.600 6.600-6.400 6.600-2.900 0-4.700-1.100-6.100-3.300l-3-4.600a1.550 1.550 0 012.500-1.800L7.300 13',
    kalinlik: 1.750,
  );
  static const seritDuzeni = SimgeVeri(
    'M5 4.500h3.500A1 1 0 019.500 5.500V9a1 1 0 01-1 1H5a1 1 0 01-1-1V5.500a1 1 0 011-1zM15.500 4.500H19a1 1 0 011 1V9a1 1 0 01-1 1h-3.500a1 1 0 01-1-1V5.500a1 1 0 011-1zM5 14.500h3.500a1 1 0 011 1V19a1 1 0 01-1 1H5a1 1 0 01-1-1v-3.500a1 1 0 011-1zM17.200 14.500v5.500M14.500 17.200h5.500',
  );
  // Tablo menüsü
  static const damla = SimgeVeri(
    'M12 3.500c3.200 3.600 5.500 6.700 5.500 10a5.500 5.500 0 01-11 0c0-3.300 2.300-6.400 5.500-10z',
  );
  static const sagaOk = SimgeVeri('M5 12h14M13 6l6 6-6 6');
  static const asagiOk = SimgeVeri('M12 5v14M6 13l6 6 6-6');
  static const enineOk = SimgeVeri('M4 12h16M8 8l-4 4 4 4M16 8l4 4-4 4');
  static const silgiKutu = SimgeVeri(
    'M9.500 19H20M13.300 5.200l5.500 5.500a1.500 1.500 0 010 2.100L12.600 19H8.400l-3.200-3.200a1.500 1.500 0 010-2.100l6-8.500a1.500 1.500 0 012.100 0zM9 9.500l6.500 6.500',
  );
  static const baslikSatiri = SimgeVeri(
    'M6 5h12a2 2 0 012 2v10a2 2 0 01-2 2H6a2 2 0 01-2-2V7a2 2 0 012-2zM4 10.500h16',
  );
  static const altaYaz = SimgeVeri(
    'M4 6h16M4 11h16M4 17h7M17.500 14v6M14.500 17h6',
  );
  static const girintiAzalt = SimgeVeri(
    'M4 6h16M11 12h9M4 18h16M7.500 9.500L4 12l3.500 2.500',
  );
}

final Map<String, Path> _yolBellegi = {};

/// SVG yolunu [Path] nesnesine çevirir ve bellekte tutar.
Path svgYolu(String veri) => _yolBellegi.putIfAbsent(veri, () {
  final p = _YolYazici();
  writeSvgPathDataToPath(veri, p);
  return p.yol;
});

class _YolYazici extends PathProxy {
  final Path yol = Path();
  @override
  void close() => yol.close();
  @override
  void cubicTo(double a, double b, double c, double d, double e, double f) =>
      yol.cubicTo(a, b, c, d, e, f);
  @override
  void lineTo(double x, double y) => yol.lineTo(x, y);
  @override
  void moveTo(double x, double y) => yol.moveTo(x, y);
}

/// Çizgi simge parçası.
/// Yana bakan okun aşağıya dönmesi; aynalanmış ok diğer yöne döner.
double ceyrekDonus(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl ? -.25 : .25;

class Simge extends StatelessWidget {
  const Simge(
    this.veri, {
    super.key,
    this.boyut = 23,
    this.renk,
    this.dolu = false,
    this.kalinlik,
  });

  final SimgeVeri veri;
  final double boyut;
  final Color? renk;
  final bool dolu;
  final double? kalinlik;

  @override
  Widget build(BuildContext context) {
    final c =
        renk ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        const Color(0xFFFFFFFF);
    final ters =
        S.yonlu.contains(veri) &&
        Directionality.maybeOf(context) == TextDirection.rtl;
    if (ters) {
      return Transform.flip(
        flipX: true,
        child: CustomPaint(
          size: Size.square(boyut),
          painter: _SimgeBoyaci(veri, c, dolu, kalinlik ?? veri.kalinlik),
        ),
      );
    }
    return CustomPaint(
      size: Size.square(boyut),
      painter: _SimgeBoyaci(veri, c, dolu, kalinlik ?? veri.kalinlik),
      child: veri == S.pdf
          ? SizedBox.square(
              dimension: boyut,
              child: Align(
                alignment: const Alignment(0, .36),
                child: Text(
                  'PDF',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: boyut * .225,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: c,
                    letterSpacing: 0,
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _SimgeBoyaci extends CustomPainter {
  _SimgeBoyaci(this.veri, this.renk, this.dolu, this.kalinlik);

  final SimgeVeri veri;
  final Color renk;
  final bool dolu;
  final double kalinlik;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final cizgi = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kalinlik
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = renk
      ..isAntiAlias = true;
    if (dolu && veri.dolu != null) {
      final d = svgYolu(veri.dolu!);
      if (veri.oyuk != null) canvas.saveLayer(null, Paint());
      canvas.drawPath(d, Paint()..color = renk);
      canvas.drawPath(veri.oyuk == null ? svgYolu(veri.cizgi) : d, cizgi);
      if (veri.oyuk != null) {
        canvas.drawPath(
          svgYolu(veri.oyuk!),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.7
            ..strokeCap = StrokeCap.round
            ..blendMode = BlendMode.clear,
        );
        canvas.restore();
      }
      return;
    }
    if (veri.uclu case final u?) {
      final y = svgYolu(u);
      canvas
        ..drawPath(y, Paint()..color = renk)
        ..drawPath(y, Paint.from(cizgi)..strokeWidth = veri.ucluKenar);
    }
    if (veri.cizgi.isNotEmpty) {
      canvas.drawPath(svgYolu(veri.cizgi), cizgi);
    }
  }

  @override
  bool shouldRepaint(_SimgeBoyaci e) =>
      e.veri != veri ||
      e.renk != renk ||
      e.dolu != dolu ||
      e.kalinlik != kalinlik;
}
