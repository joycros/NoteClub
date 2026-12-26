import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../ayarlar/ayar_parcalari.dart';
import '../../cizim/cizim_boyaci.dart';
import '../../cizim/cizim_sayfalari.dart';
import '../../cizim/cizim_sayfasi.dart';
import '../../dil/dil.dart';
import '../../ortak/aciklama_penceresi.dart';
import '../../ortak/bicim.dart';
import '../../ortak/hata.dart';
import '../../ortak/parcalar.dart';
import '../../ortak/pencere.dart';
import '../../ortak/renkler.dart';
import '../../ortak/simgeler.dart';
import '../../veri/depo.dart';
import '../../veri/kimlik.dart';
import '../not_paylas.dart' show dosyaAdi, paylasimKlasoru;

/// Notun içindeki çizim. Notta yalnız kimliği ve nasıl duracağı yazılır,
/// çizgiler ayrı kayıttadır.
///
/// Aynı satırdaki ikinci çizim ayrı bir parça değil, ilkinin [yan] alanıdır:
/// satır tek parça olarak taşınır, silinir, geri alınır. v1.0.5 bu alanları
/// tanımaz ama silmez, yalnız ilk çizimi gösterir.
abstract final class CizimParcasi {
  static const tur = 'cizim';
  static const cizim = 'cizim';

  /// Yazı eninin ne kadarını kaplar (0-1).
  static const oran = 'oran';
  static const aciklama = 'aciklama';
  static const yan = 'yan';

  static const kucuk = .45, orta = .7, tam = 1.0;

  static String kimlik(Node n) => ilk(n).kimlik;

  static NotCizimi ilk(Node n) => NotCizimi(n.attributes);

  /// Satırdaki çizimler, soldan sağa: bir ya da iki tane.
  static List<NotCizimi> hepsi(Node n) => [
    ilk(n),
    if (n.attributes[yan] case final Map<dynamic, dynamic> y)
      if (y[cizim] is String) NotCizimi(Map<String, dynamic>.from(y)),
  ];
}

/// Not parçasının sakladığı bir çizim.
class NotCizimi {
  const NotCizimi(this.alanlar);
  final Map<String, dynamic> alanlar;

  String get kimlik => alanlar[CizimParcasi.cizim] as String? ?? '';
  String get aciklama => switch (alanlar[CizimParcasi.aciklama]) {
    final String s => s.trim(),
    _ => '',
  };

  /// Boyu seçilmemiş (v1.0.6'dan önce eklenmiş) çizim de orta boydadır.
  double get oran => switch (alanlar[CizimParcasi.oran]) {
    final num x when x.isFinite => x.toDouble().clamp(.2, 1),
    _ => CizimParcasi.orta,
  };
}

Node cizimDugumu([String? id]) =>
    Node(type: CizimParcasi.tur, attributes: _yeniAlanlar(id ?? yeniKimlik()));

Map<String, dynamic> _yeniAlanlar(String id) => {
  CizimParcasi.cizim: id,
  CizimParcasi.oran: CizimParcasi.orta,
};

/// Notun içindeki bütün çizim parçaları, aç kapaların içindekiler de.
Iterable<Node> cizimParcalari(Iterable<Node> l) sync* {
  for (final n in l) {
    if (n.type == CizimParcasi.tur) yield n;
    yield* cizimParcalari(n.children);
  }
}

/// Parçanın değişen alanları: [sira]daki çizimin [yeni] alanları işlenmiş
/// hali. Boş değer alanı kaldırır.
Map<String, dynamic> cizimiDegistir(
  Node n,
  int sira,
  Map<String, dynamic> yeni,
) => sira == 0
    ? yeni
    : {
        CizimParcasi.yan: {...CizimParcasi.hepsi(n)[1].alanlar, ...yeni}
          ..removeWhere((_, x) => x == null),
      };

/// Çizimi satırdan çıkarır. Yanındaki varsa yerinde kalır, kendi boyuna
/// döner; tekse parça silinir.
void cizimiCikar(Transaction t, Node n, String cizimId) {
  final l = CizimParcasi.hepsi(n);
  if (l.length < 2) {
    t.deleteNode(n);
  } else if (l[1].kimlik == cizimId) {
    t.updateNode(n, {CizimParcasi.yan: null});
  } else {
    t.updateNode(n, {
      for (final k in n.attributes.keys) k: null,
      ...l[1].alanlar,
    });
  }
}

Widget cizimYap(BuildContext context, Node n, EditorState e) {
  final l = CizimParcasi.hepsi(n);
  return LayoutBuilder(
    builder: (context, k) {
      if (l.length == 1) {
        return Center(
          heightFactor: 1,
          child: SizedBox(
            width: k.maxWidth * l.first.oran,
            child: _NotCizimiKutusu(l.first, 0, n, e),
          ),
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, c) in l.indexed) ...[
            if (i > 0) SizedBox(width: k.maxWidth > 600 ? 16 : 10),
            Expanded(
              key: ValueKey(c.kimlik),
              child: _NotCizimiKutusu(c, i, n, e),
            ),
          ],
        ],
      );
    },
  );
}

