"""v0.0.1 denemesi: yazma, kayıt, kapatıp açma, silme, tema, lisanslar."""

import sys

from cihaz import *

APK = sys.argv[1]


def kurulum():
    kur(APK)
    koyu(True)
    kabuk(f"am start -n {PAKET}/{KOD}.MainActivity")
    for i in range(3):
        cek(f"00_acilis_{i}")
    bul("Henüz not yok", sure=40)
    cek("01_bos")


def yazma():
    dokun("Yeni not")
    yaz("Alisveris listesi")
    enter()
    yaz("Sut ve ekmek")
    enter()
    dokun("Yapılacak")
    yaz("Peynir")
    enter()
    yaz("Zeytin")
    enter()
    enter()
    dokun("Kalın")
    yaz("kalin yazi")
    dokun("Kalın")
    yaz(" normal")
    cek("02_yazarken")
    assert klavye_acik()
    dokun("Klavyeyi kapat")
    assert not klavye_acik()
    cek("03_klavye_kapali")
    dokun("Geri")
    bul("Alisveris listesi")
    cek("04_liste")


def kalicilik():
    oldur()
    ac()
    dokun("Alisveris listesi", bekle=2)
    for y in ("Sut ve ekmek", "Peynir", "Zeytin", "kalin yazi normal"):
        bul(y, tam=False)
    cek("05_yeniden_acildi")


def geri_al():
    d = bul("kalin yazi normal", tam=False)
    nokta(d.kutu[2] - 60, d.orta[1], bekle=1.5)
    assert klavye_acik()
    enter()
    yaz("silinecek")
    bul("silinecek", tam=False)
    for _ in range(12):
        if not var("silinecek", tam=False):
            break
        dokun("Geri al", bekle=0.4)
    yok("silinecek", tam=False)
    dokun("Yinele")
    cek("06_geri_al")


def ani_kapanma():
    """Yazarken uygulama öldürülürse son yazılan durmalı."""
    dokun("Geri")
    dokun("Yeni not")
    yaz("Ani kapanma")
    enter()
    yaz("bu satir kalmali")
    tus(3)
    oldur()
    ac()
    dokun("Ani kapanma", bekle=2)
    bul("bu satir kalmali", tam=False)
    dokun("Geri")


def secim():
    dokun("Alisveris listesi", bekle=2)
    d = bul("Sut ve ekmek", tam=False)
    kabuk(f"input swipe {d.kutu[0] + 90} {d.orta[1]} {d.kutu[0] + 90} {d.orta[1]} 800")
    time.sleep(1.5)
    cek("07_secim")
    dokun("Kopyala")
    cek("08_kopyalandi")
    geri()
    geri()


def silme():
    dokun("Ani kapanma", bekle=2)
    dokun("Notu sil")
    yok("Ani kapanma")
    cek("09_silindi")
    dokun("Geri al")
    bul("Ani kapanma")


def bos_not():
    dokun("Yeni not")
    geri()
    geri()
    yok("Adsız not")
    bul("Alisveris listesi")


def tema():
    dokun("Açık temaya geç")
    cek("10_acik_liste")
    dokun("Alisveris listesi", bekle=2)
    cek("11_acik_not")
    geri()
    oldur()
    kabuk(f"am start -n {PAKET}/{KOD}.MainActivity")
    for i in range(3):
        cek(f"12_acik_acilis_{i}")
    bul("Alisveris listesi", sure=30)
    cek("13_acik_hatirlandi")


def lisanslar():
    dokun("Lisanslar", bekle=2.5)
    bul("appflowy_editor")
    cek("14_lisanslar")
    dokun("appflowy_editor", bekle=2)
    bul("MPL-2.0", tam=False)
    cek("15_lisans_metni")
    geri()
    geri()


if __name__ == "__main__":
    calistir(
        [
            ("Kurulum ve açılış", kurulum),
            ("Not yazma", yazma),
            ("Kapatıp açma", kalicilik),
            ("Geri al, yinele", geri_al),
            ("Yazarken kapanma", ani_kapanma),
            ("Yazı seçme", secim),
            ("Silme ve geri alma", silme),
            ("Boş not", bos_not),
            ("Açık tema", tema),
            ("Lisanslar", lisanslar),
        ]
    )
