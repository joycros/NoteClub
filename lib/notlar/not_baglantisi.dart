import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dil/dil.dart';
import '../kitaplik/kitaplik_parcalari.dart';
import '../kitaplik/sayfa_ac.dart';
import '../ortak/pencere.dart';
import '../ortak/renkler.dart';
import '../ortak/simgeler.dart';
import '../veri/depo.dart';
import '../veri/modeller.dart';

const _sayfaOnEki = 'noteclub://sayfa/';

String sayfaAdresi(String id) => '$_sayfaOnEki$id';

String? adrestekiSayfa(String adres) =>
    adres.startsWith(_sayfaOnEki) ? adres.substring(_sayfaOnEki.length) : null;

/// Yazılanı açılabilir adrese çevirir; adrese benzemiyorsa boş döner.
String? adresYap(String metin) {
  final s = metin.trim();
  if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;
  final u = Uri.tryParse(s);
  if (u != null && const {'http', 'https'}.contains(u.scheme)) {
    return u.host.isEmpty ? null : s;
  }
  if (RegExp(r'^(mailto|tel):.+').hasMatch(s)) return s;
  if (s.contains(':')) return null;
  if (RegExp(r'^[^@/]+@[^@/]+\.[^@/.]{2,}$').hasMatch(s)) return 'mailto:$s';
  if (RegExp(
    r'^[^/@.]+(\.[^/@.]+)*\.[^\d\W_]{2,}(/.*)?$',
    unicode: true,
  ).hasMatch(s)) {
    return 'https://$s';
  }
  return null;
}

/// Bağlantıya dokununca: sayfaysa uygulamada, web adresiyse tarayıcıda açar.
Future<void> baglantiyiAc(BuildContext context, String adres) async {
  final id = adrestekiSayfa(adres);
  if (id != null) {
    final depo = context.depoOku;
    final s = depo.sayfa(id);
    if (s == null || depo.coptemi(s)) {
      bildir(
        context,
        s == null ? 'Bu sayfa artık yok'.tr : 'Bu sayfa çöp kutusunda'.tr,
      );
      return;
    }
    return sayfaAc(context, id);
  }
  final a = adresYap(adres);
  var acildi = false;
  if (a != null) {
    try {
      acildi = await launchUrl(
        Uri.parse(a),
        mode: LaunchMode.externalApplication,
      );
    } on Object {
      acildi = false;
    }
  }
  if (!acildi && context.mounted) bildir(context, 'Bağlantı açılamadı'.tr);
}

/// Ekranın bu noktasındaki bağlantı; yazının boşluğuna dokunulduysa boş.
String? noktadakiBaglanti(EditorState e, Offset nokta) {
  final yer = e.service.selectionService.getPositionInOffset(nokta);
  final n = yer == null ? null : e.getNodeAtPath(yer.path);
  final d = n?.delta, s = n?.selectable, kutu = n?.renderBox;
  if (d == null || s == null || kutu == null) return null;
  final yerel = kutu.globalToLocal(nokta);
  var bas = 0;
  for (final p in d) {
    final son = bas + p.length;
    final a = p.attributes?[AppFlowyRichTextKeys.href];
    if (a is String && yer!.offset >= bas && yer.offset <= son) {
      final l = s.getRectsInSelection(
        Selection.single(path: n!.path, startOffset: bas, endOffset: son),
        shiftWithBaseOffset: true,
      );
      if (l.any((r) => r.inflate(3).contains(yerel))) return a;
    }
    bas = son;
  }
  return null;
}

/// Nottaki bağlantılara dokunmayı yakalar. Dokunuş yazının kendisine
/// bağlanmaz: öyle olunca imleç her yanıp söndüğünde ekran okuyucuya
/// bildirim gidiyordu.
class BaglantiAlani extends StatelessWidget {
  const BaglantiAlani({super.key, required this.editor, required this.child});
  final EditorState editor;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    excludeFromSemantics: true,
    gestures: {
      _BaglantiDokunusu:
          GestureRecognizerFactoryWithHandlers<_BaglantiDokunusu>(
            _BaglantiDokunusu.new,
            (t) => t
              ..bul = ((p) => noktadakiBaglanti(editor, p))
              ..onTap = () => baglantiyiAc(context, t.adres!),
          ),
    },
    child: child,
  );
}

class _BaglantiDokunusu extends TapGestureRecognizer {
  String? Function(Offset)? bul;
  String? adres;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      super.isPointerAllowed(event) &&
      (adres = bul?.call(event.position)) != null;

