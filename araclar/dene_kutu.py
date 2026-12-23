"""Kalem kutusu açıkken emülatör ayakta kalıyor mu?"""

import sys

from cihaz import *


def kutu():
    kur(sys.argv[1])
    koyu(True)
    ac()
    bul("Bugün", sure=40)
    dokun("Ekle")
    dokun("Çizim")
    dokun("Kişisel kitaplığı")
    time.sleep(2)
    cek("0_sayfa")
    dokun("Kalem")
    for i in range(5):
        time.sleep(3)
        cek(f"{i + 1}_kutu")
    bul("Fırça")
    for ad in ("Fırça", "Tükenmez", "Dolma"):
        try:
            dokun(ad)
        except AssertionError:
            print("yok:", ad)
        cek(f"6_{ad[:3]}")
    dokun("Fosforlu")
    dokun("Fosforlu")
    cek("7_fosforlu")
    dokun("Şekil")
    dokun("Şekil")
    cek("8_sekil")


if __name__ == "__main__":
    calistir([("Kutu", kutu)])
