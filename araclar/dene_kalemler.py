"""Altı kalem, araçsız açılan çizim ve Gezinme.

Telefonda da tablette de çalışır. Şeridin yeni görünüşünün ve kalemlerin
gerçek ekran resimlerini de bırakır.
"""

import math
import sys

from cihaz import *
from dene_okuma import cizgi, degisti, it, kagit, resim, seritte

APK = sys.argv[1]
KALEMLER = ["Dolma kalem", "Kaligrafi kalemi", "Tükenmez", "Kurşun kalem", "Keçeli", "Fırça"]


def dalga(k, y, kalem=False):
    """Yavaş başlayıp hızlanan dalga; tek komutta gider."""
    n = [k(.1 + .8 * (i / 40) ** 1.5, y + .03 * math.sin(i * .55)) for i in range(41)]
    c = "input stylus motionevent" if kalem else "input motionevent"
    kabuk("; ".join(
        [f"{c} DOWN {n[0][0]} {n[0][1]}"] + [f"{c} MOVE {x} {y}" for x, y in n[1:]] + [f"{c} UP {n[-1][0]} {n[-1][1]}"]
    ))
    time.sleep(.8)


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=60)
    ekle("Çizim")
    dokun("Buraya ekle", bekle=2.5)
    cek("k01_bos")


def kalemler():
    k = kagit()
    for i, ad in enumerate(KALEMLER):
        # Boş çizim kalem elde açılır: ilk dokunuş kutuyu açar.
        dokun("Kalem", bekle=1.2)
        dokun(ad)
        cek(f"k02_kutu_{i}")
        dokun("Kapat")
        once = resim(k)
        dalga(k, .27 + i * .09)
        degisti(k, once, f"{ad} çizmedi")
    cek("k03_kalemler")
    dokun("Geri al")
    dokun("Yinele")
    dokun("Geri", bekle=2.5)
    assert cizgi() > 0


def ac_cizim():
    ac()
    bul("Bugün", sure=60)
    dokun("Adsız çizim", tam=False, bekle=3.5)


def aracsiz():
    """Üstünde çizim olan sayfa araçsız açılır: parmak kaydırır, kalem çizer."""
    n = cizgi()
    ac_cizim()
    k = kagit()
    cek("k04_aracsiz")
    once = resim(k)
    it(k, .6, .4, ms=500)
    degisti(k, once, "Araçsızken sayfa kaymadı")
    it(k, .4, .6, ms=500)
    dokun("Geri", bekle=2.5)
    assert cizgi() == n, "Araçsızken parmak çizdi"
    ac_cizim()
    k = kagit()
    dalga(k, .14, kalem=True)
    cek("k05_ekran_kalemi")
    dokun("Geri", bekle=2.5)
    assert cizgi() > n, "Araçsızken ekran kalemi çizmedi"


def gezinme():
    """Gezinme yanarken ne parmak ne ekran kalemi çizer."""
    n = cizgi()
    ac_cizim()
    k = kagit()
    dokun("Gezinme", bekle=.6)
    cek("k06_gezinme")
    time.sleep(2)
    dalga(k, .14, kalem=True)
    once = resim(k)
    # Telefonda sayfa ekrana neredeyse sığar; ekran kalemi onu çoktan sona
    # kaydırmış olabilir. O zaman diğer yöne kayar.
    it(k, .6, .35, ms=500)
    if resim(k) == once:
        it(k, .35, .6, ms=500)
    degisti(k, once, "Gezinirken sayfa kaymadı")
    it(k, .35, .6, ms=500)
    dokun("Geri", bekle=2.5)
    assert cizgi() == n, "Gezinirken çizildi"
    ac_cizim()
    k = kagit()
    dokun("Gezinme", bekle=.6)
    seritte("Kalem")
    # Ekran kalemi görüldüğü için parmak artık hep kaydırır; kalemle çizilir.
    dalga(k, .14, kalem=True)
    cek("k07_kalem_secildi")
    dokun("Geri", bekle=2.5)
    assert cizgi() > n, "Gezinmeden kaleme geçince çizilmedi"


def serit():
    """Düzenleme düğmesi kayan şeridin sonundadır."""
    ac_cizim()
    seritte("Araç şeridini düzenle", bekle=1.2)
    cek("k08_duzenle")
    bul("İlk haline dön")
    dokun("Tamam", bekle=1.2)
    cek("k09_serit_sonu")
    koyu(False)
    time.sleep(1.5)
    cek("k10_acik")
    koyu(True)
    dokun("Geri", bekle=1.5)


if __name__ == "__main__":
    calistir([
        ("Kurulum", kurulum),
        ("Altı kalem", kalemler),
        ("Araçsız açılış", aracsiz),
        ("Gezinme", gezinme),
        ("Şeridin sonu", serit),
    ])
