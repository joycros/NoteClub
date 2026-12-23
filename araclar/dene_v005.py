"""v0.0.5 denemesi: çizim, araçlar, kâğıt, seçim, sayfalar, not içi çizim."""

import math
import sys

from cihaz import *

APK = sys.argv[1]


def ciz(noktalar, sure=0.012):
    """Parmakla noktaların üstünden geçer; hepsi tek kabuk komutunda."""
    k = [f"input motionevent DOWN {noktalar[0][0]:.0f} {noktalar[0][1]:.0f}"]
    k += [f"input motionevent MOVE {x:.0f} {y:.0f}" for x, y in noktalar[1:]]
    k.append(f"input motionevent UP {noktalar[-1][0]:.0f} {noktalar[-1][1]:.0f}")
    kabuk("; ".join(k))
    time.sleep(0.4)


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=40)
    dokun("Ekle")
    dokun("Çizim")
    dokun("Kişisel kitaplığı")
    time.sleep(2)
    bul("Kalem")
    cek("01_bos")


def cizme():
    en, boy = boyut()
    ciz([(en * (0.1 + 0.025 * i), boy * (0.25 - 0.05 * math.sin(i / 2.5))) for i in range(30)])
    ciz([(en * 0.1, boy * 0.25), (en * 0.5, boy * 0.25), (en * 0.85, boy * 0.25)])
    dokun("Fosforlu")
    ciz([(en * 0.1, boy * 0.4), (en * 0.4, boy * 0.4), (en * 0.8, boy * 0.4)])
    cek("02_cizgiler")
    dokun("Kalem")
    dokun("Kalem")
    cek("03_kalem_kutusu")
    dokun("Fırça")
    dokun("Renk: Mavi")
    dokun("Kapat")
    ciz([(en * (0.1 + 0.02 * i), boy * (0.48 - 0.03 * math.sin(i / 2))) for i in range(36)])
    dokun("Geri al")
    dokun("Yinele")
    cek("04_firca")


def secim():
    en, boy = boyut()
    dokun("Seç")
    ciz([(en * (0.5 + 0.47 * math.cos(a / 3)), boy * (0.48 + 0.06 * math.sin(a / 3))) for a in range(18)])
    bul("Kopyala")
    cek("05_secim")
    kaydir(en * 0.5, boy * 0.48, en * 0.5, boy * 0.56, 600)
    time.sleep(1)
    cek("06_tasindi")
    dokun("Kopyala")
    dokun("Yapıştır")
    dokun("Sil")
    yok("Yapıştır")


def silgi():
    en, boy = boyut()
    dokun("Silgi")
    dokun("Silgi")
    dokun("Değdiğin yeri sil")
    dokun("Kapat")
    ciz([(en * 0.4, boy * 0.36), (en * 0.4, boy * 0.4), (en * 0.4, boy * 0.44)])
    cek("07_alan_silgisi")


def kagit():
    dokun("Menü")
    cek("08_menu")
    dokun("Kâğıt")
    dokun("Kareli")
    cek("09_kagit")
    dokun("Şablon")
    dokun("Cornell")
    dokun("Kâğıt rengi: Beyaz")
    cek("10_sablon")
    dokun("Tamam")
    cek("11_beyaz")
    dokun("Ekle")
    dokun("Sayfa")
    time.sleep(1)
    cek("12_yeni_sayfa")


def kalem_modu():
    en, boy = boyut()
    dokun("Kalem")
    kabuk(f"input stylus swipe {int(en*.2)} {int(boy*.3)} {int(en*.8)} {int(boy*.35)} 500")
    time.sleep(1.2)
    # Kalem görüldü: parmak artık kaydırmalı.
    kaydir(en * 0.5, boy * 0.3, en * 0.5, boy * 0.7, 500)
    time.sleep(1)
    cek("13_kalem_sonrasi")
    dokun("Menü")
    bul("Parmakla çiz, Kapalı", tam=False)
    dokun("Parmakla çiz, Kapalı", tam=False)


def kapat_ac():
    oldur()
    ac()
    bul("Adsız çizim", tam=False, sure=30)
    cek("14_ana")
    dokun("Adsız çizim", tam=False, bekle=2.5)
    cek("15_acildi")
    dokun("Ad: Adsız çizim")
    yaz("Dalgalar")
    enter()
    bul("Ad: Dalgalar")
    dokun("Menü")
    dokun("Paylaş")
    dokun("PDF olarak", bekle=7)
    cek("16_paylasim")
    geri(2)
    if not var("Menü"):
        geri(2)
    dokun("Geri")


def not_ici():
    en, boy = boyut()
    dokun("Ekle")
    dokun("Not")
    dokun("Kişisel kitaplığı")
    time.sleep(2)
    yaz("Cizimli not")
    enter()
    yaz("once")
    dokun("Ekle")
    dokun("Çizim", bekle=2)
    ciz([(en * (0.2 + 0.05 * i), boy * (0.3 + 0.04 * (i % 2))) for i in range(12)])
    dokun("Geri", bekle=2.5)
    cek("17_not_ici")
    bul("Çizim")


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum", kurulum),
            ("Çizme", cizme),
            ("Seçim", secim),
            ("Silgi", silgi),
            ("Kâğıt ve sayfa", kagit),
            ("Kalem modu", kalem_modu),
            ("Kapatıp açma ve paylaşma", kapat_ac),
            ("Not içinde çizim", not_ici),
        ]
    )
