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
    dokun("Kalem")
    dokun("Kalem")
    for i in range(6):
        time.sleep(4)
        cek(f"{i}_kutu")
    dokun("Fırça")
    cek("firca")


if __name__ == "__main__":
    calistir([("Kutu", kutu)])
