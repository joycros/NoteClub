"""Nottaki + ve Aa kutuları kendiliğinden kapanmaz, klavye çağrılmadan gelmez.

Editör, imleç tutamacını 3 saniye sonra gizler; kutu bundan sonra da durmalıdır.
Telefonda da tablette de çalışır.
"""

import json
import sys

from cihaz import *

APK = sys.argv[1]
KUTU = {"Ekle": "Bilgi kutusu", "Yazı boyu": "Büyük"}


def secerek(kosul, hangisi, ad, bekle):
    """Aynı adlı parçalardan sağdakine ya da soldakine dokunur: tablette liste
    solda, not sağdadır."""
    son = time.time() + 60
    while True:
        l = [d for d in agac() if kosul(d)]
        if l:
            return nokta(*hangisi(l, key=lambda d: d.orta[0]).orta, bekle=bekle)
        assert time.time() < son, f"Ekranda yok: {ad}"
        time.sleep(.5)


def notta(ad, bekle=1):
    """Şeritteki düğme. Klavye açılırken şerit yükselir; durunca dokunulur."""
    son, onceki, okuma = time.time() + 90, None, []
    while True:
        ds = agac()
        l = [d.orta for d in ds if ad in d.hepsi.split("\n")]
        okuma.append(len(ds))
        yer = max(l) if l else None
        if yer and yer == onceki:
            return nokta(*yer, bekle=bekle)
        # Yavaş makinede bir okuma eksik gelebilir; önceki yer unutulmaz.
        onceki = yer or onceki
        assert time.time() < son, (
            f"Ekranda yok: {ad}, okunan parça sayıları: {okuma}\n"
            f"Görünen: {[d.hepsi for d in ds if d.hepsi]}")
        time.sleep(.4)


def basliga(bekle=2.5):
    """Başlık, ekran okuyucuda altındaki yolla ve üstündeki boşlukla tek
    parçadır; yazının kendisi parçanın altından 50 birim yukarıdadır."""
    son = time.time() + 60
    while True:
        l = [d for d in agac() if d.yazi.strip() == "Deneme"]
        if l:
            x0, _, x1, y1 = max(l, key=lambda d: d.orta[0]).kutu
            return nokta((x0 + x1) / 2, y1 - 50 * yogunluk(), bekle=bekle)
        assert time.time() < son, "Ekranda yok: başlık"
        time.sleep(.5)


def yogunluk():
    return int(re.findall(r"\d+", kabuk("wm density"))[-1]) / 160


def notu_ac():
    ac(2)
    dokun("Kitaplık", bekle=1.5)
    secerek(lambda d: "Deneme" in d.hepsi, min, "Deneme", 3)


def listeye():
    """Klavye iner; telefonda ve dik tablette not kapanır."""
    for _ in range(5):
        # Yavaş makinede ekran bir okumada eksik gelebilir; iki kez bakılır.
        if not klavye_acik() and (var("Kitaplık") or var("Kitaplık")):
            return
        geri(2)


def kurulum():
    kur(APK)
    koyu(True)
    ac(5)
    bul("Bugün", sure=60)
    dokun("Kitaplık", bekle=1.5)
    ekle("Not")
    dokun("Buraya ekle", bekle=3)
    yaz("Deneme")
    listeye()
    # Yazı hazır konur: yavaş emülatör, hızlı gelen tuşların bir kısmını yutuyor
    # ve burada denenen yazmak değildir.
    satir = ["bir satir yazi", "ikinci satir"]
    belge = {"document": {"type": "page", "children": [
        {"type": "paragraph", "data": {"delta": [{"insert": s}]}} for s in satir]}}
    n = veriyle(lambda c: c.execute(
        "UPDATE sayfalar SET baslik = 'Deneme', icerik = ?, ozet = ? WHERE tur = 'not'",
        (json.dumps(belge), "\n".join(satir))).rowcount)
    assert n == 1, f"Not kaydedilmedi: {n}"
    ac(5)
    bul("Bugün", sure=60)


def bekle_ve_bak(ad, neden):
    """Tutamacın süresinden uzun bekler; kutu açık, klavye kapalı kalmalı."""
    time.sleep(6)
    # Kapanan kutu geri gelmez; yavaş makinede ekran bir okumada görünmeyebilir.
    bul(KUTU[ad], sure=25)
    assert not klavye_acik(), f"{neden}: klavye kendiliğinden geldi"
    print(f"{neden}, {ad}: kutu açık, klavye kapalı", flush=True)


def don(yatay):
    """Tablette iki yönde de denenir."""
    kabuk("settings put system accelerometer_rotation 0")
    en, boy = boyut()
    dogal = en > boy
    kabuk(f"settings put system user_rotation {0 if yatay == dogal else 1}")
    time.sleep(3)


def kutular(neden):
    notu_ac()
    for ad in KUTU:
        # Yazıya dokunulur, klavye gelir gelmez kutu açılır.
        dokun("ikinci satir", tam=False, bekle=1)
        notta(ad)
        bekle_ve_bak(ad, neden)
        cek(f"{neden}_{ad.split()[0]}")
        # Yazıya dokununca klavye gelir, kutu yerini bırakır.
        dokun("satir yazi", tam=False, bekle=3)
        assert klavye_acik(), f"{neden}: yazıya dokununca klavye gelmedi"
        bul("satir yazi", tam=False)
        yok(KUTU[ad])
        geri(1.5)
    listeye()


def baslik(neden):
    """Yazıdan başlığa geçilince imleç yazıda kalmaz, şerit gider."""
    notu_ac()
    dokun("ikinci satir", tam=False, bekle=3)
    assert klavye_acik(), "Yazıya dokununca klavye gelmedi"
    bul("Yazı boyu")
    basliga()
    assert klavye_acik(), "Başlıkta klavye açık değil"
    bul("satir yazi", tam=False)
    yok("Yapılacak")
    dokun("ikinci satir", tam=False, bekle=2.5)
    notta("Ekle")
    bekle_ve_bak("Ekle", f"{neden}, başlıktan dönünce")
    listeye()


def klavyesiz(neden):
    """Tablette yazıya hiç dokunmadan + açılır."""
    notu_ac()
    for ad in KUTU:
        notta(ad)
        bekle_ve_bak(ad, f"{neden}_klavyesiz")
        notta(ad)
        time.sleep(5)
        assert not klavye_acik(), "Kutu kapandıktan sonra klavye kendiliğinden geldi"
    listeye()


def calis():
    if min(boyut()) / yogunluk() < 600:
        kutular("telefon")
        baslik("telefon")
        return
    for yatay in (True, False):
        don(yatay)
        ac(3)
        ad = "yatay" if yatay else "dikey"
        # Yatayda liste hep ekrandadır; dik tutulunca açık kalan not onu örter.
        listeye()
        klavyesiz(ad)
        kutular(ad)
        baslik(ad)
    don(True)


if __name__ == "__main__":
    calistir([("Kurulum", kurulum), ("Kutular açık kalır", calis)])
