"""Yazıya dokunulur, klavye daha gelmeden + ya da Aa açılır; sonra durulur.

Klavye geç gelse de kutunun üstünü örtmez: ya kutu açık klavye kapalıdır ya da
klavye açıktır, kutu yoktur. Kutudan sonra yazıya dokununca klavye gelir.
"""

import sys

import dene_panel
from cihaz import *
from dene_panel import KUTU, don, kurulum, notta, notu_ac, yogunluk

ARALIK = [0, .05, .1, .2, .3, .4, .6, .8, 1.1, 1.5]


def klavye_ekranda():
    """Klavye penceresi gerçekten görünüyor mu. "mInputShown" yanılabilir:
    Android kapandı saydığı klavyeyi ekranda bırakabiliyor."""
    c = kabuk("dumpsys window InputMethod", sessiz=True)
    m = re.search(r"isVisible=(\w+)", c)
    assert m, f"Klavye penceresi okunamadı: {c[:600]}"
    return m[1] == "true"


def durum(ad):
    ds = agac()
    kutu_ = any(KUTU[ad] in d.hepsi.split("\n") for d in ds)
    return kutu_, klavye_ekranda(), klavye_acik()


def say(neden):
    notu_ac()
    kotu = []
    x, y = bul("ikinci satir", tam=False).orta
    for ad in KUTU:
        for s in ARALIK:
            # Klavye kapalıyken başlanır; şeridin yeri buna göredir.
            for _ in range(3):
                if not klavye_ekranda():
                    break
                geri(2.5)
            tablet = min(boyut()) / yogunluk() >= 600
            if not tablet:
                # Telefonda şerit ancak yazıya dokununca gelir.
                nokta(x, y, bekle=s)
                notta(ad, bekle=0)
            else:
                dx, dy = max((d.orta for d in agac() if ad in d.hepsi.split("\n")))
                kabuk(f"input tap {x} {y}; sleep {s}; input tap {dx} {dy}")
            time.sleep(7)
            kutu_, gorunen, sanilan = durum(ad)
            iyi = kutu_ != gorunen
            print(f"{neden}, {ad}, {s} sn: kutu {kutu_}, klavye ekranda {gorunen}, Android'e göre {sanilan}"
                  f"{'' if iyi else ' KÖTÜ'}", flush=True)
            if not iyi:
                kotu.append((ad, s))
                cek(f"{neden}_kotu_{len(kotu)}")
            # Yazıya dokununca klavye gelir, kutu kapanır.
            nokta(x, y, bekle=4)
            kutu_, gorunen, _ = durum(ad)
            if kutu_ or not gorunen:
                kotu.append((ad, s, "dönüş"))
                print(f"{neden}, {ad}, {s} sn: yazıya dönünce kutu {kutu_}, klavye {gorunen} KÖTÜ", flush=True)
                cek(f"{neden}_donus_{len(kotu)}")
            geri(2.5)
    print(f"{neden}: {len(KUTU) * len(ARALIK)} denemede {len(kotu)} kötü {kotu}", flush=True)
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
