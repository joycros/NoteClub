import 'package:flutter_test/flutter_test.dart';
import 'package:noteclub/dil/dil.dart';
import 'package:noteclub/ortak/renkler.dart';
import 'package:noteclub/veri/modeller.dart';
import 'package:noteclub/veri/veritabani.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'yardimci.dart';

/// Eski sürümlerin bıraktığı kayıtlar yeni sürümde eksiksiz açılmalı.
void main() {
  sqfliteFfiInit();

  test('v0.0.1 notları v0.0.2 düzenine kaybolmadan geçer', () async {
    final k = geciciKlasor();
    final db = await veritabaniAc(
      databaseFactoryFfiNoIsolate,
      '${k.path}/noteclub.db',
      surum: 1,
    );
    for (var i = 0; i < 250; i++) {
      await db.insert('sayfalar', {
        'id': 'n$i',
        'tur': 'not',
        'baslik': 'Not $i ığüşöç',
        'icerik': 'içerik $i',
        'ozet': 'özet $i',
        'olusturma': 1000 + i,
        'degisme': 2000 + i,
        'silinme': i == 7 ? 5000 : null,
      });
    }
    await db.insert('ayarlar', {
      'anahtar': 'tema',
      'deger': 'acik',
      'degisme': 1,
    });
    await db.close();

    final d = await depoAc(k);
    expect(d.alanlar.single.ad, ilkAlanAdi.tr);
    expect(d.sayfalar, hasLength(249));
    expect(d.sayfalar.first.baslik, 'Not 249 ığüşöç');
    expect(d.sayfa('n3')!.degisme.millisecondsSinceEpoch, 2003);
    expect(d.sayfa('n3')!.olusturma.millisecondsSinceEpoch, 1003);
    expect(d.sayfa('n7')!.silinme, isNotNull);
    expect(await d.icerikOku('n249'), 'içerik 249');
    expect(d.ayar('tema'), 'acik');
    expect(d.kaldiginYer, hasLength(8));
    await d.kapat();
  });

  test('v0.0.2 klasörleri v0.0.3 düzenine renkleriyle geçer', () async {
    final k = geciciKlasor();
    final db = await veritabaniAc(
      databaseFactoryFfiNoIsolate,
      '${k.path}/noteclub.db',
      surum: 2,
    );
    final alan = (await db.query('alanlar')).single['id'];
    for (final (id, ust, renk) in [
      ('a', null, 'mavi'),
      ('b', 'a', 'mavi'),
      ('c', 'a', 'pembe'),
    ]) {
      await db.insert('klasorler', {
        'id': id,
        'alan_id': alan,
        'ust_id': ust,
        'ad': id,
        'renk': renk,
        'olusturma': 1,
        'degisme': 1,
      });
    }
    await db.close();
    final d = await depoAc(k);
    expect(d.klasorBul('a')!.renkElle, isFalse);
    expect(d.klasorBul('b')!.renkElle, isFalse);
    expect(d.klasorBul('c')!.renkElle, isTrue);
    expect(d.klasorBul('c')!.renk, VurguRenk.pembe);
    await d.kapat();
  });

  test('v0.0.5 kayıtları durur, görevler boş başlar', () async {
    final k = geciciKlasor();
    final db = await veritabaniAc(
      databaseFactoryFfiNoIsolate,
      '${k.path}/noteclub.db',
      surum: 5,
    );
    await db.close();
    var d = await depoAc(k);
    expect(d.butunGorevler, isEmpty);
    final g = await d.gorevEkle(ad: 'A', gun: DateTime(2027));
    await d.kapat();
    d = await depoAc(k);
    expect(d.gorev(g.id)!.ad, 'A');
    await d.kapat();
  });

  test('boş v0.0.1 de sorunsuz geçer', () async {
    final k = geciciKlasor();
    await (await veritabaniAc(
      databaseFactoryFfiNoIsolate,
      '${k.path}/noteclub.db',
      surum: 1,
    )).close();
    final d = await depoAc(k);
    expect(d.sayfalar, isEmpty);
    await d.sayfaEkle(SayfaTuru.not);
    expect(d.sayfalar, hasLength(1));
    await d.kapat();
  });
}