  @override
  void handlePrimaryPointer(PointerEvent event) {
    super.handlePrimaryPointer(event);
    // Parmak kalkınca imleç koyma hareketinden önce davranır.
    if (event is PointerUpEvent) resolve(GestureDisposition.accepted);
  }

  @override
  String get debugDescription => 'bağlantı'.tr;
}

typedef BaglantiSecimi = ({String? adres, String yazi});

/// Seçili yazıdaki bağlantı; yoksa boş.
String? secilenBaglanti(EditorState e, Selection s) {
  final n = e.getNodeAtPath(s.normalized.start.path);
  final d = n?.delta;
  if (d == null) return null;
  if (s.isCollapsed) {
    return d.sliceAttributes(s.startIndex)?[AppFlowyRichTextKeys.href]
        as String?;
  }
  return e.getDeltaAttributeValueInSelection<String>(
    AppFlowyRichTextKeys.href,
    s,
  );
}

/// Web adresi yazdırır ya da sayfa seçtirir, sonra [yer]e uygular.
Future<void> baglantiEkle(
  BuildContext context,
  EditorState e,
  Selection yer, {
  required String buSayfa,
}) async {
  final eski = secilenBaglanti(e, yer);
  final y = await altPencere<BaglantiSecimi>(
    context,
    icerik: (_) => _BaglantiPenceresi(eski: eski, buSayfa: buSayfa),
  );
  if (y == null) return;
  if (!yer.isCollapsed) {
    await e.formatDelta(yer, {AppFlowyRichTextKeys.href: y.adres});
    return;
  }
  final n = e.getNodeAtPath(yer.start.path);
  if (n?.delta == null || y.adres == null) return;
  final yazi = y.yazi;
  final t = e.transaction
    ..insertTextDelta(
      n!,
      yer.startIndex,
      Delta()
        ..insert(yazi, attributes: {AppFlowyRichTextKeys.href: y.adres})
        ..insert(' '),
    )
    ..afterSelection = Selection.collapsed(
      Position(path: n.path, offset: yer.startIndex + yazi.length + 1),
    );
  await e.apply(t);
}

class _BaglantiPenceresi extends StatefulWidget {
  const _BaglantiPenceresi({required this.eski, required this.buSayfa});
  final String? eski;
  final String buSayfa;

  @override
  State<_BaglantiPenceresi> createState() => _BaglantiPenceresiState();
}

class _BaglantiPenceresiState extends State<_BaglantiPenceresi> {
  late final _yazi = TextEditingController(
    text: widget.eski != null && adrestekiSayfa(widget.eski!) == null
        ? widget.eski
        : '',
  );

  @override
  void dispose() {
    _yazi.dispose();
    super.dispose();
  }

  void _adres(String a) =>
      Navigator.pop(context, (adres: a, yazi: _yazi.text.trim()));

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final depo = context.depo;
    final aranan = _yazi.text.trim();
    final adres = adresYap(aranan);
    final l = (aranan.isEmpty ? depo.sayfalar : depo.ara(aranan).sayfalar)
        .where((Sayfa s) => s.id != widget.buSayfa)
        .take(30)
        .toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: PencereBasligi('Bağlantı'.tr),
          ),
          const SizedBox(height: 12),
          YaziKutusu(
            denetleyici: _yazi,
            ipucu: 'Web adresi yaz ya da sayfa ara'.tr,
            odak: true,
            duzYazi: true,
            degisince: (_) => setState(() {}),
            bitince: (_) => adres == null ? null : _adres(adres),
          ),
          const SizedBox(height: 8),
          if (widget.eski != null)
            MenuSatiri(
              simge: S.carpi,
              ad: 'Bağlantıyı kaldır'.tr,
              sil: true,
              onTap: () => Navigator.pop(context, (adres: null, yazi: '')),
            ),
          if (adres != null)
            MenuSatiri(
              simge: S.baglanti,
              ad: 'Bu adrese bağla: {0}'.trp([aranan]),
              onTap: () => _adres(adres),
            ),
          if (l.isEmpty && adres == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                aranan.isEmpty ? 'Başka sayfan yok'.tr : 'Sayfa bulunamadı'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: r.ikincil),
              ),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final s in l)
                  SayfaSatiri(
                    s,
                    altYazi: TextSpan(
                      text: depo.yolYazisi(s.alanId, s.klasorId),
                    ),
                    onTap: () => Navigator.pop(context, (
                      adres: sayfaAdresi(s.id),
                      yazi: s.gorunenAd,
                    )),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