/// Tek çizim: kâğıdı, noktaları ve açıklaması.
class _NotCizimiKutusu extends StatelessWidget {
  const _NotCizimiKutusu(this.c, this.sira, this.n, this.e);

  final NotCizimi c;
  final int sira;
  final Node n;
  final EditorState e;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final sayfa = context.findAncestorWidgetOfExactType<NotKimligi>()?.id;
    final acilir = sayfa != null && e.editable;
    void ac() {
      e.selection = null;
      Navigator.of(context).push(CizimSayfasi.yol(sayfa!, cizimId: c.kimlik));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CizimSayfalari(
          cizimId: c.kimlik,
          ad: c.aciklama,
          onTap: acilir ? ac : null,
          onMenu: acilir ? () => _menu(context, sayfa, ac) : null,
          bosYazisi: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Simge(S.cizim, renk: _bosRengi, boyut: 30),
              const SizedBox(height: 6),
              Text(
                'Boş çizim'.tr,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: _bosRengi),
              ),
            ],
          ),
        ),
        if (c.aciklama.isNotEmpty)
          Dokun(
            etiket: '${'Açıklama'.tr}: ${c.aciklama}',
            kucul: 1,
            onTap: acilir ? () => _aciklamaYaz(context) : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                c.aciklama,
                textAlign: TextAlign.center,
                textDirection: yaziYonu(c.aciklama),
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.3),
                style: TextStyle(
                  fontSize:
                      (e.editorStyle.textStyleConfiguration.text.fontSize ??
                          16) *
                      .83,
                  height: 1.35,
                  color: r.ikincil,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Kâğıdın rengi temaya bağlı değildir; ikisinde de okunan gri.
  static const _bosRengi = Color(0xFF8E8E92);

  /// Pencere açıkken parça silinmiş ya da çizim yer değiştirmiş olabilir.
  int? get _simdikiSira {
    if (e.isDisposed || !identical(e.getNodeAtPath(n.path), n)) return null;
    final i = CizimParcasi.hepsi(n).indexWhere((x) => x.kimlik == c.kimlik);
    return i < 0 ? null : i;
  }

  Future<void> _yaz(Map<String, dynamic> yeni) async {
    final i = _simdikiSira;
    if (i == null) return;
    await e.apply(e.transaction..updateNode(n, cizimiDegistir(n, i, yeni)));
  }

  Future<void> _aciklamaYaz(BuildContext context) async {
    e.selection = null;
    final y = await altPencere<String>(
      context,
      icerik: (_) =>
          AciklamaPenceresi(c.aciklama, ipucu: 'Bu çizimde ne var?'.tr),
    );
    if (y == null || y == c.aciklama) return;
    await _yaz({CizimParcasi.aciklama: y.isEmpty ? null : y});
  }

  Future<void> _menu(
    BuildContext context,
    String sayfa,
    VoidCallback ac,
  ) async {
    e.selection = null;
    final tek = CizimParcasi.hepsi(n).length == 1;
    final is_ = await altPencere<_Is>(
      context,
      icerik: (context) {
        Widget satir(SimgeVeri s, String ad, _Is is_, {bool sil = false}) =>
            MenuSatiri(
              simge: s,
              ad: ad,
              sil: sil,
              onTap: () => Navigator.pop(context, is_),
            );
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Aynı satırdaki iki çizim yeri eşit bölüşür, boyu seçilmez.
              if (tek) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: Text(
                    'Boyut'.tr,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: context.renk.ikincil,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: ListenableBuilder(
                    listenable: n,
                    builder: (_, _) => SecimHapi<double>(
                      secenekler: {
                        CizimParcasi.kucuk: 'Küçük'.tr,
                        CizimParcasi.orta: 'Orta'.tr,
                        CizimParcasi.tam: 'Tam@boyut'.tr,
                      },
                      secili: CizimParcasi.ilk(n).oran,
                      onSec: (o) {
                        if (o != CizimParcasi.ilk(n).oran) {
                          _yaz({CizimParcasi.oran: o});
                        }
                      },
                    ),
                  ),
                ),
              ],
              satir(S.kalem, 'Çizmeye devam et'.tr, _Is.ac),
              if (tek) satir(S.yanaEkle, 'Yanına çizim ekle'.tr, _Is.yan),
              satir(
                S.aciklama,
                c.aciklama.isEmpty
                    ? 'Açıklama yaz'.tr
                    : 'Açıklamayı değiştir'.tr,
                _Is.aciklama,
              ),
              satir(S.kopyala, 'Çoğalt'.tr, _Is.cogalt),
              satir(S.paylas, 'Resim olarak paylaş'.tr, _Is.paylas),
              satir(S.cop, 'Çizimi kaldır'.tr, _Is.kaldir, sil: true),
            ],
          ),
        );
      },
    );
    if (is_ == null || !context.mounted) return;
    switch (is_) {
      case _Is.ac:
        ac();
      case _Is.yan:
        await _yaninaEkle(context, sayfa);
      case _Is.aciklama:
        await _aciklamaYaz(context);
      case _Is.cogalt:
        await _cogalt(context, sayfa);
      case _Is.paylas:
        await _paylas(context, sayfa);
      case _Is.kaldir:
        if (_simdikiSira == null) return;
        final t = e.transaction;
        cizimiCikar(t, n, c.kimlik);
        await e.apply(t);
    }
  }

  Future<void> _yaninaEkle(BuildContext context, String sayfa) async {
    if (_simdikiSira == null || CizimParcasi.hepsi(n).length > 1) return;
    final id = yeniKimlik();
    final yol = Navigator.of(context), depo = context.depoOku;
    await e.apply(
      e.transaction..updateNode(n, {CizimParcasi.yan: _yeniAlanlar(id)}),
    );
    await yol.push(CizimSayfasi.yol(sayfa, cizimId: id, yeni: true));
    if (await cizimBos(depo, id)) await bosCizimiCikar(e, id);
  }

  /// Kopyanın çizgileri de ayrıdır: birinde yapılan diğerini değiştirmez.
  Future<void> _cogalt(BuildContext context, String sayfa) async {
    final id = yeniKimlik();
    try {
      await context.depoOku.cizimCogalt(c.kimlik, id, sayfaId: sayfa);
    } on Object catch (hata) {
      if (!kayitHatasi(hata)) rethrow;
      if (context.mounted) bildir(context, kayitHatasiYazisi);
      return;
    }
    if (_simdikiSira == null) return;
    await e.apply(
      e.transaction..insertNode(
        n.path.next,
        Node(
          type: CizimParcasi.tur,
          attributes: {...c.alanlar, CizimParcasi.cizim: id}
            ..remove(CizimParcasi.yan),
        ),
      ),
    );
  }

  /// Kutuda o an görünen kâğıdı paylaşır.
  Future<void> _paylas(BuildContext context, String sayfa) async {
    final depo = context.depoOku;
    final bellek = ResimBellegi(depo.dosyalar);
    try {
      final l = await cizimKagitlari(depo, c.kimlik);
      if (l == null) {
        if (context.mounted) bildir(context, 'Boş çizim'.tr);
        return;
      }
      final i = math.min(CizimSayfalari.sonSayfa(c.kimlik), l.length - 1);
      final oran = l[i].boyut.height / l[i].boyut.width;
      final r = await kagitResmi(l[i], bellek, en: math.min(1820, 8000 / oran));
      final png = await r.toByteData(format: ui.ImageByteFormat.png);
      r.dispose();
      final ad = c.aciklama.isNotEmpty
          ? c.aciklama
          : depo.sayfa(sayfa)?.gorunenAd ?? '';
      final f = File(
        p.join((await paylasimKlasoru()).path, '${dosyaAdi(ad)}.png'),
      );
      await f.writeAsBytes(png!.buffer.asUint8List(), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: 'image/png')],
          subject: ad,
        ),
      );
    } on Object catch (hata, iz) {
      debugPrint('Paylaşılamadı: $hata\n$iz');
      if (context.mounted) bildir(context, 'Paylaşılamadı'.tr);
    } finally {
      bellek.dispose();
    }
  }
}

