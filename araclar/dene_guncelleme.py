"""Yayımlanacak imzalı APK'yı dener.

Kullanım: dene_guncelleme.py yeni.apk [eski.apk]
Eski sürüm verilirse önce o kurulur, içine not yazılır, yenisi üstüne kurulur;
notun yazısıyla birlikte durduğuna bakılır.
"""

import sys

from cihaz import *

YENI = sys.argv[1]
ESKI = sys.argv[2] if len(sys.argv) > 2 else None


def ilk_ekran():
    son = time.time() + 40
    while time.time() < son:
        if var("Bugün") or var("Yeni not"):
            return
        if var("Today"):
            # Çok eski sürümde dil ayarı yoktur; yenisi emülatörün dilinde
            # (İngilizce) açılır. Denemenin gerisi Türkçe ekrana bakar.
            yonetici()
            veriyle(turkce)
            ac()
        time.sleep(1)
    bul("Bugün")


def not_yaz(ad, yazi):
    if var("Ekle"):
        dokun("Ekle")
        dokun("Not")
        # v1.0.1'den önce yer, listedeki kitaplık satırıyla seçilirdi.
        if var("Buraya ekle"):
            dokun("Buraya ekle")
        else:
            dokun("kitaplığı", tam=False)
    else:
        dokun("Yeni not")
    time.sleep(2)
    yaz(ad)
    enter()
    yaz(yazi)
    time.sleep(1.5)
    dokun("Geri")
    time.sleep(1)


def not_bak(ad, yazi):
    if var("Kitaplık"):
        dokun("Kitaplık")
    dokun(ad, tam=False, bekle=2)
    bul(yazi, tam=False)
    dokun("Geri")


def eski_surum():
    kur(ESKI)
    ac()
    ilk_ekran()
    not_yaz("Eski not", "eski yazi durmali")
    cek("g1_eski")


def ustune_kur():
    kur(YENI, ustune=True)
    ac()
    ilk_ekran()
    cek("g2_yeni")
    not_bak("Eski not", "eski yazi durmali")


def temiz_kur():
    kur(YENI)
    ac()
    ilk_ekran()


def yeni_not():
    not_yaz("Yeni surum notu", "imzali surumde yazildi")
    oldur()
    ac()
    ilk_ekran()
    not_bak("Yeni surum notu", "imzali surumde yazildi")
    cek("g3_yeni_not")


calistir(
    ([("Eski sürüm", eski_surum), ("Üstüne kurma", ustune_kur)] if ESKI else [("Temiz kurulum", temiz_kur)])
    + [("Yeni not ve kapatıp açma", yeni_not)]
)
