"""Yazıya dokunulur, klavye daha gelmeden + ya da Aa açılır; sonra durulur.

Klavye geç gelse de kutunun üstünü örtmez: ya kutu açık klavye kapalıdır ya da
klavye açıktır, kutu yoktur. Kutudan sonra yazıya dokununca klavye gelir.
"""

import sys

import dene_panel
from cihaz import *
from dene_panel import KUTU, don, kurulum, notta, notu_ac, yogunluk

ARALIK = [0, .1, .2, .3, .5, .8, 1.2]


def klavye_ekranda():
    """Klavye penceresi gerçekten görünüyor mu. "mInputShown" yanılabilir:
    Android kapandı saydığı klavyeyi ekranda bırakabiliyor."""
    c = kabuk("dumpsys window InputMethod", sessiz=True)
    m = re.search(r"isVisible=(\w+)", c)
    assert m, f"Klavye penceresi okunamadı: {c[:600]}"
    return m[1] == "true"


def durum():
    """Açık kutu, klavyenin ekranda olması ve Android'in sandığı."""
    ds = agac()
    kutu_ = next((k for k, iz in KUTU.items() if any(iz in d.hepsi.split("\n") for d in ds)), None)
    return kutu_, klavye_ekranda(), klavye_acik()


def durulunca(sure=45):
    """Yavaş emülatörde klavye saniyeler sonra gelir ya da gider; üç okumada
    aynı kalan hal alınır."""
    son, once, ayni = time.time() + sure, None, 0
    while ayni < 3 and time.time() < son:
        d = durum()
        ayni = ayni + 1 if d == once else 1
        once = d
        time.sleep(1)
    return once


def basa_don():
    """Not açık, kutu ve klavye kapalı."""
    for _ in range(6):
        kutu_, gorunen, _ = durulunca()
        if gorunen or kutu_:
            geri(2)
        elif _uyan_not():
            return
        else:
            ac(2)
            notu_ac()
    raise AssertionError("Not hazırlanamadı")


def _uyan_not():
    return any("ikinci satir" in d.hepsi for d in agac())


def say(neden):
    notu_ac()
    kotu = []
    x, y = bul("ikinci satir", tam=False).orta
    tablet = min(boyut()) / yogunluk() >= 600
    for ad in KUTU:
        for s in ARALIK:
            basa_don()
            if not tablet:
                # Telefonda şerit ancak yazıya dokununca gelir.
                nokta(x, y, bekle=s)
                notta(ad, bekle=0)
            else:
                dx, dy = max(d.orta for d in agac() if ad in d.hepsi.split("\n"))
                kabuk(f"input tap {x} {y}; sleep {s}; input tap {dx} {dy}")
            time.sleep(4)
            kutu_, gorunen, sanilan = durulunca()
            iyi = bool(kutu_) != gorunen
            print(f"{neden}, {ad}, {s} sn: kutu {kutu_}, klavye ekranda {gorunen}, Android'e göre {sanilan}"
                  f"{'' if iyi else ' KÖTÜ'}", flush=True)
            if not iyi:
                kotu.append((ad, s))
                cek(f"{neden}_kotu_{len(kotu)}")
            # Yazıya dokununca klavye gelir, kutu kapanır.
            nokta(x, y, bekle=3)
            kutu_, gorunen, _ = durulunca()
            if kutu_ or not gorunen:
                kotu.append((ad, s, "dönüş"))
                print(f"{neden}, {ad}, {s} sn: yazıya dönünce kutu {kutu_}, klavye {gorunen} KÖTÜ", flush=True)
                cek(f"{neden}_donus_{len(kotu)}")
    print(f"{neden}: {len(KUTU) * len(ARALIK)} denemede {len(kotu)} kötü {kotu}", flush=True)
    basa_don()
    return kotu


def calis():
    kotu = []
    if min(boyut()) / yogunluk() < 600:
        kotu = say("telefon")
    else:
        for yatay in (True, False):
            don(yatay)
            ac(3)
            dene_panel.listeye()
            kotu += say("yatay" if yatay else "dikey")
            dene_panel.listeye()
        don(True)
    assert not kotu, f"Klavye ile kutu üst üste kaldı: {kotu}"


if __name__ == "__main__":
    calistir([("Kurulum", kurulum), ("Geç gelen klavye", calis)])
