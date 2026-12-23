"""v0.0.3 denemesi: kitaplık, klasör rengi, seçim, taşıma, çöp, arama."""

import sys

from cihaz import *

APK = sys.argv[1]


def kurulum():
    kur(APK)
    koyu(True)
    ac()
    bul("Bugün", sure=40)


def not_ekle(ad, yazi, yer):
    dokun("Ekle")
    dokun("Not")
    dokun(yer)
    time.sleep(2)
    yaz(ad)
    enter()
    yaz(yazi)
    time.sleep(1.5)
    geri()
    if klavye_acik() or not var("Ana sayfa"):
        geri()


def klasor_ekle():
    dokun("Kitaplık")
    dokun("Kitaplık menüsü")
    cek("01_menu")
    dokun("Klasör ekle")
    yaz("Fizik")
    cek("02_yeni_klasor")
    dokun("Renk: Mercan", tam=False)
    enter()
    time.sleep(1)
    bul("Fizik", tam=False)
    cek("03_kitaplik")


def notlar():
    not_ekle("Ohm yasasi", "gerilim ve akim", "Kişisel kitaplığı")
    not_ekle("Liste", "ekmek sut", "Kişisel kitaplığı")
    dokun("Kitaplık")
    bul("Ohm yasasi", tam=False)
    cek("04_notlar")


def tasi():
    basili("Ohm yasasi", tam=False)
    cek("05_secim")
    dokun("Taşı")
    cek("06_tasi")
    dokun("Fizik")
    time.sleep(1)
    cek("07_tasindi")
    dokun("Fizik", tam=False)
    bul("Ohm yasasi", tam=False)
    geri()
    bul("Liste", tam=False)


def sil():
    basili("Liste", tam=False)
    dokun("Sil")
    cek("08_silindi")
    dokun("Geri al")
    bul("Liste", tam=False)
    basili("Liste", tam=False)
    dokun("Sil")
    time.sleep(6)
    dokun("Ana sayfa")
    dokun("Menü")
    dokun("Çöp kutusu")
    cek("09_cop")
    dokun("Liste geri getir")
    bul("Çöp kutusu boş")
    geri()


def ara():
    dokun("Ara")
    yaz("akim")
    bul("Ohm yasasi", tam=False)
    cek("10_arama")
    geri()
    if not var("Ana sayfa"):
        geri()


def kapat_ac():
    oldur()
    koyu(False)
    ac()
    dokun("Kitaplık")
    bul("Fizik", tam=False)
    bul("Liste", tam=False)
    cek("11_acik_tema")
    dokun("Kitaplık menüsü")
    dokun("Kutular")
    geri()
    cek("12_kutular")


calistir(
    [
        ("Kurulum", kurulum),
        ("Klasör ve rengi", klasor_ekle),
        ("Notlar", notlar),
        ("Taşıma", tasi),
        ("Silme ve çöp", sil),
        ("Arama", ara),
        ("Kapatıp açma", kapat_ac),
    ]
)