enum _Is { ac, yan, aciklama, cogalt, paylas, kaldir }

/// Parçaların hangi notun içinde olduğunu bilmesi için.
class NotKimligi extends StatelessWidget {
  const NotKimligi({super.key, required this.id, required this.child});
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Açılıp hiçbir şey çizilmeden dönülen çizim.
Future<bool> cizimBos(Depo depo, String id) async {
  final k = await depo.cizimOku(id);
  return k == null || k.kagitlar.values.every((b) => b.length <= 1);
}

/// Boş kalan çizimi nottan çıkarır; bu arada not kapanmış olabilir.
Future<void> bosCizimiCikar(EditorState e, String id) async {
  if (e.isDisposed) return;
  for (final n in cizimParcalari(e.document.root.children)) {
    if (!CizimParcasi.hepsi(n).any((c) => c.kimlik == id)) continue;
    final t = e.transaction;
    cizimiCikar(t, n, id);
    return e.apply(t);
  }
}

/// Nota yeni çizim ekler ve hemen açar; boş kalırsa parça geri çıkar.
Future<void> cizimEkle(
  BuildContext context,
  String sayfaId,
  EditorState e,
  Future<void> Function(Node yeni) ekle,
) async {
  final yol = Navigator.of(context), depo = context.depoOku;
  final n = cizimDugumu(), id = CizimParcasi.kimlik(n);
  await ekle(n);
  await yol.push(CizimSayfasi.yol(sayfaId, cizimId: id, yeni: true));
  if (await cizimBos(depo, id)) await bosCizimiCikar(e, id);
}
